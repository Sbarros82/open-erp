# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_12_05_220000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pgcrypto"
  enable_extension "plpgsql"

  create_table "account_features", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "feature_id", null: false
    t.boolean "is_enabled", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "accounts", force: :cascade do |t|
    t.string "company_name"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_accounts_on_user_id"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", precision: nil, null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "balances", force: :cascade do |t|
    t.bigint "deposit_id", null: false
    t.integer "physical_balance", null: false
    t.integer "virtual_balance", null: false
    t.bigint "stock_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stock_id", "deposit_id"], name: "index_balances_on_stock_id_and_deposit_id", unique: true
    t.index ["stock_id"], name: "index_balances_on_stock_id"
  end

  create_table "bling_data", force: :cascade do |t|
    t.string "access_token"
    t.integer "expires_in"
    t.datetime "expires_at"
    t.string "token_type"
    t.text "scope"
    t.string "refresh_token"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_bling_data_on_account_id"
  end

  create_table "bling_module_situations", force: :cascade do |t|
    t.integer "situation_id", null: false
    t.string "name", null: false
    t.integer "inherited_id"
    t.string "color"
    t.integer "module_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["situation_id"], name: "index_bling_module_situations_on_situation_id", unique: true
  end

  create_table "bling_order_items", force: :cascade do |t|
    t.string "bling_order_id"
    t.string "codigo"
    t.string "unidade"
    t.integer "quantidade"
    t.decimal "desconto"
    t.decimal "valor"
    t.decimal "aliquotaIPI"
    t.text "descricao"
    t.text "descricaoDetalhada"
    t.string "situation_id"
    t.string "store_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "date"
    t.datetime "alteration_date"
    t.string "marketplace_code_id"
    t.integer "bling_id"
    t.bigint "account_id"
    t.decimal "value"
    t.jsonb "items"
    t.date "collected_alteration_date"
    t.string "original_situation_id"
    t.index ["account_id"], name: "index_bling_order_items_on_account_id"
    t.index ["bling_order_id"], name: "index_bling_order_items_on_bling_order_id", unique: true
    t.index ["date"], name: "index_bling_order_items_on_date"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_categories_on_account_id"
  end

  create_table "clinic_appointments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "professional_id", null: false
    t.bigint "procedure_id", null: false
    t.bigint "customer_id", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.bigint "price_cents", null: false
    t.datetime "completed_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "starts_at"], name: "index_clinic_appointments_daily_schedule"
    t.index ["account_id"], name: "index_clinic_appointments_on_account_id"
    t.index ["customer_id"], name: "index_clinic_appointments_on_customer_id"
    t.index ["procedure_id"], name: "index_clinic_appointments_on_procedure_id"
    t.index ["professional_id", "starts_at", "ends_at"], name: "index_clinic_appointments_professional_slot"
    t.index ["professional_id"], name: "index_clinic_appointments_on_professional_id"
    t.check_constraint "completed_at IS NULL OR cancelled_at IS NULL", name: "clinic_appointments_valid_status"
    t.check_constraint "ends_at > starts_at AND price_cents > 0", name: "clinic_appointments_valid_slot"
  end

  create_table "clinic_procedures", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.integer "duration_minutes", null: false
    t.bigint "price_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_clinic_procedures_on_account_id"
    t.check_constraint "duration_minutes >= 5 AND duration_minutes <= 480 AND price_cents > 0", name: "clinic_procedures_valid_duration_and_price"
  end

  create_table "clinic_professionals", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_clinic_professionals_on_account_id"
  end

  create_table "customers", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.string "cellphone"
    t.string "phone"
    t.string "cpf"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_customers_on_account_id"
  end

  create_table "education_cohorts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "course_name", null: false
    t.string "name", null: false
    t.date "starts_on"
    t.integer "capacity", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_education_cohorts_on_account_id"
    t.check_constraint "capacity > 0", name: "education_cohorts_positive_capacity"
  end

  create_table "education_enrollments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "cohort_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "total_cents", null: false
    t.integer "installments", null: false
    t.date "first_due_on", null: false
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "cohort_id", "customer_id"], name: "index_education_enrollments_identity", unique: true
    t.index ["account_id"], name: "index_education_enrollments_on_account_id"
    t.index ["cohort_id"], name: "index_education_enrollments_on_cohort_id"
    t.index ["customer_id"], name: "index_education_enrollments_on_customer_id"
    t.check_constraint "installments >= 1 AND installments <= 24 AND total_cents >= installments", name: "education_enrollments_valid_amount"
  end

  create_table "features", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "is_enabled", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "feature_key", default: 0, null: false
  end

  create_table "finance_accounting_periods", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "year", null: false
    t.integer "month", null: false
    t.boolean "closed", default: false, null: false
    t.datetime "closed_at"
    t.bigint "closed_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "year", "month"], name: "idx_finance_periods_account_year_month", unique: true
  end

  create_table "finance_bank_accounts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "chart_account_id", null: false
    t.string "name", null: false
    t.string "bank_code"
    t.string "bank_name"
    t.string "agency"
    t.string "account_number"
    t.decimal "opening_balance", precision: 14, scale: 2, default: "0.0", null: false
    t.date "opening_date"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "settlement_default", default: false, null: false
    t.index ["account_id"], name: "index_finance_bank_accounts_on_account_id"
    t.index ["chart_account_id"], name: "index_finance_bank_accounts_on_chart_account_id"
  end

  create_table "finance_bank_statements", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "bank_account_id", null: false
    t.bigint "imported_by_id", null: false
    t.string "file_name", null: false
    t.date "starts_on"
    t.date "ends_on"
    t.bigint "ledger_balance_cents"
    t.integer "lines_count", default: 0, null: false
    t.integer "skipped_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_finance_bank_statements_on_account_id"
    t.index ["bank_account_id"], name: "index_finance_bank_statements_on_bank_account_id"
    t.index ["imported_by_id"], name: "index_finance_bank_statements_on_imported_by_id"
  end

  create_table "finance_cash_entries", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "recorded_by_id", null: false
    t.bigint "reverses_id"
    t.string "source_key", null: false
    t.string "description", null: false
    t.bigint "amount_cents", null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "bank_account_id"
    t.index ["account_id", "occurred_at"], name: "index_finance_cash_entries_period"
    t.index ["account_id", "source_key"], name: "index_finance_cash_entries_source"
    t.index ["account_id"], name: "index_finance_cash_entries_on_account_id"
    t.index ["bank_account_id"], name: "index_finance_cash_entries_on_bank_account_id"
    t.index ["recorded_by_id"], name: "index_finance_cash_entries_on_recorded_by_id"
    t.index ["reverses_id"], name: "index_finance_cash_entries_on_reverses_id", unique: true
    t.check_constraint "amount_cents <> 0", name: "finance_cash_entries_nonzero_amount"
  end

  create_table "finance_chart_accounts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "parent_id"
    t.string "code", null: false
    t.string "name", null: false
    t.string "kind", null: false
    t.boolean "analytic", default: true, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "code"], name: "index_finance_chart_accounts_on_account_id_and_code", unique: true
    t.index ["parent_id"], name: "index_finance_chart_accounts_on_parent_id"
  end

  create_table "finance_cost_centers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "code", null: false
    t.string "name", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "code"], name: "index_finance_cost_centers_on_account_id_and_code", unique: true
  end

  create_table "finance_data", force: :cascade do |t|
    t.date "date"
    t.decimal "income"
    t.decimal "expense"
    t.decimal "fixed_amount"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "finance_journal_entries", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "number", null: false
    t.date "date", null: false
    t.string "lot", default: "000001", null: false
    t.string "description", null: false
    t.string "status", default: "posted", null: false
    t.string "source_type"
    t.bigint "source_id"
    t.bigint "reversal_of_id"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "date"], name: "index_finance_journal_entries_on_account_id_and_date"
    t.index ["account_id", "number"], name: "index_finance_journal_entries_on_account_id_and_number", unique: true
    t.index ["reversal_of_id"], name: "index_finance_journal_entries_on_reversal_of_id"
    t.index ["source_type", "source_id"], name: "index_finance_journal_entries_on_source_type_and_source_id"
  end

  create_table "finance_journal_lines", force: :cascade do |t|
    t.bigint "journal_entry_id", null: false
    t.bigint "chart_account_id", null: false
    t.bigint "cost_center_id"
    t.decimal "debit", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "credit", precision: 14, scale: 2, default: "0.0", null: false
    t.string "memo"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chart_account_id"], name: "index_finance_journal_lines_on_chart_account_id"
    t.index ["cost_center_id"], name: "index_finance_journal_lines_on_cost_center_id"
    t.index ["journal_entry_id"], name: "index_finance_journal_lines_on_journal_entry_id"
  end

  create_table "finance_payables", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "supplier_id", null: false
    t.string "source_key", null: false
    t.string "description", null: false
    t.integer "installment_number", default: 1, null: false
    t.bigint "amount_cents", null: false
    t.date "due_on", null: false
    t.datetime "paid_at"
    t.bigint "paid_by_id"
    t.datetime "voided_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "due_on"], name: "index_finance_payables_due"
    t.index ["account_id", "source_key", "installment_number"], name: "index_finance_payables_source", unique: true
    t.index ["account_id"], name: "index_finance_payables_on_account_id"
    t.index ["paid_by_id"], name: "index_finance_payables_on_paid_by_id"
    t.index ["supplier_id"], name: "index_finance_payables_on_supplier_id"
    t.check_constraint "(paid_at IS NULL) = (paid_by_id IS NULL)", name: "finance_payables_payment_audit"
    t.check_constraint "amount_cents > 0 AND installment_number > 0", name: "finance_payables_valid_amount"
    t.check_constraint "paid_at IS NULL OR voided_at IS NULL", name: "finance_payables_payment_or_void"
  end

  create_table "finance_posting_rules", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "event", null: false
    t.string "origin", null: false
    t.bigint "chart_account_id", null: false
    t.bigint "cost_center_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "event", "origin"], name: "idx_finance_posting_rules_identity", unique: true
    t.index ["account_id"], name: "index_finance_posting_rules_on_account_id"
    t.index ["chart_account_id"], name: "index_finance_posting_rules_on_chart_account_id"
    t.index ["cost_center_id"], name: "index_finance_posting_rules_on_cost_center_id"
    t.check_constraint "event::text = ANY (ARRAY['receipt'::character varying, 'payment'::character varying]::text[])", name: "finance_posting_rules_valid_event"
  end

  create_table "finance_receivables", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "customer_id", null: false
    t.string "source_key", null: false
    t.string "description", null: false
    t.integer "installment_number", null: false
    t.bigint "amount_cents", null: false
    t.date "due_on", null: false
    t.datetime "paid_at"
    t.bigint "paid_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "voided_at"
    t.index ["account_id", "due_on"], name: "index_finance_receivables_due"
    t.index ["account_id", "source_key", "installment_number"], name: "index_finance_receivables_source", unique: true
    t.index ["account_id"], name: "index_finance_receivables_on_account_id"
    t.index ["customer_id"], name: "index_finance_receivables_on_customer_id"
    t.index ["paid_by_id"], name: "index_finance_receivables_on_paid_by_id"
    t.check_constraint "(paid_at IS NULL) = (paid_by_id IS NULL)", name: "finance_receivables_payment_audit"
    t.check_constraint "amount_cents > 0 AND installment_number > 0", name: "finance_receivables_valid_amount"
    t.check_constraint "paid_at IS NULL OR voided_at IS NULL", name: "finance_receivables_payment_or_void"
  end

  create_table "finance_reconciliation_rules", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "pattern", null: false
    t.string "direction", default: "debit", null: false
    t.bigint "chart_account_id", null: false
    t.bigint "cost_center_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_finance_reconciliation_rules_on_account_id"
    t.index ["chart_account_id"], name: "index_finance_reconciliation_rules_on_chart_account_id"
    t.index ["cost_center_id"], name: "index_finance_reconciliation_rules_on_cost_center_id"
    t.check_constraint "direction::text = ANY (ARRAY['debit'::character varying, 'credit'::character varying, 'any'::character varying]::text[])", name: "finance_reconciliation_rules_direction"
  end

  create_table "finance_statement_lines", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "bank_statement_id", null: false
    t.bigint "bank_account_id", null: false
    t.string "fitid", null: false
    t.date "posted_on", null: false
    t.bigint "amount_cents", null: false
    t.string "name"
    t.string "memo"
    t.string "status", default: "pending", null: false
    t.bigint "cash_entry_id"
    t.bigint "journal_entry_id"
    t.bigint "reconciliation_rule_id"
    t.bigint "reconciled_by_id"
    t.datetime "reconciled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status", "posted_on"], name: "idx_finance_statement_lines_queue"
    t.index ["account_id"], name: "index_finance_statement_lines_on_account_id"
    t.index ["bank_account_id", "fitid"], name: "idx_finance_statement_lines_fitid", unique: true
    t.index ["bank_account_id"], name: "index_finance_statement_lines_on_bank_account_id"
    t.index ["bank_statement_id"], name: "index_finance_statement_lines_on_bank_statement_id"
    t.index ["cash_entry_id"], name: "index_finance_statement_lines_on_cash_entry_id", unique: true
    t.index ["journal_entry_id"], name: "index_finance_statement_lines_on_journal_entry_id"
    t.index ["reconciled_by_id"], name: "index_finance_statement_lines_on_reconciled_by_id"
    t.index ["reconciliation_rule_id"], name: "index_finance_statement_lines_on_reconciliation_rule_id"
    t.check_constraint "amount_cents <> 0", name: "finance_statement_lines_nonzero"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'matched'::character varying, 'posted'::character varying, 'ignored'::character varying]::text[])", name: "finance_statement_lines_status"
  end

  create_table "good_job_batches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "description"
    t.jsonb "serialized_properties"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_discard"
    t.text "callback_queue_name"
    t.integer "callback_priority"
    t.datetime "enqueued_at"
    t.datetime "discarded_at"
    t.datetime "finished_at"
  end

  create_table "good_job_executions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "active_job_id", null: false
    t.text "job_class"
    t.text "queue_name"
    t.jsonb "serialized_params"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.text "error"
    t.integer "error_event", limit: 2
    t.text "error_backtrace", array: true
    t.uuid "process_id"
    t.interval "duration"
    t.index ["active_job_id", "created_at"], name: "index_good_job_executions_on_active_job_id_and_created_at"
    t.index ["process_id", "created_at"], name: "index_good_job_executions_on_process_id_and_created_at"
  end

  create_table "good_job_processes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "state"
    t.integer "lock_type", limit: 2
  end

  create_table "good_job_settings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "key"
    t.jsonb "value"
    t.index ["key"], name: "index_good_job_settings_on_key", unique: true
  end

  create_table "good_jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "queue_name"
    t.integer "priority"
    t.jsonb "serialized_params"
    t.datetime "scheduled_at"
    t.datetime "performed_at"
    t.datetime "finished_at"
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "active_job_id"
    t.text "concurrency_key"
    t.text "cron_key"
    t.uuid "retried_good_job_id"
    t.datetime "cron_at"
    t.uuid "batch_id"
    t.uuid "batch_callback_id"
    t.boolean "is_discrete"
    t.integer "executions_count"
    t.text "job_class"
    t.integer "error_event", limit: 2
    t.text "labels", array: true
    t.uuid "locked_by_id"
    t.datetime "locked_at"
    t.index ["active_job_id", "created_at"], name: "index_good_jobs_on_active_job_id_and_created_at"
    t.index ["batch_callback_id"], name: "index_good_jobs_on_batch_callback_id", where: "(batch_callback_id IS NOT NULL)"
    t.index ["batch_id"], name: "index_good_jobs_on_batch_id", where: "(batch_id IS NOT NULL)"
    t.index ["concurrency_key"], name: "index_good_jobs_on_concurrency_key_when_unfinished", where: "(finished_at IS NULL)"
    t.index ["cron_key", "created_at"], name: "index_good_jobs_on_cron_key_and_created_at_cond", where: "(cron_key IS NOT NULL)"
    t.index ["cron_key", "cron_at"], name: "index_good_jobs_on_cron_key_and_cron_at_cond", unique: true, where: "(cron_key IS NOT NULL)"
    t.index ["finished_at"], name: "index_good_jobs_jobs_on_finished_at", where: "((retried_good_job_id IS NULL) AND (finished_at IS NOT NULL))"
    t.index ["labels"], name: "index_good_jobs_on_labels", where: "(labels IS NOT NULL)", using: :gin
    t.index ["locked_by_id"], name: "index_good_jobs_on_locked_by_id", where: "(locked_by_id IS NOT NULL)"
    t.index ["priority", "created_at"], name: "index_good_job_jobs_for_candidate_lookup", where: "(finished_at IS NULL)"
    t.index ["priority", "created_at"], name: "index_good_jobs_jobs_on_priority_created_at_when_unfinished", order: { priority: "DESC NULLS LAST" }, where: "(finished_at IS NULL)"
    t.index ["priority", "scheduled_at"], name: "index_good_jobs_on_priority_scheduled_at_unfinished_unlocked", where: "((finished_at IS NULL) AND (locked_by_id IS NULL))"
    t.index ["queue_name", "scheduled_at"], name: "index_good_jobs_on_queue_name_and_scheduled_at", where: "(finished_at IS NULL)"
    t.index ["scheduled_at"], name: "index_good_jobs_on_scheduled_at", where: "(finished_at IS NULL)"
  end

  create_table "group_products", force: :cascade do |t|
    t.bigint "group_id"
    t.bigint "product_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_group_products_on_group_id"
    t.index ["product_id"], name: "index_group_products_on_product_id"
  end

  create_table "groups", force: :cascade do |t|
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "months", default: 1
  end

  create_table "items", force: :cascade do |t|
    t.string "sku"
    t.integer "unity"
    t.integer "quantity"
    t.decimal "discount"
    t.decimal "value"
    t.decimal "ipi_tax"
    t.string "description"
    t.string "long_description"
    t.bigint "product_id"
    t.integer "account_id"
    t.bigint "bling_order_item_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "resolved", default: false
    t.index ["resolved"], name: "index_items_on_resolved"
    t.index ["sku"], name: "index_items_on_sku"
  end

  create_table "localizations", force: :cascade do |t|
    t.string "name"
    t.string "address"
    t.string "number"
    t.string "complement"
    t.string "city"
    t.string "state"
    t.string "zip_code"
    t.string "neighborhood"
    t.string "country_name"
    t.integer "account_id"
    t.bigint "bling_order_item_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "operations_document_items", force: :cascade do |t|
    t.bigint "document_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", null: false
    t.bigint "unit_price_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["document_id", "product_id"], name: "index_operations_document_items_product", unique: true
    t.index ["document_id"], name: "index_operations_document_items_on_document_id"
    t.index ["product_id"], name: "index_operations_document_items_on_product_id"
    t.check_constraint "quantity > 0 AND unit_price_cents > 0", name: "operations_document_items_positive_values"
  end

  create_table "operations_documents", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "customer_id"
    t.bigint "supplier_id"
    t.bigint "created_by_id", null: false
    t.bigint "confirmed_by_id"
    t.bigint "cancelled_by_id"
    t.string "kind", null: false
    t.date "first_due_on", null: false
    t.integer "installments", default: 1, null: false
    t.datetime "confirmed_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "kind", "id"], name: "index_operations_documents_listing"
    t.index ["account_id"], name: "index_operations_documents_on_account_id"
    t.index ["cancelled_by_id"], name: "index_operations_documents_on_cancelled_by_id"
    t.index ["confirmed_by_id"], name: "index_operations_documents_on_confirmed_by_id"
    t.index ["created_by_id"], name: "index_operations_documents_on_created_by_id"
    t.index ["customer_id"], name: "index_operations_documents_on_customer_id"
    t.index ["supplier_id"], name: "index_operations_documents_on_supplier_id"
    t.check_constraint "(cancelled_at IS NULL) = (cancelled_by_id IS NULL)", name: "operations_documents_cancel_audit"
    t.check_constraint "(confirmed_at IS NULL) = (confirmed_by_id IS NULL)", name: "operations_documents_confirm_audit"
    t.check_constraint "installments >= 1 AND installments <= 24", name: "operations_documents_valid_installments"
    t.check_constraint "kind::text = 'purchase'::text AND supplier_id IS NOT NULL AND customer_id IS NULL OR kind::text = 'sale'::text AND customer_id IS NOT NULL AND supplier_id IS NULL", name: "operations_documents_valid_counterparty"
  end

  create_table "operations_stock_movements", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "product_id", null: false
    t.bigint "recorded_by_id", null: false
    t.string "source_key", null: false
    t.string "description", null: false
    t.bigint "quantity_delta", null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "product_id"], name: "index_operations_stock_movements_position"
    t.index ["account_id", "source_key"], name: "index_operations_stock_movements_source", unique: true
    t.index ["account_id"], name: "index_operations_stock_movements_on_account_id"
    t.index ["product_id"], name: "index_operations_stock_movements_on_product_id"
    t.index ["recorded_by_id"], name: "index_operations_stock_movements_on_recorded_by_id"
    t.check_constraint "quantity_delta <> 0", name: "operations_stock_movements_nonzero"
  end

  create_table "payments", force: :cascade do |t|
    t.decimal "amount"
    t.date "payment_date"
    t.bigint "production_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["production_id"], name: "index_payments_on_production_id"
  end

  create_table "post_data", force: :cascade do |t|
    t.string "client_name"
    t.string "cep"
    t.string "state"
    t.string "post_code"
    t.string "post_type"
    t.float "value"
    t.datetime "send_date", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "production_products", force: :cascade do |t|
    t.bigint "production_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "pieces_delivered"
    t.date "delivery_date"
    t.integer "dirty", default: 0
    t.integer "error", default: 0
    t.integer "discard", default: 0
    t.decimal "unit_price", precision: 10, scale: 2
    t.decimal "total_price", precision: 10, scale: 2
    t.boolean "returned", default: false
    t.integer "lost_pieces", default: 0
    t.index ["product_id"], name: "index_production_products_on_product_id"
    t.index ["production_id"], name: "index_production_products_on_production_id"
  end

  create_table "productions", force: :cascade do |t|
    t.datetime "cut_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.bigint "tailor_id"
    t.boolean "consider", default: false
    t.integer "pieces_missing"
    t.date "expected_delivery_date"
    t.boolean "confirmed"
    t.boolean "paid"
    t.text "observation"
    t.string "service_order_number"
    t.decimal "notions_cost", precision: 10, scale: 2
    t.decimal "fabric_cost", precision: 10, scale: 2
    t.date "payment_date"
    t.index ["account_id"], name: "index_productions_on_account_id"
    t.index ["confirmed"], name: "index_productions_on_confirmed"
    t.index ["cut_date"], name: "index_productions_on_cut_date"
    t.index ["expected_delivery_date"], name: "index_productions_on_expected_delivery_date"
    t.index ["tailor_id"], name: "index_productions_on_tailor_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "name"
    t.float "price"
    t.string "bar_code"
    t.boolean "highlight"
    t.bigint "category_id"
    t.boolean "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "custom_id"
    t.string "sku"
    t.string "extra_sku"
    t.integer "account_id"
    t.integer "store_id"
    t.bigint "bling_id"
    t.integer "number_of_pieces_per_fabric_roll"
    t.string "tipo_estoque"
    t.string "lancamento_estoque"
    t.jsonb "componentes"
    t.integer "min_stock"
    t.integer "reorder_quantity"
    t.index ["account_id"], name: "index_products_on_account_id"
    t.index ["category_id"], name: "index_products_on_category_id"
  end

  create_table "purchase_products", force: :cascade do |t|
    t.integer "quantity"
    t.float "value"
    t.bigint "product_id"
    t.bigint "purchase_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "store_entrance", default: 0
    t.integer "account_id"
    t.index ["account_id"], name: "index_purchase_products_on_account_id"
    t.index ["product_id"], name: "index_purchase_products_on_product_id"
    t.index ["purchase_id"], name: "index_purchase_products_on_purchase_id"
  end

  create_table "purchases", force: :cascade do |t|
    t.float "value"
    t.bigint "supplier_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id"
    t.index ["account_id"], name: "index_purchases_on_account_id"
    t.index ["supplier_id"], name: "index_purchases_on_supplier_id"
  end

  create_table "purchasing_quotation_invites", force: :cascade do |t|
    t.bigint "quotation_id", null: false
    t.bigint "supplier_id", null: false
    t.datetime "sent_at"
    t.datetime "viewed_at"
    t.datetime "responded_at"
    t.integer "delivery_days"
    t.string "payment_terms"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["quotation_id", "supplier_id"], name: "idx_purchasing_quotation_invites_supplier", unique: true
    t.index ["quotation_id"], name: "index_purchasing_quotation_invites_on_quotation_id"
    t.index ["supplier_id"], name: "index_purchasing_quotation_invites_on_supplier_id"
  end

  create_table "purchasing_quotation_items", force: :cascade do |t|
    t.bigint "quotation_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_purchasing_quotation_items_on_product_id"
    t.index ["quotation_id", "product_id"], name: "idx_purchasing_quotation_items_product", unique: true
    t.index ["quotation_id"], name: "index_purchasing_quotation_items_on_quotation_id"
    t.check_constraint "quantity > 0", name: "purchasing_quotation_items_positive"
  end

  create_table "purchasing_quotation_prices", force: :cascade do |t|
    t.bigint "invite_id", null: false
    t.bigint "item_id", null: false
    t.bigint "unit_price_cents"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invite_id", "item_id"], name: "idx_purchasing_quotation_prices_item", unique: true
    t.index ["invite_id"], name: "index_purchasing_quotation_prices_on_invite_id"
    t.index ["item_id"], name: "index_purchasing_quotation_prices_on_item_id"
    t.check_constraint "unit_price_cents IS NULL OR unit_price_cents > 0", name: "purchasing_quotation_prices_positive"
  end

  create_table "purchasing_quotations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "number", null: false
    t.string "status", default: "draft", null: false
    t.string "origin", default: "manual", null: false
    t.bigint "created_by_id"
    t.date "respond_by", null: false
    t.text "notes"
    t.datetime "sent_at"
    t.bigint "awarded_invite_id"
    t.bigint "purchase_document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "number"], name: "index_purchasing_quotations_on_account_id_and_number", unique: true
    t.index ["account_id"], name: "index_purchasing_quotations_on_account_id"
    t.index ["created_by_id"], name: "index_purchasing_quotations_on_created_by_id"
    t.index ["purchase_document_id"], name: "index_purchasing_quotations_on_purchase_document_id"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'sent'::character varying, 'closed'::character varying, 'cancelled'::character varying]::text[])", name: "purchasing_quotations_status"
  end

  create_table "revenue_estimations", force: :cascade do |t|
    t.decimal "average_ticket"
    t.integer "quantity"
    t.decimal "revenue"
    t.date "date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "sale_products", force: :cascade do |t|
    t.integer "quantity"
    t.float "value"
    t.bigint "product_id"
    t.bigint "sale_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_sale_products_on_account_id"
    t.index ["product_id"], name: "index_sale_products_on_product_id"
    t.index ["sale_id"], name: "index_sale_products_on_sale_id"
  end

  create_table "sales", force: :cascade do |t|
    t.float "value"
    t.float "discount"
    t.float "percentage"
    t.boolean "online"
    t.boolean "disclosure"
    t.bigint "customer_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "payment_type", default: 0
    t.boolean "exchange", default: false
    t.string "order_code"
    t.integer "store_sale", default: 0
    t.float "total_exchange_value"
    t.integer "account_id"
    t.index ["account_id"], name: "index_sales_on_account_id"
    t.index ["customer_id"], name: "index_sales_on_customer_id"
  end

  create_table "shein_orders", force: :cascade do |t|
    t.jsonb "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_shein_orders_on_account_id"
  end

  create_table "simplo_clients", force: :cascade do |t|
    t.string "name"
    t.integer "age"
    t.datetime "order_date", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "simplo_item_sales", force: :cascade do |t|
    t.string "produto_id"
    t.string "sku"
    t.string "nome_produto"
    t.integer "quantidade"
    t.float "valor_unitario"
    t.float "valor_total"
    t.float "peso"
    t.float "desconto"
    t.datetime "data_pedido", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "order_id"
  end

  create_table "simplo_items", force: :cascade do |t|
    t.string "sku"
    t.integer "quantity"
    t.bigint "simplo_order_id"
    t.bigint "product_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_simplo_items_on_product_id"
    t.index ["simplo_order_id"], name: "index_simplo_items_on_simplo_order_id"
  end

  create_table "simplo_order_payments", force: :cascade do |t|
    t.string "order_id"
    t.string "client_name"
    t.string "integrador"
    t.string "pagamento_forma"
    t.string "codigo_transacao"
    t.string "parcelas"
    t.string "total"
    t.string "data_pedido"
    t.string "order_status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "simplo_orders", force: :cascade do |t|
    t.string "client_name"
    t.string "order_id"
    t.string "order_status"
    t.string "order_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "simplo_products", force: :cascade do |t|
    t.string "name"
    t.string "sku"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "stocks", force: :cascade do |t|
    t.integer "product_id"
    t.bigint "bling_product_id"
    t.integer "total_balance"
    t.integer "total_virtual_balance"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "discounted_warehouse_sku_id"
    t.index ["account_id"], name: "index_stocks_on_account_id"
    t.index ["product_id"], name: "index_stocks_on_product_id"
  end

  create_table "stores", force: :cascade do |t|
    t.string "name"
    t.string "address"
    t.string "phone"
    t.string "email"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_stores_on_account_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "name"
    t.string "cnpj"
    t.string "email"
    t.string "cellphone"
    t.string "phone"
    t.string "address"
    t.string "city"
    t.string "state"
    t.string "landmark"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_suppliers_on_account_id"
  end

  create_table "tailors", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_tailors_on_account_id"
  end

  create_table "team_memberships", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "user_id", null: false
    t.bigint "created_by_id", null: false
    t.string "role", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_team_memberships_on_account_id"
    t.index ["created_by_id"], name: "index_team_memberships_on_created_by_id"
    t.index ["user_id"], name: "index_team_memberships_on_user_id", unique: true
    t.check_constraint "role::text = ANY (ARRAY['secretary'::character varying, 'reception'::character varying, 'finance'::character varying]::text[])", name: "team_memberships_valid_role"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "company_name"
    t.string "cpf_cnpj"
    t.string "phone"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "warehouses", force: :cascade do |t|
    t.string "bling_id", null: false
    t.string "description", null: false
    t.integer "status", default: 1, null: false
    t.boolean "is_default", default: false, null: false
    t.boolean "ignore_balance", default: false, null: false
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bling_id", "account_id"], name: "index_warehouses_on_bling_id_and_account_id", unique: true
    t.index ["status"], name: "index_warehouses_on_status"
  end

  add_foreign_key "accounts", "users"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "balances", "stocks"
  add_foreign_key "clinic_appointments", "accounts"
  add_foreign_key "clinic_appointments", "clinic_procedures", column: "procedure_id"
  add_foreign_key "clinic_appointments", "clinic_professionals", column: "professional_id"
  add_foreign_key "clinic_appointments", "customers"
  add_foreign_key "clinic_procedures", "accounts"
  add_foreign_key "clinic_professionals", "accounts"
  add_foreign_key "education_cohorts", "accounts"
  add_foreign_key "education_enrollments", "accounts"
  add_foreign_key "education_enrollments", "customers"
  add_foreign_key "education_enrollments", "education_cohorts", column: "cohort_id"
  add_foreign_key "finance_bank_accounts", "finance_chart_accounts", column: "chart_account_id"
  add_foreign_key "finance_bank_statements", "accounts"
  add_foreign_key "finance_bank_statements", "finance_bank_accounts", column: "bank_account_id"
  add_foreign_key "finance_bank_statements", "users", column: "imported_by_id"
  add_foreign_key "finance_cash_entries", "accounts"
  add_foreign_key "finance_cash_entries", "finance_bank_accounts", column: "bank_account_id"
  add_foreign_key "finance_cash_entries", "finance_cash_entries", column: "reverses_id"
  add_foreign_key "finance_cash_entries", "users", column: "recorded_by_id"
  add_foreign_key "finance_chart_accounts", "finance_chart_accounts", column: "parent_id"
  add_foreign_key "finance_journal_lines", "finance_chart_accounts", column: "chart_account_id"
  add_foreign_key "finance_journal_lines", "finance_cost_centers", column: "cost_center_id"
  add_foreign_key "finance_journal_lines", "finance_journal_entries", column: "journal_entry_id"
  add_foreign_key "finance_payables", "accounts"
  add_foreign_key "finance_payables", "suppliers"
  add_foreign_key "finance_payables", "users", column: "paid_by_id"
  add_foreign_key "finance_posting_rules", "accounts"
  add_foreign_key "finance_posting_rules", "finance_chart_accounts", column: "chart_account_id"
  add_foreign_key "finance_posting_rules", "finance_cost_centers", column: "cost_center_id"
  add_foreign_key "finance_receivables", "accounts"
  add_foreign_key "finance_receivables", "customers"
  add_foreign_key "finance_receivables", "users", column: "paid_by_id"
  add_foreign_key "finance_reconciliation_rules", "accounts"
  add_foreign_key "finance_reconciliation_rules", "finance_chart_accounts", column: "chart_account_id"
  add_foreign_key "finance_reconciliation_rules", "finance_cost_centers", column: "cost_center_id"
  add_foreign_key "finance_statement_lines", "accounts"
  add_foreign_key "finance_statement_lines", "finance_bank_accounts", column: "bank_account_id"
  add_foreign_key "finance_statement_lines", "finance_bank_statements", column: "bank_statement_id"
  add_foreign_key "finance_statement_lines", "finance_cash_entries", column: "cash_entry_id"
  add_foreign_key "finance_statement_lines", "finance_journal_entries", column: "journal_entry_id"
  add_foreign_key "finance_statement_lines", "finance_reconciliation_rules", column: "reconciliation_rule_id", on_delete: :nullify
  add_foreign_key "finance_statement_lines", "users", column: "reconciled_by_id"
  add_foreign_key "group_products", "groups"
  add_foreign_key "group_products", "products"
  add_foreign_key "operations_document_items", "operations_documents", column: "document_id"
  add_foreign_key "operations_document_items", "products"
  add_foreign_key "operations_documents", "accounts"
  add_foreign_key "operations_documents", "customers"
  add_foreign_key "operations_documents", "suppliers"
  add_foreign_key "operations_documents", "users", column: "cancelled_by_id"
  add_foreign_key "operations_documents", "users", column: "confirmed_by_id"
  add_foreign_key "operations_documents", "users", column: "created_by_id"
  add_foreign_key "operations_stock_movements", "accounts"
  add_foreign_key "operations_stock_movements", "products"
  add_foreign_key "operations_stock_movements", "users", column: "recorded_by_id"
  add_foreign_key "payments", "productions"
  add_foreign_key "production_products", "productions"
  add_foreign_key "production_products", "products"
  add_foreign_key "productions", "accounts"
  add_foreign_key "productions", "tailors"
  add_foreign_key "products", "categories"
  add_foreign_key "purchase_products", "products"
  add_foreign_key "purchase_products", "purchases"
  add_foreign_key "purchases", "suppliers"
  add_foreign_key "purchasing_quotation_invites", "purchasing_quotations", column: "quotation_id"
  add_foreign_key "purchasing_quotation_invites", "suppliers"
  add_foreign_key "purchasing_quotation_items", "products"
  add_foreign_key "purchasing_quotation_items", "purchasing_quotations", column: "quotation_id"
  add_foreign_key "purchasing_quotation_prices", "purchasing_quotation_invites", column: "invite_id"
  add_foreign_key "purchasing_quotation_prices", "purchasing_quotation_items", column: "item_id"
  add_foreign_key "purchasing_quotations", "accounts"
  add_foreign_key "purchasing_quotations", "operations_documents", column: "purchase_document_id"
  add_foreign_key "purchasing_quotations", "purchasing_quotation_invites", column: "awarded_invite_id"
  add_foreign_key "purchasing_quotations", "users", column: "created_by_id"
  add_foreign_key "sale_products", "products"
  add_foreign_key "sale_products", "sales"
  add_foreign_key "sales", "customers"
  add_foreign_key "simplo_items", "products"
  add_foreign_key "simplo_items", "simplo_orders"
  add_foreign_key "team_memberships", "accounts"
  add_foreign_key "team_memberships", "users"
  add_foreign_key "team_memberships", "users", column: "created_by_id"
end
