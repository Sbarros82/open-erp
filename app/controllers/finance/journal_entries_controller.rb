# frozen_string_literal: true

module Finance
  # Lancamentos contabeis (diario).
  class JournalEntriesController < BaseController
    before_action :set_entry, only: %i[show edit update reverse]

    def index
      scope = JournalEntry.where(date: period_from..period_to).includes(lines: :chart_account).ordered
      scope = scope.where('description ILIKE ?', "%#{params[:q]}%") if params[:q].present?
      @pagy, @entries = pagy(scope, items: 30)
    end

    def show; end

    def new
      @entry = JournalEntry.new(date: Date.current)
      2.times { @entry.lines.build }
    end

    def create
      @entry = JournalEntry.new(entry_params.merge(user: current_user))
      if @entry.save
        redirect_to finance_journal_entry_path(@entry), notice: "Lançamento nº #{@entry.number} registrado."
      else
        @entry.lines.build while @entry.lines.size < 2
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      redirect_to finance_journal_entry_path(@entry), alert: 'Este lançamento não pode ser editado; faça um estorno.' unless @entry.editable?
    end

    def update
      return redirect_to finance_journal_entry_path(@entry), alert: 'Lançamento bloqueado para edição.' unless @entry.editable?

      if @entry.update(entry_params)
        redirect_to finance_journal_entry_path(@entry), notice: 'Lançamento atualizado.'
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def reverse
      reversal = @entry.reverse!(date: parse_date(params[:date]) || Date.current, user: current_user)
      redirect_to finance_journal_entry_path(reversal), notice: "Lançamento nº #{@entry.number} estornado."
    rescue ActiveRecord::RecordInvalid
      redirect_to finance_journal_entry_path(@entry), alert: 'Este lançamento não pode ser estornado.'
    end

    private

    def set_entry
      @entry = JournalEntry.find(params[:id])
    end

    def entry_params
      params.require(:finance_journal_entry)
            .permit(:date, :description, lines_attributes: %i[id chart_account_id cost_center_id debit credit memo _destroy])
    end
  end
end
