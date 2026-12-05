# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Piloto de Clínica do Snap ERP', type: :request do
  let(:operator) { create(:user) }
  let(:account) { operator.account }
  let(:customer) do
    Customer.create!(account_id: account.id, name: 'Cliente de demonstração', email: 'clinica@example.test',
                     phone: '82911110000', cellphone: '82911110000')
  end

  before { sign_in operator }

  def enable_clinic
    feature = Feature.create!(name: 'Clínica', feature_key: FeatureKey::CLINIC, is_enabled: true)
    account.account_features.create!(feature: feature, is_enabled: true)
  end

  it 'ativa Clínica por empresa sem ativar Educação ou alterar outras empresas' do
    expect(account.clinic_enabled?).to be(false)
    enable_clinic
    expect(account.clinic_enabled?).to be(true)
    expect(account.education_enabled?).to be(false)
    expect(create(:user).account.clinic_enabled?).to be(false)
  end

  it 'cadastra, agenda, conclui uma vez e permite baixar a cobrança gerada' do
    enable_clinic
    post clinic_professionals_path, params: { professional: { name: 'Profissional fictício' } }
    expect(response).to have_http_status(:see_other)
    post clinic_procedures_path, params: { procedure: { name: 'Procedimento de demonstração', duration_minutes: 40,
                                                       amount: '150,50' } }
    expect(response).to have_http_status(:see_other)
    professional = Clinic::Professional.find_by!(account: account)
    procedure = Clinic::Procedure.find_by!(account: account)

    start = 1.day.ago.change(hour: 10, min: 0)
    post clinic_appointments_path, params: { appointment: {
      professional_id: professional.id, procedure_id: procedure.id, customer_id: customer.id,
      starts_at: start.strftime('%Y-%m-%dT%H:%M')
    } }
    expect(response).to have_http_status(:see_other)
    appointment = Clinic::Appointment.find_by!(account: account)
    expect(appointment.ends_at).to eq(start + 40.minutes)
    receivables = Finance::Receivable.where(account: account, source_key: appointment.source_key)
    expect(receivables).to be_empty

    procedure.update!(price_cents: 18_000)
    2.times do
      patch complete_clinic_appointment_path(appointment)
      expect(response).to have_http_status(:see_other)
    end
    expect(appointment.reload.completed_at).to be_present
    expect(receivables.pluck(:amount_cents, :due_on)).to eq([[15_050, Date.current]])
    item = receivables.first
    patch pay_finance_receivable_path(item, source: appointment.source_key)
    expect(response).to have_http_status(:see_other)
    expect(response).to redirect_to(finance_receivables_path(source: appointment.source_key))
    expect(item.reload.paid_by_id).to eq(operator.id)
  end
end
