# frozen_string_literal: true

module Operations
  class DocumentsController < ApplicationController
    include Pagy::Backend

    before_action :require_company

    def index
      @pagy, @documents = pagy(documents.includes(@purchase ? :supplier : :customer, :items).order(id: :desc))
    end

    def new
      @document = documents.new(first_due_on: Date.current, installments: 1)
      @rows = []
      load_catalog
    end

    def create
      values = params.require(:document).permit(:party_id, :first_due_on, :installments,
                                                rows: %i[product_id quantity amount])
      @rows = Array(values[:rows]).reject { |row| row.values.all?(&:blank?) }
      @document = documents.new(created_by: current_user, first_due_on: values[:first_due_on],
                                installments: values[:installments])
      @document.public_send(@purchase ? :supplier= : :customer=, counterparties.find_by(id: values[:party_id]))
      @rows.take(11).each do |row|
        @document.items.build(product: products.find_by(id: row[:product_id]),
                              quantity: row[:quantity], unit_price_cents: Finance::Money.parse_cents(row[:amount]))
      end

      if @document.save
        redirect_to operations_document_path(kind: @kind, id: @document), notice: 'Rascunho salvo.', status: :see_other
      else
        @rows = @rows.take(10)
        load_catalog
        render :new, status: :unprocessable_entity
      end
    end

    def show
      @document = documents.includes(items: :product).find(params[:id])
    end

    def confirm
      apply_action(:confirm!, @purchase ? 'Entrada confirmada e contas a pagar geradas.' : 'Saída confirmada e contas a receber geradas.')
    end

    def cancel
      apply_action(:cancel!, 'Operação cancelada. Os efeitos da confirmação foram estornados, quando aplicável.')
    end

    private

    def apply_action(action, notice)
      document = documents.find(params[:id])
      document.public_send(action, user: current_user)
      redirect_to operations_document_path(kind: @kind, id: document), notice: notice, status: :see_other
    rescue StockMovement::InsufficientStock, StockMovement::InvalidMovement, Document::InvalidTransition, Finance::Settleable::InvalidTransition,
           ActiveRecord::RecordInvalid => e
      redirect_to operations_document_path(kind: @kind, id: document), alert: e.message, status: :see_other
    end

    def require_company
      @kind = params[:kind]
      @purchase = @kind == 'purchase'
      @account = current_user.account
      raise ActiveRecord::RecordNotFound unless @account && %w[purchase sale].include?(@kind)
    end

    def documents
      Document.where(account_id: @account.id, kind: @kind)
    end

    def products
      Product.where(account_id: @account.id)
    end

    def counterparties
      (@purchase ? Supplier : Customer).where(account_id: @account.id)
    end

    def load_catalog
      @products = products.order(:name, :id)
      @parties = counterparties.order(:name, :id)
    end
  end
end
