# frozen_string_literal: true

module Finance
  # Conciliação bancária: importa o OFX e trata a fila de linhas pendentes.
  class ReconciliationsController < BaseController
    before_action :load_bank_accounts
    before_action :set_line, only: %i[match post_entry ignore undo]

    def index
      @bank_account = @bank_accounts.find_by(id: params[:bank_account_id]) || @bank_accounts.first
      return unless @bank_account

      ReconciliationRule.install_defaults!
      @status = StatementLine::STATUSES.key?(params[:status]) ? params[:status] : 'pending'
      lines = StatementLine.where(bank_account: @bank_account)
      @counts = lines.group(:status).count
      preload = { 'matched' => %i[cash_entry reconciled_by], 'posted' => %i[journal_entry reconciliation_rule reconciled_by],
                  'ignored' => %i[reconciled_by] }.fetch(@status, [])
      scope = lines.where(status: @status).ordered
      scope = scope.includes(*preload) if preload.any?
      @pagy, @lines = pagy(scope, items: 30)
      @suggestions = @status == 'pending' ? @lines.to_h { |l| [l.id, Reconciliation::Matcher.new(l)] } : {}
      @last_statement = BankStatement.where(bank_account: @bank_account).order(id: :desc).first
      @rules = ReconciliationRule.includes(:chart_account).ordered
      @chart_accounts = ChartAccount.analytic.active.ordered
    end

    def import
      bank = @bank_accounts.find(params[:bank_account_id])
      file = params[:file]
      return redirect_back_to(bank, alert: 'Escolha o arquivo OFX do extrato.') unless file.respond_to?(:read)

      result = Reconciliation::Importer.call(bank_account: bank, io: file, file_name: file.original_filename, user: current_user)
      redirect_back_to(bank, notice: "Extrato importado: #{result.imported} linhas novas, #{result.skipped} já importadas antes, " \
                                     "#{result.auto_posted} lançadas por regra.")
    rescue OfxParser::ParseError => e
      redirect_back_to(bank, alert: e.message)
    end

    def match
      kind, id = params[:candidate].to_s.split(':', 2)
      run { reconciler.match!(kind, id) }
    end

    def post_entry
      chart = ChartAccount.analytic.active.find_by(id: params[:chart_account_id])
      run { reconciler.post_to_account!(chart) }
    end

    def ignore
      run { reconciler.ignore! }
    end

    def undo
      run(notice: 'Linha voltou para pendente.') { reconciler.undo! }
    end

    # Confirma de uma vez todas as linhas pendentes que têm sugestão forte.
    def confirm_strong
      bank = @bank_accounts.find(params[:bank_account_id])
      done = 0
      StatementLine.where(bank_account: bank).pending.ordered.limit(200).each do |line|
        candidate = Reconciliation::Matcher.new(line).strong
        next unless candidate

        Reconciliation::Reconciler.new(line, user: current_user).match!(candidate.kind, candidate.record.id)
        done += 1
      rescue Reconciliation::Reconciler::Error, ActiveRecord::RecordInvalid
        next
      end
      redirect_back_to(bank, notice: "#{done} linhas conciliadas pelas sugestões.")
    end

    def create_rule
      rule = ReconciliationRule.new(params.require(:rule).permit(:pattern, :direction, :chart_account_id))
      bank = @bank_accounts.find_by(id: params[:bank_account_id])
      if rule.save
        redirect_back_to(bank, notice: "Regra \"#{rule.pattern}\" criada. Vale para os próximos extratos.")
      else
        redirect_back_to(bank, alert: rule.errors.full_messages.to_sentence)
      end
    end

    def destroy_rule
      ReconciliationRule.find(params[:id]).destroy!
      redirect_back_to(@bank_accounts.find_by(id: params[:bank_account_id]), notice: 'Regra removida.')
    end

    private

    def load_bank_accounts
      @bank_accounts = BankAccount.active.ordered
    end

    def set_line
      @line = StatementLine.find(params[:id])
    end

    def reconciler
      Reconciliation::Reconciler.new(@line, user: current_user)
    end

    def run(notice: 'Linha conciliada.')
      yield
      redirect_back_to(@line.bank_account, notice: notice, status: params[:status])
    rescue Reconciliation::Reconciler::Error, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
      message = e.respond_to?(:record) && e.record ? e.record.errors.full_messages.to_sentence : e.message
      redirect_back_to(@line.bank_account, alert: message, status: params[:status])
    end

    def redirect_back_to(bank, status: nil, **flash)
      redirect_to finance_reconciliations_path(bank_account_id: bank&.id, status: status.presence), flash
    end
  end
end
