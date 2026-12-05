# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Telas de conciliação e lançamento padrão', type: :request do
  let(:user) { create(:user) }
  let(:account) { user.account }

  before do
    ActsAsTenant.with_tenant(account) do
      Finance::ChartTemplate.install!
      Finance::BankAccount.create!(name: 'Cora')
    end
    sign_in user
  end

  it 'importa o OFX pela tela e mostra a fila' do
    bank = ActsAsTenant.with_tenant(account) { Finance::BankAccount.first }
    post import_finance_reconciliations_path, params: { bank_account_id: bank.id,
                                                        file: fixture_file_upload('extrato_exemplo.ofx', 'application/x-ofx') }
    expect(flash[:notice]).to include('4 linhas novas')
    get finance_reconciliations_path(bank_account_id: bank.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('MEDSUL DISTRIBUIDORA')
    get finance_reconciliations_path(bank_account_id: bank.id, status: 'posted')
    expect(response.body).to include('TARIFA')
  end

  it 'mostra e salva o lançamento padrão' do
    get finance_posting_rules_path
    expect(response).to have_http_status(:ok)
    chart = ActsAsTenant.with_tenant(account) { Finance::ChartAccount.find_by!(code: '4.1.04') }
    patch update_all_finance_posting_rules_path, params: { rules: { '0' => { event: 'receipt', origin: 'clinic', chart_account_id: chart.id } } }
    expect(ActsAsTenant.with_tenant(account) { Finance::PostingRule.for('receipt', 'clinic').chart_account }).to eq(chart)
  end
end
