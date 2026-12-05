# frozen_string_literal: true

module Finance
  # Contas bancarias e caixas.
  class BankAccountsController < BaseController
    before_action :set_bank_account, only: %i[edit update]

    def index
      @bank_accounts = BankAccount.ordered.includes(:chart_account)
    end

    def new
      @bank_account = BankAccount.new(opening_date: Date.current)
    end

    def create
      @bank_account = BankAccount.new(bank_account_params)
      if BankAccount.transaction { @bank_account.save }
        redirect_to finance_bank_accounts_path, notice: "Conta #{@bank_account.name} criada."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    # Saldo inicial nao e editado depois de criado: ajustes sao feitos por lancamento.
    def update
      if @bank_account.update(bank_account_params.except(:opening_balance, :opening_date, :chart_account_id))
        redirect_to finance_bank_accounts_path, notice: 'Conta atualizada.'
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_bank_account
      @bank_account = BankAccount.find(params[:id])
    end

    def bank_account_params
      params.require(:finance_bank_account).permit(:name, :bank_code, :bank_name, :agency, :account_number,
                                                   :opening_balance, :opening_date, :chart_account_id, :active,
                                                   :settlement_default)
    end
  end
end
