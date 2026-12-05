# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Conciliação bancária' do
  let(:user) { create(:user) }
  let(:account) { user.account }
  let(:ana) { Customer.create!(account: account, name: 'Ana Souza', email: 'ana@example.test', phone: '82900000001', cellphone: '82900000001') }
  let(:medsul) { Supplier.create!(account_id: account.id, name: 'MedSul Distribuidora') }

  around { |ex| ActsAsTenant.with_tenant(account) { ex.run } }

  before { Finance::ChartTemplate.install! }

  let!(:bank) { Finance::BankAccount.create!(name: 'Cora', opening_balance: 1000, opening_date: Date.new(2026, 11, 30)) }

  def import!
    Finance::Reconciliation::Importer.call(bank_account: bank, io: StringIO.new(file_fixture('extrato_exemplo.ofx').binread),
                                           file_name: 'extrato.ofx', user: user)
  end

  def line(fitid)
    Finance::StatementLine.find_by!(fitid: fitid)
  end

  def receivable(cents, due_on, key: 'clinic/appointment/1')
    Finance::Receivable.create!(account: account, customer: ana, source_key: key, description: 'Consulta',
                                installment_number: 1, amount_cents: cents, due_on: due_on)
  end

  it 'importa sem duplicar e lança a tarifa pela regra automática' do
    first = import!
    expect([first.imported, first.skipped, first.auto_posted]).to eq([4, 0, 1])
    again = import!
    expect([again.imported, again.skipped]).to eq([0, 4])
    expect(Finance::StatementLine.count).to eq(4)

    tarifa = line('A002')
    expect(tarifa.status).to eq('posted')
    codes = tarifa.journal_entry.lines.map { |l| [l.chart_account.code, l.debit.to_d, l.credit.to_d] }
    expect(codes).to contain_exactly(['5.5.01', 12.9, 0], [bank.chart_account.code, 0, 12.9])
    expect(tarifa.journal_entry.lot).to eq('008860')
  end

  it 'sugere o título em aberto pelo valor e nome e baixa na data e no banco do extrato' do
    title = receivable(25_000, Date.new(2026, 12, 5))
    outra = Customer.create!(account: account, name: 'Outra Pessoa', email: 'outra@example.test', phone: '82900000002', cellphone: '82900000002')
    Finance::Receivable.create!(account: account, customer: outra, source_key: 'clinic/appointment/2', description: 'Consulta',
                                installment_number: 1, amount_cents: 25_000, due_on: Date.new(2026, 12, 6))
    import!
    matcher = Finance::Reconciliation::Matcher.new(line('A001'))
    expect(matcher.strong.record).to eq(title)

    Finance::Reconciliation::Reconciler.new(line('A001'), user: user).match!('receivable', title.id)
    title.reload
    expect(title.paid_at.to_date).to eq(Date.new(2026, 12, 5))
    cash = line('A001').cash_entry
    expect(cash.bank_account).to eq(bank)
    entry = Finance::JournalEntry.find_by!(source: cash)
    expect(entry.lines.map { |l| l.chart_account.code }).to contain_exactly(bank.chart_account.code, '4.1.01')
  end

  it 'casa com baixa já feita pelo botão e transfere do caixa para o banco do extrato' do
    title = receivable(25_000, Date.new(2026, 12, 5))
    travel_to(Time.zone.local(2026, 12, 5, 9)) { title.record_payment!(user: user) }
    import!
    candidate = Finance::Reconciliation::Matcher.new(line('A001')).strong
    expect(candidate.kind).to eq('cash_entry')

    Finance::Reconciliation::Reconciler.new(line('A001'), user: user).match!('cash_entry', candidate.record.id)
    expect(candidate.record.reload.bank_account).to eq(bank)
    caixa = Finance::Ledger.new(chart('1.1.01'), from: Date.new(2026, 12, 1), to: Date.new(2026, 12, 31))
    expect(caixa.closing_balance).to eq(0)
    expect(bank.balance(Date.new(2026, 12, 31))).to eq(1000 + 250 - 12.9)
  end

  it 'não concilia a mesma linha duas vezes e desfaz lançamento direto com estorno' do
    import!
    deposit = line('A004')
    reconciler = Finance::Reconciliation::Reconciler.new(deposit, user: user)
    reconciler.post_to_account!(chart('4.2.02'))
    expect { Finance::Reconciliation::Reconciler.new(deposit.reload, user: user).ignore! }
      .to raise_error(Finance::Reconciliation::Reconciler::Error)

    Finance::Reconciliation::Reconciler.new(deposit.reload, user: user).undo!
    expect(deposit.reload.status).to eq('pending')
    expect(Finance::JournalEntry.where(lot: '008860', status: 'reversed').count).to eq(1)
  end

  it 'regra casa palavra inteira do histórico' do
    rule = Finance::ReconciliationRule.new(pattern: 'TAR', direction: 'debit', chart_account: chart('5.5.01'))
    line = ->(text) { Finance::StatementLine.new(amount_cents: -100, name: text) }
    expect(rule.matches?(line.call('TAR PACOTE SERVICOS'))).to be(true)
    expect(rule.matches?(line.call('PIX PARA ESTAR SAUDE'))).to be(false)
    expect(rule.matches?(Finance::StatementLine.new(amount_cents: 100, name: 'TAR ESTORNO'))).to be(false)
  end

  it 'casa pagamento de fornecedor com a conta a pagar' do
    payable = Finance::Payable.create!(account: account, supplier: medsul, source_key: 'manual/1', description: 'Compra',
                                       amount_cents: 175_000, due_on: Date.new(2026, 12, 7))
    import!
    candidate = Finance::Reconciliation::Matcher.new(line('A003')).strong
    expect(candidate.record).to eq(payable)
    Finance::Reconciliation::Reconciler.new(line('A003'), user: user).match!(candidate.kind, payable.id)
    expect(payable.reload.paid_at).to be_present
  end
end
