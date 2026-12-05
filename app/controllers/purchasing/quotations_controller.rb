# frozen_string_literal: true

module Purchasing
  # Cotações com fornecedores (somente o administrador da empresa).
  class QuotationsController < ApplicationController
    include Pagy::Backend
    helper FinanceHelper

    before_action :set_quotation, except: %i[index new create check_reorder]

    def index
      @suggestions = ReorderSuggestion.for(current_tenant.id)
      @pagy, @quotations = pagy(Quotation.includes(:invites).ordered)
      @item_counts = QuotationItem.where(quotation_id: @quotations.map(&:id)).group(:quotation_id).count
    end

    def new
      @quotation = Quotation.new(respond_by: Date.current + 3)
      @rows = ReorderSuggestion.for(current_tenant.id).first(Quotation::MAX_ITEMS).map { |s| { product_id: s.product.id, quantity: s.quantity } }
      load_catalog
    end

    def create
      values = params.require(:quotation).permit(:respond_by, :notes, rows: %i[product_id quantity])
      @rows = Array(values[:rows]).map(&:to_h).reject { |r| r['product_id'].blank? }
      @quotation = Quotation.new(respond_by: values[:respond_by], notes: values[:notes], created_by: current_user)
      @rows.each { |r| @quotation.items.build(product: products.find_by(id: r['product_id']), quantity: r['quantity']) }
      if @quotation.items.empty?
        @quotation.errors.add(:base, 'Inclua ao menos um item.')
      elsif @quotation.save
        return redirect_to purchasing_quotation_path(@quotation), notice: 'Cotação criada. Agora escolha os fornecedores.'
      end
      load_catalog
      render :new, status: :unprocessable_entity
    end

    def show
      @suppliers = Supplier.where(account_id: current_tenant.id).where.not(id: @quotation.invites.select(:supplier_id)).order(:name)
    end

    def add_suppliers
      ids = Array(params[:supplier_ids]).compact_blank
      Supplier.where(account_id: current_tenant.id, id: ids).find_each { |s| @quotation.invites.find_or_create_by!(supplier: s) }
      redirect_to purchasing_quotation_path(@quotation), notice: "#{ids.size} fornecedor(es) incluído(s)."
    end

    def send_invites
      @quotation.send_invites!(url_for: ->(invite) { supplier_quote_url(token: invite.token) })
      redirect_to purchasing_quotation_path(@quotation),
                  notice: 'Cotação enviada. Fornecedores com e-mail recebem o link; para os outros, copie o link ou mande pelo WhatsApp.'
    rescue Quotation::InvalidTransition => e
      redirect_to purchasing_quotation_path(@quotation), alert: e.message
    end

    def award
      invite = @quotation.invites.find(params[:invite_id])
      doc = @quotation.award!(invite, user: current_user)
      redirect_to operations_document_path(kind: 'purchase', id: doc),
                  notice: "Cotação aprovada: compra em rascunho criada com os preços de #{invite.supplier.name}. Confira e confirme o recebimento."
    rescue Quotation::InvalidTransition, ActiveRecord::RecordInvalid => e
      redirect_to purchasing_quotation_path(@quotation), alert: e.message
    end

    def cancel
      @quotation.cancel!
      redirect_to purchasing_quotations_path, notice: 'Cotação cancelada.'
    rescue Quotation::InvalidTransition => e
      redirect_to purchasing_quotation_path(@quotation), alert: e.message
    end

    def check_reorder
      quotation = ReorderSuggestion.create_draft!(current_tenant.id, user: current_user)
      if quotation
        redirect_to purchasing_quotation_path(quotation), notice: 'Cotação criada com os itens abaixo do estoque mínimo.'
      else
        redirect_to purchasing_quotations_path, notice: 'Nenhum produto abaixo do estoque mínimo fora de cotação aberta.'
      end
    end

    private

    def set_quotation
      scope = action_name == 'show' ? Quotation.includes(items: :product, invites: %i[supplier prices]) : Quotation
      @quotation = scope.find(params[:id])
    end

    def products
      Product.where(account_id: current_tenant.id)
    end

    def load_catalog
      @products = products.order(:name)
    end
  end
end
