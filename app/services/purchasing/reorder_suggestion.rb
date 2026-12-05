# frozen_string_literal: true

module Purchasing
  # Produtos abaixo do estoque mínimo que ainda não estão numa cotação aberta.
  # Quantidade sugerida: a "quantidade de reposição" do produto ou, sem ela, o que falta para
  # chegar a duas vezes o mínimo.
  class ReorderSuggestion
    Suggestion = Struct.new(:product, :balance, :quantity, keyword_init: true)

    def self.for(account_id)
      products = Product.unscoped.where(account_id: account_id).where.not(min_stock: nil).where('min_stock > 0')
      return [] if products.none?

      balances = Operations::StockMovement.where(account_id: account_id, product_id: products.select(:id))
                                          .group(:product_id).sum(:quantity_delta)
      in_quotation = QuotationItem.joins(:quotation)
                                  .where(purchasing_quotations: { account_id: account_id, status: %w[draft sent] })
                                  .pluck(:product_id).to_set
      products.order(:name).filter_map do |product|
        balance = balances.fetch(product.id, 0)
        next if balance >= product.min_stock || in_quotation.include?(product.id)

        quantity = product.reorder_quantity.presence || ((product.min_stock * 2) - balance)
        Suggestion.new(product: product, balance: balance, quantity: [quantity, 1].max)
      end
    end

    # Cria uma cotação em rascunho com as sugestões (até 10 itens). Devolve nil se não há o que comprar.
    def self.create_draft!(account_id, user: nil, origin: 'manual')
      suggestions = self.for(account_id).first(Quotation::MAX_ITEMS)
      return if suggestions.empty?

      ActsAsTenant.with_tenant(Account.find(account_id)) do
        quotation = Quotation.new(created_by: user, origin: origin, respond_by: Date.current + 3,
                                  notes: 'Reposição de estoque mínimo.')
        suggestions.each { |s| quotation.items.build(product: s.product, quantity: s.quantity) }
        quotation.save!
        quotation
      end
    end
  end
end
