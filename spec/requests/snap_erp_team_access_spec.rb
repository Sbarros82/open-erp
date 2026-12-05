# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Acessos da equipe Snap ERP', type: :request do
  let(:owner) { create(:user) }
  let(:account) { owner.account }

  def enable(feature_key)
    feature = Feature.find_or_create_by!(feature_key: feature_key) do |record|
      record.name = feature_key
      record.is_enabled = true
    end
    account.account_features.create!(feature: feature, is_enabled: true)
  end

  def invite(role)
    collaborator = User.create!(email: "#{role}@example.test", password: 'fictitious-password', invited_team_member: true)
    account.team_memberships.create!(user: collaborator, created_by: owner, role: role)
  end

  it 'revê antes de criar, prepara a senha e não cria outra empresa' do
    enable(FeatureKey::EDUCATION)
    sign_in owner

    get new_team_membership_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Secretaria')
    expect(response.body).not_to include('value="reception"')

    details = { first_name: 'Pessoa de teste', email: 'novo@example.test', role: 'secretary' }
    expect do
      post review_team_memberships_path, params: { access: details }
    end.not_to change(TeamMembership, :count)
    expect(response).to have_http_status(:ok)
    token = Nokogiri::HTML(response.body).at_css('input[name=review_token]')['value']

    expect do
      post team_memberships_path, params: { review_token: token, access: details.merge(role: 'finance') }
    end.not_to change(Account, :count)
    expect(response).to redirect_to(team_memberships_path)
    membership = account.team_memberships.last
    expect(membership.role).to eq('secretary')
    expect(membership.user.account).to be_nil
    expect(membership.user.reset_password_sent_at).to be_present
  end

  it 'não permite criar sem revisão ou habilitar um perfil de módulo indisponível' do
    sign_in owner
    expect do
      post team_memberships_path, params: { access: { role: 'owner' } }
    end.not_to change(TeamMembership, :count)
    expect(response).to redirect_to(new_team_membership_path)

    post review_team_memberships_path, params: { access: { first_name: 'Pessoa', email: 'pessoa@example.test', role: 'reception' } }
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'limita secretaria ao módulo ativo, seus clientes e sem baixas ou gestão de acessos' do
    enable(FeatureKey::EDUCATION)
    collaborator = invite('secretary').user
    sign_in collaborator
    get root_path
    expect(response).to redirect_to(team_home_path)
    get education_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include('Contas a pagar', 'Acessos da equipe')

    post customers_path, params: { customer: { name: 'Cliente fictício', email: 'cli@example.test',
                                               phone: '82999990000', cellphone: '82999990000' } }
    expect(response).to have_http_status(:found)
    expect(Customer.find_by!(email: 'cli@example.test').account_id).to eq(account.id)

    patch pay_finance_receivable_path(1)
    expect(response).to have_http_status(:forbidden)
    get team_memberships_path
    expect(response).to have_http_status(:forbidden)
    get products_path
    expect(response).to have_http_status(:forbidden)

    account.account_features.update_all(is_enabled: false)
    get education_path
    expect(response).to have_http_status(:forbidden)
  end

  it 'limita a recepção à atividade da clínica, sem editar os cadastros administrativos' do
    enable(FeatureKey::CLINIC)
    sign_in invite('reception').user
    get clinic_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include('Cadastrar procedimento')

    post clinic_procedures_path, params: { procedure: { name: 'Fictício', duration_minutes: 30, amount: '10,00' } }
    expect(response).to have_http_status(:forbidden)
    get education_path
    expect(response).to have_http_status(:forbidden)
  end

  it 'registra baixa e estorno pelo financeiro na empresa correta, com autoria' do
    collaborator = invite('finance').user
    other = create(:user).account
    attributes = { description: 'Título fictício', source_key: 'spec:team', amount_cents: 100,
                   due_on: Date.current, installment_number: 1 }
    customer_fields = { name: 'Cliente fictício', phone: '82999990000', cellphone: '82999990000' }
    customer = Customer.create!(customer_fields.merge(account: account, email: 'primeiro@example.test'))
    other_customer = Customer.create!(customer_fields.merge(account: other, email: 'outro@example.test'))
    receivable = Finance::Receivable.create!(attributes.merge(account: account, customer: customer))
    other_receivable = Finance::Receivable.create!(attributes.merge(account: other, customer: other_customer))
    sign_in collaborator

    get finance_receivables_path
    expect(response).to have_http_status(:ok)
    expect(response.body.scan('Título fictício').size).to eq(1)
    patch pay_finance_receivable_path(receivable)
    expect(response).to have_http_status(:see_other)
    expect(receivable.reload.paid_by_id).to eq(collaborator.id)
    patch reverse_finance_receivable_path(receivable)
    expect(response).to have_http_status(:see_other)
    expect(receivable.reload.paid_at).to be_nil
    expect(Finance::CashEntry.where(account: account, recorded_by: collaborator).count).to eq(2)
    patch pay_finance_receivable_path(other_receivable)
    expect(response).to have_http_status(:not_found)
    expect(other_receivable.reload.paid_at).to be_nil
  end

  it 'não administra vínculos de outra empresa e revoga sessões existentes sem apagar usuários' do
    membership = invite('finance')
    outsider = create(:user)
    sign_in outsider
    patch revoke_team_membership_path(membership)
    expect(response).to have_http_status(:not_found)

    staff_session = open_session
    staff_session.post user_session_path, params: { user: { email: membership.user.email, password: 'fictitious-password' } }
    staff_session.get finance_cash_entries_path
    expect(staff_session.response).to have_http_status(:ok)

    sign_in owner
    patch revoke_team_membership_path(membership)
    expect(response).to redirect_to(team_memberships_path)
    expect(membership.reload.revoked_at).to be_present
    expect(membership.user).not_to be_active_for_authentication
    staff_session.get finance_cash_entries_path
    expect(staff_session.response).not_to have_http_status(:ok)
  end
end
