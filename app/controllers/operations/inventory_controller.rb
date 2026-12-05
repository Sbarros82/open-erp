# frozen_string_literal: true

module Operations
  class InventoryController < ApplicationController
    include Pagy::Backend

    before_action :require_company

    def index
      @pagy, @products = pagy(products.order(:name, :id))
      @balances = movements.where(product_id: @products.map(&:id)).group(:product_id).sum(:quantity_delta)
      @recent = movements.includes(:product, :recorded_by).order(occurred_at: :desc, id: :desc).limit(20)
      @catalog = products.order(:name, :id)
      @adjustment_token = SecureRandom.uuid
    end

    def adjust
      values = params.require(:adjustment).permit(:product_id, :quantity, :reason, :token)
      product = products.find(values[:product_id])
      delta = Integer(values[:quantity].to_s, 10, exception: false)
      reason = values[:reason].to_s.strip
      token = values[:token].to_s
      unless delta && delta.abs.between?(1, 100_000) && reason.length.between?(3, 160) &&
             token.match?(/\A[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\z/)
        return redirect_to operations_inventory_path, alert: 'Informe a quantidade e o motivo do ajuste.', status: :see_other
      end

      product.with_lock do
        source = "adjustment/#{token}"
        existing = movements.find_by(source_key: source)
        if existing
          unless existing.product_id == product.id && existing.quantity_delta == delta &&
                 existing.description == "Ajuste: #{reason}"
            raise StockMovement::InvalidMovement, 'Este ajuste já foi usado; abra um novo formulário.'
          end
          next
        end

        StockMovement.record_locked!(account_id: @account.id, product: product, user: current_user,
                                     source_key: source, delta: delta, description: "Ajuste: #{reason}")
      end

      redirect_to operations_inventory_path, notice: 'Ajuste registrado no histórico.', status: :see_other
    rescue StockMovement::InsufficientStock, StockMovement::InvalidMovement, ActiveRecord::RecordInvalid => e
      redirect_to operations_inventory_path, alert: e.message, status: :see_other
    rescue ActiveRecord::RecordNotUnique
      redirect_to operations_inventory_path, alert: 'Este ajuste já foi enviado. Confira o histórico.', status: :see_other
    end

    private

    def require_company
      @account = current_user.account
      raise ActiveRecord::RecordNotFound unless @account
    end

    def products
      Product.where(account_id: @account.id)
    end

    def movements
      StockMovement.where(account_id: @account.id)
    end
  end
end
