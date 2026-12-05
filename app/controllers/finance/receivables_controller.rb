# frozen_string_literal: true

module Finance
  class ReceivablesController < ApplicationController
    before_action :require_account

    def index
      @source = params[:source].presence if params[:source].is_a?(String)
      filtered = @source ? receivables.where(source_key: @source) : receivables
      @pagy, @receivables = pagy(filtered.includes(:customer).order(:due_on, :id))
      @outstanding_cents = filtered.where(paid_at: nil).sum(:amount_cents)
      @paid_cents = filtered.where.not(paid_at: nil).sum(:amount_cents)
    end

    def pay
      receivables.find(params[:id]).record_payment!(user: current_user)
      source = params[:source].presence if params[:source].is_a?(String)
      redirect_to finance_receivables_path(source: source), notice: 'Baixa registrada.', status: :see_other
    rescue ActiveRecord::RecordInvalid => e
      redirect_to finance_receivables_path, alert: e.record.errors.full_messages.to_sentence, status: :see_other
    end

    private

    include Pagy::Backend

    def require_account
      raise ActiveRecord::RecordNotFound unless current_user.account
    end

    def receivables
      Receivable.where(account_id: current_user.account.id)
    end
  end
end
