# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Education::Enrollment do
  it 'não confirma além da capacidade nem lança parcelas do rascunho sem vaga' do
    account = create(:user).account
    cohort = Education::Cohort.create!(account: account, course_name: 'Estética', name: 'Turma A', capacity: 1)
    drafts = %w[ana bia].map do |name|
      customer = Customer.create!(account: account, name: name.capitalize, email: "#{name}@example.test",
                                  phone: '82911110000', cellphone: '82911110000')
      described_class.create!(account: account, cohort: cohort, customer: customer,
                              total_cents: 10_000, installments: 1, first_due_on: Date.current)
    end

    drafts.first.confirm!
    expect { drafts.last.confirm! }.to raise_error(described_class::CapacityReached)
    expect(drafts.last.reload.confirmed_at).to be_nil
    expect(Finance::Receivable.where(account_id: account.id, source_key: drafts.last.source_key)).to be_empty
  end
end
