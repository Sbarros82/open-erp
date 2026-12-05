# frozen_string_literal: true

module Finance
  # Lançamento padrão: em qual conta cada tipo de baixa entra na contabilidade.
  class PostingRulesController < BaseController
    def index
      @rules = PostingRule.matrix
      @chart_accounts = ChartAccount.analytic.active.ordered
      @cost_centers = CostCenter.ordered
    end

    def update_all
      saved = 0
      PostingRule.transaction do
        (params[:rules]&.to_unsafe_h || {}).each_value do |attrs|
          event, origin = attrs.values_at('event', 'origin')
          next unless PostingRule::ORIGINS.dig(event, origin)

          rule = PostingRule.find_or_initialize_by(event: event, origin: origin)
          rule.chart_account = ChartAccount.find_by(id: attrs['chart_account_id'])
          rule.cost_center = CostCenter.find_by(id: attrs['cost_center_id'])
          rule.save!
          saved += 1
        end
      end
      redirect_to finance_posting_rules_path, notice: "Lançamento padrão salvo (#{saved} regras)."
    rescue ActiveRecord::RecordInvalid => e
      redirect_to finance_posting_rules_path, alert: "Não foi possível salvar: #{e.record.errors.full_messages.to_sentence}"
    end
  end
end
