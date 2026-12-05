# frozen_string_literal: true

module Finance
  # Plano de contas.
  class ChartAccountsController < BaseController
    before_action :set_chart_account, only: %i[edit update destroy]

    def index
      @chart_accounts = ChartAccount.ordered
      @used_ids = JournalLine.where(chart_account_id: @chart_accounts.map(&:id)).distinct.pluck(:chart_account_id).to_set
    end

    def new
      parent = ChartAccount.find_by(id: params[:parent_id])
      @chart_account = ChartAccount.new(parent: parent, kind: parent&.kind || 'expense',
                                        code: parent&.next_child_code, analytic: true)
    end

    def create
      @chart_account = ChartAccount.new(chart_account_params)
      if @chart_account.save
        redirect_to finance_chart_accounts_path, notice: "Conta #{@chart_account.label} criada."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      if @chart_account.update(chart_account_params)
        redirect_to finance_chart_accounts_path, notice: "Conta #{@chart_account.label} atualizada."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @chart_account.destroy
        redirect_to finance_chart_accounts_path, notice: 'Conta excluída.'
      else
        redirect_to finance_chart_accounts_path,
                    alert: "Não é possível excluir: #{@chart_account.errors.full_messages.to_sentence}. Desative a conta."
      end
    end

    # Instala o plano de contas padrao para clinicas (nao mexe em contas existentes).
    def install_template
      created = ChartTemplate.install!
      redirect_to finance_chart_accounts_path, notice: "Plano de contas padrão instalado: #{created} contas criadas."
    end

    private

    def set_chart_account
      @chart_account = ChartAccount.find(params[:id])
    end

    def chart_account_params
      params.require(:finance_chart_account).permit(:parent_id, :code, :name, :kind, :analytic, :active)
    end
  end
end
