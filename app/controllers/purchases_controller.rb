# frozen_string_literal: true

class PurchasesController < ApplicationController
  before_action :require_account
  before_action :load_suppliers, only: %i[new edit create update]
  before_action :set_purchase, only: %i[show edit update destroy]
  include Pagy::Backend
  # GET /purchases
  # GET /purchases.json
  def index
    purchases = company_purchases
    @pagy, @purchases = pagy(purchases)
  end

  # GET /purchases/1
  # GET /purchases/1.json
  def show; end

  # GET /purchases/new
  def new
    @purchase = company_purchases.new
    @purchase_products = @purchase.purchase_products.build
  end

  # GET /purchases/1/edit
  def edit; end

  # POST /purchases
  # POST /purchases.json
  def create
    @purchase = company_purchases.new(purchase_params)
    respond_to do |format|
      if @purchase.save
        format.html { redirect_to @purchase, notice: t('purchases.created') }
        format.json { render :show, status: :created, location: @purchase }
      else
        format.html { render :new }
        format.json { render json: @purchase.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /purchases/1
  # PATCH/PUT /purchases/1.json
  def update
    respond_to do |format|
      if @purchase.update(purchase_params)
        format.html { redirect_to @purchase, notice: t('purchases.updated') }
        format.json { render :show, status: :ok, location: @purchase }
      else
        format.html { render :edit }
        format.json { render json: @purchase.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /purchases/1
  # DELETE /purchases/1.json
  def destroy
    @purchase.destroy
    respond_to do |format|
      format.html { redirect_to purchases_url, notice: t('purchases.destroyed') }
      format.json { head :no_content }
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_purchase
    @purchase = company_purchases.find(params[:id])
  end

  def require_account
    raise ActiveRecord::RecordNotFound unless current_user.account
  end

  def company_purchases
    Purchase.where(account_id: current_user.account.id)
  end

  def load_suppliers
    @suppliers = Supplier.where(account_id: current_user.account.id).order(:name)
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def purchase_params
    params.require(:purchase).permit(:value, :supplier_id,
                                     purchase_products_attributes: %i[id product_id
                                                                      quantity value store_entrance
                                                                      _destroy])
  end
end
