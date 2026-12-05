# frozen_string_literal: true

module Finance
  # Lançamento padrão (como no Protheus): para cada tipo de baixa e origem do título,
  # diz em qual conta contábil e centro de custo o valor entra. O outro lado é sempre
  # o banco ou caixa da baixa.
  class PostingRule < ApplicationRecord
    acts_as_tenant :account

    EVENTS = { 'receipt' => 'Recebimento', 'payment' => 'Pagamento' }.freeze
    ORIGINS = {
      'receipt' => {
        'clinic' => 'Atendimentos da clínica',
        'education' => 'Matrículas de cursos',
        'sale' => 'Vendas do ERP',
        'other' => 'Outros recebimentos'
      },
      'payment' => {
        'purchase' => 'Compras do ERP',
        'other' => 'Outros pagamentos'
      }
    }.freeze

    # Contas do plano padrão usadas quando a empresa ainda não definiu a regra.
    DEFAULTS = {
      %w[receipt clinic] => ['4.1.01', '02'],
      %w[receipt education] => ['4.1.06', nil],
      %w[receipt sale] => ['4.1.07', nil],
      %w[receipt other] => ['4.2.02', nil],
      %w[payment purchase] => ['1.1.08', nil],
      %w[payment other] => ['5.2.01', '01']
    }.freeze

    belongs_to :chart_account, class_name: 'Finance::ChartAccount'
    belongs_to :cost_center, class_name: 'Finance::CostCenter', optional: true

    validates :event, inclusion: { in: EVENTS.keys }
    validates :origin, uniqueness: { scope: %i[account_id event] }
    validate :origin_matches_event
    validate :chart_account_must_be_analytic

    # Regra salva ou, na falta dela, a regra padrão (sem gravar). Devolve nil se a conta padrão
    # não existir no plano da empresa.
    def self.for(event, origin)
      origin = 'other' unless ORIGINS.fetch(event).key?(origin)
      find_by(event: event, origin: origin) || default_for(event, origin) ||
        (origin == 'other' ? nil : self.for(event, 'other'))
    end

    def self.default_for(event, origin)
      code, cc_code = DEFAULTS[[event, origin]]
      chart = code && ChartAccount.find_by(code: code, analytic: true, active: true)
      return unless chart

      new(event: event, origin: origin, chart_account: chart, cost_center: cc_code && CostCenter.find_by(code: cc_code))
    end

    def self.matrix
      ORIGINS.flat_map { |event, origins| origins.keys.map { |origin| self.for(event, origin) || new(event: event, origin: origin) } }
    end

    def event_label
      EVENTS[event]
    end

    def origin_label
      ORIGINS.dig(event, origin)
    end

    private

    def origin_matches_event
      errors.add(:origin, 'não existe para este tipo de baixa') unless ORIGINS.fetch(event, {}).key?(origin)
    end

    def chart_account_must_be_analytic
      return unless chart_account

      errors.add(:chart_account, 'precisa ser uma conta analítica ativa') unless chart_account.analytic? && chart_account.active?
    end
  end
end
