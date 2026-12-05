# frozen_string_literal: true

module Finance
  class ReceivablesController < ApplicationController
    protect_from_forgery with: :exception

    before_action :require_account

    def index
      @source = params[:source].presence if params[:source].is_a?(String)
      filtered = @source ? receivables.where(source_key: @source) : receivables
      @pagy, @receivables = pagy(filtered.includes(:customer).order(:due_on, :id))
      @outstanding_cents = filtered.where(paid_at: nil, voided_at: nil).sum(:amount_cents)
      @paid_cents = filtered.where.not(paid_at: nil).sum(:amount_cents)
    end

    def pay
      change_payment(:record_payment!, 'Recebimento baixado.')
    end

    def reverse
      change_payment(:reverse_payment!, 'Baixa estornada.')
    end

    private

    include Pagy::Backend

    def change_payment(action, notice)
      source = params[:source].presence if params[:source].is_a?(String)
      receivables.find(params[:id]).public_send(action, user: current_user)
      redirect_to finance_receivables_path(source: source), notice: notice, status: :see_other
    rescue ActiveRecord::RecordInvalid, Settleable::InvalidTransition => e
      redirect_to finance_receivables_path(source: source), alert: e.message, status: :see_other
    end

    def require_account
      raise ActiveRecord::RecordNotFound unless current_user.workspace_account
    end

    def receivables
      Receivable.where(account_id: current_user.workspace_account.id)
    end
  end
end
