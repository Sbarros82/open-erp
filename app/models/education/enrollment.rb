# frozen_string_literal: true

module Education
  class Enrollment < ApplicationRecord
    self.table_name = 'education_enrollments'

    class CapacityReached < StandardError; end

    belongs_to :account
    belongs_to :cohort, class_name: 'Education::Cohort'
    belongs_to :customer
    validates :first_due_on, presence: true
    validates :customer_id, uniqueness: { scope: %i[account_id cohort_id] }
    validates :total_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 9_999_999_999 }
    validates :installments, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 24 }
    validate :valid_company_and_amount

    def confirm!
      # Serialize confirmations for one cohort so the last seat cannot be allocated twice.
      locked_cohort = Cohort.where(account_id: account_id).find(cohort_id)
      locked_cohort.with_lock do
        with_lock do
          next self if confirmed_at?

          filled = self.class.where(account_id: account_id, cohort_id: cohort_id).where.not(confirmed_at: nil).count
          raise CapacityReached, 'Esta turma não tem vagas disponíveis.' if filled >= locked_cohort.capacity

          base, remainder = total_cents.divmod(installments)
          installments.times do |index|
            Finance::Receivable.create!(
              account_id: account_id, customer_id: customer_id, source_key: source_key,
              description: "Matrícula: #{locked_cohort.course_name}", installment_number: index + 1,
              amount_cents: base + (index < remainder ? 1 : 0), due_on: first_due_on >> index
            )
          end
          update!(confirmed_at: Time.current)
        end
      end
    end

    def source_key
      "education/enrollment/#{id}"
    end

    private

    def valid_company_and_amount
      errors.add(:cohort, 'não pertence a esta empresa') if cohort && cohort.account_id != account_id
      errors.add(:customer, 'não pertence a esta empresa') if customer && customer.account_id != account_id
      return unless total_cents && installments && total_cents < installments

      errors.add(:total_cents, 'precisa ter pelo menos um centavo por parcela')
    end
  end
end
