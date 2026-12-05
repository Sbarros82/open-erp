# frozen_string_literal: true

module Purchasing
  # Página pública em que o fornecedor responde a cotação, sem login. O acesso é pelo link assinado.
  class SupplierQuotesController < ApplicationController
    skip_before_action :authenticate_user!
    skip_before_action :restrict_team_member
    # O link vale por si só, mesmo se a pessoa estiver logada em outra empresa no mesmo navegador.
    around_action :without_tenant
    before_action :load_invite
    layout 'supplier'

    def show
      @invite.update_column(:viewed_at, Time.current) if @invite.viewed_at.nil?
    end

    def update
      values = params.fetch(:answer, {}).permit(:delivery_days, :payment_terms, :notes, prices: {})
      @invite.answer!(price_params: values[:prices].to_h, delivery_days: values[:delivery_days],
                      payment_terms: values[:payment_terms], notes: values[:notes])
      redirect_to supplier_quote_path(token: params[:token]), notice: 'Cotação enviada. Obrigado!'
    rescue Quotation::InvalidTransition, ActiveRecord::RecordInvalid => e
      flash.now[:alert] = e.is_a?(ActiveRecord::RecordInvalid) ? @invite.errors.full_messages.to_sentence : e.message
      render :show, status: :unprocessable_entity
    end

    private

    def without_tenant(&block)
      ActsAsTenant.without_tenant(&block)
    end

    def load_invite
      @invite = QuotationInvite.find_by_token(params[:token])
      return render(plain: 'Link inválido ou expirado.', status: :not_found) unless @invite

      @quotation = @invite.quotation
      @items = @quotation.items.includes(:product)
      @company = Account.find(@quotation.account_id).company_name
      return if @quotation.status == 'sent'

      render plain: 'Esta cotação não está mais aberta.', status: :gone
    end
  end
end
