# frozen_string_literal: true

module Finance
  class CashEntriesController < ApplicationController
    include Pagy::Backend

    def index
      account = current_user.workspace_account
      raise ActiveRecord::RecordNotFound unless account

      entries = CashEntry.where(account: account)
      @inflows_cents = entries.where('amount_cents > 0').sum(:amount_cents)
      @outflows_cents = -entries.where('amount_cents < 0').sum(:amount_cents)
      @balance_cents = @inflows_cents - @outflows_cents
      @pagy, @entries = pagy(entries.includes(:recorded_by).order(occurred_at: :desc, id: :desc))
      @journal_entries = ActsAsTenant.with_tenant(account) do
        Finance::JournalEntry.where(source_type: 'Finance::CashEntry', source_id: @entries.map(&:id)).index_by(&:source_id)
      end
    end
  end
end
