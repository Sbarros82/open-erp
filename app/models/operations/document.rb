# frozen_string_literal: true

module Operations
  class Document < ApplicationRecord
    self.table_name = 'operations_documents'

    class InvalidTransition < StandardError; end

    belongs_to :account
    belongs_to :supplier, optional: true
    belongs_to :customer, optional: true
    belongs_to :created_by, class_name: 'User'
    belongs_to :confirmed_by, class_name: 'User', optional: true
    belongs_to :cancelled_by, class_name: 'User', optional: true
    has_many :items, class_name: 'Operations::DocumentItem', inverse_of: :document
    validates_associated :items, on: :create
    validates :kind, inclusion: { in: %w[purchase sale] }
    validates :first_due_on, presence: true
    validates :installments, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 24 }
    validate :counterparty_and_lines

    def purchase?
      kind == 'purchase'
    end

    def party
      purchase? ? supplier : customer
    end

    def total_cents
      items.sum(&:total_cents)
    end

    def label
      purchase? ? 'Compra' : 'Venda'
    end

    def source_key
      "operations/document/#{id}"
    end

    def status_label
      return 'Cancelado' if cancelled_at?
      return 'Confirmado' if confirmed_at?

      'Rascunho'
    end

    def confirm!(user:)
      ensure_operator!(user)
      with_lock do
        raise InvalidTransition, 'A operação foi cancelada.' if cancelled_at?
        next self if confirmed_at?
        raise ActiveRecord::RecordInvalid.new(self) unless valid?

        products = lock_products!
        items.each do |item|
          StockMovement.record_locked!(account_id: account_id, product: products.fetch(item.product_id), user: user,
                                       source_key: "#{source_key}/#{item.id}/confirm",
                                       delta: stock_sign * item.quantity, description: "#{label} ##{id}")
        end

        base, remainder = total_cents.divmod(installments)
        installments.times do |index|
          titles.create!(counterparty_key => party, description: "#{label} ##{id}", installment_number: index + 1,
                         amount_cents: base + (index < remainder ? 1 : 0), due_on: first_due_on >> index)
        end
        update!(confirmed_by: user, confirmed_at: Time.current)
        self
      end
    end

    def cancel!(user:)
      ensure_operator!(user)
      with_lock do
        next self if cancelled_at?

        if confirmed_at?
          products = lock_products!
          titles.order(:id).each(&:void!)
          items.each do |item|
            StockMovement.record_locked!(account_id: account_id, product: products.fetch(item.product_id), user: user,
                                         source_key: "#{source_key}/#{item.id}/cancel",
                                         delta: -stock_sign * item.quantity, description: "Estorno de #{label.downcase} ##{id}")
          end
        end
        update!(cancelled_by: user, cancelled_at: Time.current)
        self
      end
    end

    private

    def titles
      (purchase? ? Finance::Payable : Finance::Receivable).where(account_id: account_id, source_key: source_key)
    end

    def counterparty_key
      purchase? ? :supplier : :customer
    end

    def stock_sign
      purchase? ? 1 : -1
    end

    def lock_products!
      ids = items.map(&:product_id).uniq
      products = Product.where(account_id: account_id, id: ids).order(:id).lock.index_by(&:id)
      raise InvalidTransition, 'Há itens fora do catálogo desta empresa.' unless products.size == ids.size

      products
    end

    def ensure_operator!(user)
      raise InvalidTransition, 'Empresa inválida para esta operação.' unless user.account&.id == account_id
    end

    def counterparty_and_lines
      unless party&.account_id == account_id && (purchase? ? customer_id.nil? : supplier_id.nil?)
        errors.add(:base, 'Selecione um cliente ou fornecedor cadastrado nesta empresa.')
      end

      errors.add(:base, 'Informe de 1 a 10 itens.') unless items.size.between?(1, 10)
      ids = items.map(&:product_id).compact
      errors.add(:base, 'Some as quantidades de um mesmo produto na mesma linha.') unless ids.uniq.size == ids.size
      errors.add(:base, 'O valor deve ter pelo menos um centavo por parcela.') if installments && total_cents < installments
    end
  end
end
