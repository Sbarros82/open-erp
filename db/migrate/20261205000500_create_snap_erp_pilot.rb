# frozen_string_literal: true

class CreateSnapErpPilot < ActiveRecord::Migration[7.2]
  def change
    create_table :education_cohorts do |t|
      t.references :account, null: false, foreign_key: true
      t.string :course_name, null: false
      t.string :name, null: false
      t.date :starts_on
      t.integer :capacity, null: false
      t.timestamps
      t.check_constraint 'capacity > 0', name: 'education_cohorts_positive_capacity'
    end

    create_table :education_enrollments do |t|
      t.references :account, null: false, foreign_key: true
      t.references :cohort, null: false, foreign_key: { to_table: :education_cohorts }
      t.references :customer, null: false, foreign_key: true
      t.bigint :total_cents, null: false
      t.integer :installments, null: false
      t.date :first_due_on, null: false
      t.datetime :confirmed_at
      t.timestamps
      t.index %i[account_id cohort_id customer_id], unique: true, name: 'index_education_enrollments_identity'
      t.check_constraint 'installments BETWEEN 1 AND 24 AND total_cents >= installments',
                         name: 'education_enrollments_valid_amount'
    end

    create_table :finance_receivables do |t|
      t.references :account, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.string :source_key, null: false
      t.string :description, null: false
      t.integer :installment_number, null: false
      t.bigint :amount_cents, null: false
      t.date :due_on, null: false
      t.datetime :paid_at
      t.references :paid_by, foreign_key: { to_table: :users }
      t.timestamps
      t.index %i[account_id source_key installment_number], unique: true, name: 'index_finance_receivables_source'
      t.index %i[account_id due_on], name: 'index_finance_receivables_due'
      t.check_constraint 'amount_cents > 0 AND installment_number > 0', name: 'finance_receivables_valid_amount'
      t.check_constraint '(paid_at IS NULL) = (paid_by_id IS NULL)', name: 'finance_receivables_payment_audit'
    end
  end
end
