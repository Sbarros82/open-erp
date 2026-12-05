# frozen_string_literal: true

module Purchasing
  # Estoque mínimo e quantidade de reposição de cada produto.
  class ReorderPointsController < ApplicationController
    include Pagy::Backend

    def index
      scope = Product.where(account_id: current_tenant.id)
      scope = scope.where('products.name ILIKE ?', "%#{Product.sanitize_sql_like(params[:q])}%") if params[:q].present?
      @pagy, @products = pagy(scope.order(Arel.sql('min_stock IS NULL'), :name), items: 30)
      @balances = Operations::StockMovement.where(account_id: current_tenant.id, product_id: @products.map(&:id))
                                           .group(:product_id).sum(:quantity_delta)
    end

    def update_all
      count = 0
      Product.transaction do
        params.fetch(:products, {}).permit!.to_h.each do |id, attrs|
          product = Product.where(account_id: current_tenant.id).find(id)
          min = integer_or_nil(attrs['min_stock'])
          reorder = integer_or_nil(attrs['reorder_quantity'])
          next if product.min_stock == min && product.reorder_quantity == reorder

          product.update_columns(min_stock: min, reorder_quantity: reorder, updated_at: Time.current)
          count += 1
        end
      end
      redirect_to purchasing_reorder_points_path(q: params[:q], page: params[:page]), notice: "#{count} produto(s) atualizado(s)."
    end

    private

    def integer_or_nil(value)
      number = Integer(value.to_s, 10, exception: false)
      number if number&.between?(1, 100_000)
    end
  end
end
