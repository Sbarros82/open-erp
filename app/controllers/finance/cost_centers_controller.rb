# frozen_string_literal: true

module Finance
  # Centros de custo.
  class CostCentersController < BaseController
    before_action :set_cost_center, only: %i[edit update destroy]

    def index
      @cost_centers = CostCenter.ordered
    end

    def new
      @cost_center = CostCenter.new
    end

    def create
      @cost_center = CostCenter.new(cost_center_params)
      if @cost_center.save
        redirect_to finance_cost_centers_path, notice: 'Centro de custo criado.'
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      if @cost_center.update(cost_center_params)
        redirect_to finance_cost_centers_path, notice: 'Centro de custo atualizado.'
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @cost_center.destroy
        redirect_to finance_cost_centers_path, notice: 'Centro de custo excluído.'
      else
        redirect_to finance_cost_centers_path, alert: 'Centro de custo já usado em lançamentos. Desative-o.'
      end
    end

    private

    def set_cost_center
      @cost_center = CostCenter.find(params[:id])
    end

    def cost_center_params
      params.require(:finance_cost_center).permit(:code, :name, :active)
    end
  end
end
