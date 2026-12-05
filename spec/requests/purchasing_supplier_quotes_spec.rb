# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Resposta de cotação pelo fornecedor', type: :request do
  let(:user) { create(:user) }
  let(:account) { user.account }
  let(:supplier) { Supplier.create!(account_id: account.id, name: 'Fornecedor A') }
  let(:product) { Product.create!(account: account, name: 'Luva', price: 30) }
  let(:quotation) do
    ActsAsTenant.with_tenant(account) do
      q = Purchasing::Quotation.new(respond_by: Date.current + 2, created_by: user)
      q.items.build(product: product, quantity: 10)
      q.save!
      q.invites.create!(supplier: supplier, sent_at: Time.current)
      q.update!(status: 'sent')
      q
    end
  end
  let(:invite) { quotation.invites.first }
  let(:item) { quotation.items.first }

  it 'abre sem login e grava a resposta' do
    get supplier_quote_path(token: invite.token)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Luva')

    patch supplier_quote_path(token: invite.token), params: { answer: { prices: { item.id.to_s => '1,25' }, delivery_days: '5' } }
    expect(response).to have_http_status(:found)
    expect(response.location).to include('/cotacao/')
    expect(invite.reload.price_for(item).unit_price_cents).to eq(125)
    expect(invite.delivery_days).to eq(5)
  end

  it 'recusa link inválido e cotação encerrada' do
    get supplier_quote_path(token: 'invalido')
    expect(response).to have_http_status(:not_found)
    token = invite.token
    quotation.update!(status: 'cancelled')
    get supplier_quote_path(token: token)
    expect(response).to have_http_status(:gone)
  end

  it 'o administrador cria, envia e aprova pelo sistema' do
    sign_in user
    other = Supplier.create!(account_id: account.id, name: 'Fornecedor B')
    post purchasing_quotations_path, params: { quotation: { respond_by: (Date.current + 3).to_s, rows: [{ product_id: product.id, quantity: 5 }] } }
    q = ActsAsTenant.with_tenant(account) { Purchasing::Quotation.order(:id).last }
    expect(response).to redirect_to(purchasing_quotation_path(q))
    post add_suppliers_purchasing_quotation_path(q), params: { supplier_ids: [supplier.id, other.id] }
    post send_invites_purchasing_quotation_path(q)
    expect(q.reload.status).to eq('sent')
    inv = q.invites.find_by!(supplier: supplier)
    inv.answer!(price_params: { q.items.first.id.to_s => '2,00' }, delivery_days: nil, payment_terms: nil, notes: nil)
    get purchasing_quotation_path(q)
    expect(response).to have_http_status(:ok)
    post award_purchasing_quotation_path(q, invite_id: inv.id)
    doc = Operations::Document.where(account_id: account.id, kind: 'purchase').last
    expect(response).to redirect_to(operations_document_path(kind: 'purchase', id: doc))
    get purchasing_reorder_points_path
    expect(response).to have_http_status(:ok)
  end
end
