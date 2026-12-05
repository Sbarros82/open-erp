# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Piloto Snap ERP', type: :request do
  let(:operator) { create(:user) }
  let(:account) { operator.account }
  let(:customer) do
    Customer.create!(account_id: account.id, name: 'Aluna fictícia', email: 'aluna@example.test',
                     phone: '82911110000', cellphone: '82911110000')
  end

  before { sign_in operator }

  def enable_education
    feature = Feature.create!(name: 'Educação', feature_key: FeatureKey::EDUCATION, is_enabled: true)
    account.account_features.create!(feature: feature, is_enabled: true)
  end

  it 'mantém Educação opcional por empresa' do
    expect(account.education_enabled?).to be(false)
    enable_education
    expect(account.education_enabled?).to be(true)
    expect(create(:user).account.education_enabled?).to be(false)
  end

  it 'confirma matrícula, parcela o total sem duplicação e registra a baixa' do
    enable_education
    post education_cohorts_path, params: { cohort: { course_name: 'Estética', name: 'Turma A', capacity: 4 } }
    expect(response).to have_http_status(:see_other)
    cohort = Education::Cohort.find_by!(account_id: account.id, name: 'Turma A')

    post education_enrollments_path, params: { enrollment: {
      cohort_id: cohort.id, customer_id: customer.id, amount: '900,01', installments: 3,
      first_due_on: '2027-01-31'
    } }
    expect(response).to have_http_status(:see_other)
    enrollment = Education::Enrollment.find_by!(account_id: account.id, cohort_id: cohort.id)
    receivables = Finance::Receivable.where(account_id: account.id, source_key: enrollment.source_key)
    expect(receivables).to be_empty

    2.times do
      patch confirm_education_enrollment_path(enrollment)
      expect(response).to have_http_status(:see_other)
    end
    expect(enrollment.reload.confirmed_at).to be_present
    expect(receivables.order(:installment_number).pluck(:amount_cents, :due_on)).to eq(
      [[30_001, Date.new(2027, 1, 31)], [30_000, Date.new(2027, 2, 28)], [30_000, Date.new(2027, 3, 31)]]
    )

    first = receivables.find_by!(installment_number: 1)
    patch pay_finance_receivable_path(first)
    expect(response).to have_http_status(:see_other)
    expect(first.reload.paid_by_id).to eq(operator.id)
    paid_at = first.paid_at
    expect(paid_at).to be_present
    patch pay_finance_receivable_path(first)
    expect(first.reload.paid_at).to eq(paid_at)
    expect(receivables.where(paid_at: nil).sum(:amount_cents)).to eq(60_000)
  end

  it 'salva a compra para a empresa do usuário autenticado' do
    supplier = Supplier.create!(name: 'Fornecedor fictício', account_id: account.id)
    expect do
      post purchases_path, params: { purchase: { value: '149.90', supplier_id: supplier.id } }
    end.to change { Purchase.where(account_id: account.id).count }.by(1)
    expect(response).to redirect_to(purchase_path(Purchase.where(account_id: account.id).last))
  end
end
