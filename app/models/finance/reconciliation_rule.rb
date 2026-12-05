# frozen_string_literal: true

module Finance
  # Regra de conciliação: linhas do extrato cujo histórico contém o texto vão direto para a conta
  # (ex.: "TARIFA" -> 5.5.01 Tarifas bancárias), sem precisar de título.
  class ReconciliationRule < ApplicationRecord
    acts_as_tenant :account

    DIRECTIONS = { 'debit' => 'Saídas', 'credit' => 'Entradas', 'any' => 'Entradas e saídas' }.freeze
    DEFAULTS = [
      ['TARIFA', 'debit', '5.5.01'],
      ['TAR', 'debit', '5.5.01'],
      ['IOF', 'debit', '5.5.03'],
      ['JUROS', 'debit', '5.5.03'],
      ['RENDIMENTO', 'credit', '4.2.01'],
      ['REND PAGO', 'credit', '4.2.01']
    ].freeze

    belongs_to :chart_account, class_name: 'Finance::ChartAccount'
    belongs_to :cost_center, class_name: 'Finance::CostCenter', optional: true

    validates :pattern, presence: true, length: { minimum: 3, maximum: 60 }
    validates :direction, inclusion: { in: DIRECTIONS.keys }
    validate :chart_account_must_be_analytic

    scope :ordered, -> { order(:pattern) }

    def self.install_defaults!
      return if exists?

      DEFAULTS.each do |pattern, direction, code|
        chart = ChartAccount.find_by(code: code, analytic: true)
        create!(pattern: pattern, direction: direction, chart_account: chart) if chart
      end
    end

    def matches?(line)
      return false unless direction == 'any' || (direction == 'debit') == line.amount_cents.negative?

      # Casa palavras inteiras: "TAR" pega "TAR PACOTE", mas não "ESTAR".
      text = self.class.normalize("#{line.name} #{line.memo}")
      text.match?(/(?:\A|[^A-Z0-9])#{Regexp.escape(self.class.normalize(pattern))}(?:\z|[^A-Z0-9])/)
    end

    def self.normalize(text)
      I18n.transliterate(text.to_s).upcase.squish
    end

    def direction_label
      DIRECTIONS[direction]
    end

    private

    def chart_account_must_be_analytic
      return unless chart_account

      errors.add(:chart_account, 'precisa ser uma conta analítica ativa') unless chart_account.analytic? && chart_account.active?
    end
  end
end
