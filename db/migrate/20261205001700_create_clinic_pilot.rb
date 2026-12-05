# frozen_string_literal: true

class CreateClinicPilot < ActiveRecord::Migration[7.2]
  def change
    create_table :clinic_professionals do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end

    create_table :clinic_procedures do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :duration_minutes, null: false
      t.bigint :price_cents, null: false
      t.timestamps
      t.check_constraint 'duration_minutes BETWEEN 5 AND 480 AND price_cents > 0',
                         name: 'clinic_procedures_valid_duration_and_price'
    end

    create_table :clinic_appointments do |t|
      t.references :account, null: false, foreign_key: true
      t.references :professional, null: false, foreign_key: { to_table: :clinic_professionals }
      t.references :procedure, null: false, foreign_key: { to_table: :clinic_procedures }
      t.references :customer, null: false, foreign_key: true
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.bigint :price_cents, null: false
      t.datetime :completed_at
      t.datetime :cancelled_at
      t.timestamps
      t.index %i[account_id starts_at], name: 'index_clinic_appointments_daily_schedule'
      t.index %i[professional_id starts_at ends_at], name: 'index_clinic_appointments_professional_slot'
      t.check_constraint 'ends_at > starts_at AND price_cents > 0', name: 'clinic_appointments_valid_slot'
      t.check_constraint 'completed_at IS NULL OR cancelled_at IS NULL', name: 'clinic_appointments_valid_status'
    end
  end
end
