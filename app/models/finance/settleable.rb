# frozen_string_literal: true

module Finance
  module Settleable
    class InvalidTransition < StandardError; end

    def record_payment!(user:)
      ensure_finance_account!(user)

      with_lock do
        raise InvalidTransition, 'Este título foi cancelado.' if voided_at?
        next self if paid_at?

        now = Time.current
        CashEntry.create!(account_id: account_id, recorded_by: user, source_key: cash_source_key,
                          description: description, amount_cents: payment_sign * amount_cents, occurred_at: now)
        update!(paid_at: now, paid_by: user)
        self
      end
    end

    def reverse_payment!(user:)
      ensure_finance_account!(user)

      with_lock do
        next self unless paid_at?

        originals = CashEntry.where(account_id: account_id, source_key: cash_source_key, reverses_id: nil)
        original = originals.order(id: :desc).first
        raise InvalidTransition, 'Não há baixa conciliada para estornar.' unless original

        CashEntry.create!(account_id: account_id, recorded_by: user, source_key: cash_source_key,
                          reverses: original, description: "Estorno: #{description}",
                          amount_cents: -original.amount_cents, occurred_at: Time.current)
        update!(paid_at: nil, paid_by: nil)
        self
      end
    end

    def void!
      with_lock do
        raise InvalidTransition, 'Estorne a baixa deste título antes de cancelar a operação.' if paid_at?

        update!(voided_at: Time.current) unless voided_at?
        self
      end
    end

    private

    def ensure_finance_account!(user)
      return if user.workspace_access?(:finance) && user.workspace_account.id == account_id

      raise InvalidTransition, 'Empresa inválida para esta operação.'
    end
  end
end
