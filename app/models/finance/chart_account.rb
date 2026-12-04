# frozen_string_literal: true

module Finance
  # Conta do plano de contas. Sinteticas agrupam; so as analiticas recebem lancamentos.
  class ChartAccount < ApplicationRecord
    acts_as_tenant :account

    KINDS = {
      'asset' => 'Ativo',
      'liability' => 'Passivo',
      'equity' => 'Patrimônio líquido',
      'revenue' => 'Receita',
      'expense' => 'Custo / despesa'
    }.freeze

    DEBIT_NATURE = %w[asset expense].freeze

    belongs_to :parent, class_name: 'Finance::ChartAccount', optional: true
    has_many :children, class_name: 'Finance::ChartAccount', foreign_key: :parent_id,
                        inverse_of: :parent, dependent: :restrict_with_error
    has_many :journal_lines, class_name: 'Finance::JournalLine', dependent: :restrict_with_error
    has_many :bank_accounts, class_name: 'Finance::BankAccount', dependent: :restrict_with_error

    validates :code, :name, :kind, presence: true
    validates :code, uniqueness: { scope: :account_id }, format: { with: /\A\d+(\.\d+)*\z/,
                                                                   message: 'use só números separados por ponto (ex.: 1.1.01)' }
    validates :kind, inclusion: { in: KINDS.keys }
    validate :parent_must_be_synthetic
    validate :parent_code_prefix
    validate :cannot_become_synthetic_with_entries

    scope :ordered, -> { order(:code) }
    scope :analytic, -> { where(analytic: true) }
    scope :synthetic, -> { where(analytic: false) }
    scope :active, -> { where(active: true) }

    def debit_nature?
      DEBIT_NATURE.include?(kind)
    end

    def nature_label
      debit_nature? ? 'Devedora' : 'Credora'
    end

    def kind_label
      KINDS[kind]
    end

    def level
      code.count('.') + 1
    end

    def label
      "#{code} - #{name}"
    end

    # Contas abaixo desta na arvore (pelo prefixo do codigo).
    def descendant_ids
      self.class.where('code LIKE ?', "#{code}.%").pluck(:id)
    end

    # Proximo codigo livre para uma conta filha (ex.: 1.1.02 -> 1.1.02.01).
    def next_child_code
      last = children.order(:code).last
      return "#{code}.01" unless last

      suffix = last.code.split('.').last
      "#{code}.#{(suffix.to_i + 1).to_s.rjust(suffix.length, '0')}"
    end

    private

    def parent_must_be_synthetic
      return unless parent

      errors.add(:parent, 'precisa ser uma conta sintética (de agrupamento)') if parent.analytic?
      errors.add(:parent, 'não pode ser a própria conta') if parent_id == id && persisted?
    end

    def parent_code_prefix
      return unless parent && code.present?

      errors.add(:code, "deve começar com #{parent.code}.") unless code.start_with?("#{parent.code}.")
    end

    def cannot_become_synthetic_with_entries
      return if analytic? || new_record?

      errors.add(:analytic, 'não pode virar sintética: a conta já tem lançamentos') if journal_lines.exists?
    end
  end
end
