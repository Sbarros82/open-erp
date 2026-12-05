# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Finance::AutoPosting do
  let(:user) { create(:user) }
  let(:account) { user.account }
  let(:customer) do
    Customer.create!(account: account, name: 'Paciente', email: 'auto@example.test', phone: '82900000000', cellphone: '82900000000')
  end
  let(:supplier) { Supplier.create!(account_id: account.id, name: 'Fornecedor') }

  def install_chart
    ActsAsTenant.with_tenant(account) { Finance::ChartTemplate.install! }
  end

  def in_tenant(&block)
    ActsAsTenant.with_tenant(account, &block)
  end

  def receivable(source_key: 'clinic/appointment/1', cents: 25_000)
    Finance::Receivable.create!(account: account, customer: customer, source_key: source_key, description: 'Consulta',
                                installment_number: 1, amount_cents: cents, due_on: Date.current)
  end

  def lines_of(entry)
    entry.lines.map { |l| [l.chart_account.code, l.debit.to_d, l.credit.to_d, l.cost_center&.code] }
  end

  it 'lança o recebimento da clínica: D caixa, C receita de procedimentos no centro de custo Procedimentos' do
    install_chart
    receivable.record_payment!(user: user)
    entry = in_tenant { Finance::JournalEntry.find_by!(lot: '008850') }
    in_tenant do
      expect(lines_of(entry)).to contain_exactly(['1.1.01', 250, 0, nil], ['4.1.01', 0, 250, '02'])
      expect(entry.source).to be_a(Finance::CashEntry)
      expect(entry.lines.find { |l| l.chart_account.code == '4.1.01' }.memo).to eq('Paciente')
    end
  end

  it 'usa o banco padrão para baixas e a regra salva pela empresa' do
    install_chart
    in_tenant do
      bank = Finance::BankAccount.create!(name: 'Cora', settlement_default: true)
      Finance::PostingRule.create!(event: 'receipt', origin: 'education', chart_account: chart('4.1.05'))
      receivable(source_key: 'education/enrollment/9', cents: 60_000).record_payment!(user: user)
      entry = Finance::JournalEntry.find_by!(lot: '008850')
      expect(lines_of(entry)).to contain_exactly([bank.chart_account.code, 600, 0, nil], ['4.1.05', 0, 600, nil])
    end
  end

  it 'estorna o lançamento quando a baixa é estornada' do
    install_chart
    title = receivable
    title.record_payment!(user: user)
    title.reverse_payment!(user: user)
    in_tenant do
      original = Finance::JournalEntry.find_by!(lot: '008850', reversal_of_id: nil)
      expect(original.status).to eq('reversed')
      expect(original.reversal).to be_present
      expect(Finance::Ledger.new(chart('1.1.01'), from: Date.current, to: Date.current).closing_balance).to eq(0)
    end
  end

  it 'lança o pagamento de uma compra no estoque: D 1.1.08, C banco' do
    install_chart
    doc = Operations::Document.new(account: account, kind: 'purchase', supplier: supplier, created_by: user,
                                   first_due_on: Date.current, installments: 1)
    product = in_tenant { Product.create!(name: 'Luva', price: 10) }
    doc.items.build(product: product, quantity: 2, unit_price_cents: 1_000)
    doc.save!
    doc.confirm!(user: user)
    Finance::Payable.find_by!(account_id: account.id).record_payment!(user: user)
    in_tenant do
      expect(lines_of(Finance::JournalEntry.find_by!(lot: '008850'))).to contain_exactly(['1.1.08', 20, 0, nil], ['1.1.01', 0, 20, nil])
    end
  end

  it 'não lança nada quando a empresa não usa a contabilidade' do
    receivable.record_payment!(user: user)
    expect(Finance::CashEntry.where(account: account).count).to eq(1)
    expect(in_tenant { Finance::JournalEntry.count }).to eq(0)
  end

  it 'desfaz a baixa se o período contábil estiver fechado' do
    install_chart
    in_tenant { Finance::AccountingPeriod.for_date(Date.current).close!(user) }
    title = receivable
    expect { title.record_payment!(user: user) }.to raise_error(ActiveRecord::RecordInvalid, /fechado/)
    expect(title.reload.paid_at).to be_nil
    expect(Finance::CashEntry.where(account: account).count).to eq(0)
  end
end
