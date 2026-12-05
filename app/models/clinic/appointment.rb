# frozen_string_literal: true

module Clinic
  class Appointment < ApplicationRecord
    self.table_name = 'clinic_appointments'

    class InvalidTransition < StandardError; end

    belongs_to :account
    belongs_to :professional, class_name: 'Clinic::Professional'
    belongs_to :procedure, class_name: 'Clinic::Procedure'
    belongs_to :customer

    before_validation :snapshot_procedure, on: :create
    before_create :reserve_slot
    validates :starts_at, :ends_at, presence: true
    validates :price_cents, numericality: { only_integer: true, greater_than: 0 }
    validate :records_belong_to_account

    def source_key
      "clinic/appointment/#{id}"
    end

    def status_label
      return 'Concluído' if completed_at?
      return 'Cancelado' if cancelled_at?

      'Agendado'
    end

    def complete!
      with_lock do
        next self if completed_at?

        raise InvalidTransition, 'Um atendimento cancelado não pode ser concluído.' if cancelled_at?
        raise InvalidTransition, 'O horário do atendimento ainda não começou.' if starts_at > Time.current

        Finance::Receivable.create!(
          account: account, customer: customer, source_key: source_key,
          description: "Atendimento: #{procedure.name}", installment_number: 1,
          amount_cents: price_cents, due_on: Date.current
        )
        update!(completed_at: Time.current)
        self
      end
    end

    def cancel!
      with_lock do
        raise InvalidTransition, 'Um atendimento concluído não pode ser cancelado nesta versão.' if completed_at?

        update!(cancelled_at: Time.current) unless cancelled_at?
        self
      end
    end

    private

    def snapshot_procedure
      return unless procedure

      self.price_cents = procedure.price_cents
      self.ends_at = starts_at + procedure.duration_minutes.minutes if starts_at
    end

    def records_belong_to_account
      { professional: professional, procedure: procedure, customer: customer }.each do |association, record|
        errors.add(association, 'não pertence a esta empresa') if record && record.account_id != account_id
      end
    end

    def reserve_slot
      # Serialize the check and insert for each professional; cancelled slots do not occupy the agenda.
      professional.with_lock do
        overlap = self.class.where(account_id: account_id, professional_id: professional_id, cancelled_at: nil)
                      .where('starts_at < ? AND ends_at > ?', ends_at, starts_at)
        if overlap.exists?
          errors.add(:starts_at, 'já está ocupado para este profissional')
          throw :abort
        end
      end
    end
  end
end
