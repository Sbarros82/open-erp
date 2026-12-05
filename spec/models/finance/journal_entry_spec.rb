# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Finance::JournalEntry do
  around { |example| with_finance_tenant { example.run } }

  it 'registra lançamento com débitos iguais aos créditos e numera em sequência' do
    first = post_entry(date: Date.new(2026, 12, 1), debit: '5.4.01', credit: '1.1.01', amount: 3500)
    second = post_entry(date: Date.new(2026, 12, 2), debit: '5.4.02', credit: '1.1.01', amount: 420.5)

    expect(first.number).to eq(1)
    expect(second.number).to eq(2)
    expect(first.total_debit).to eq(3500)
  end

  it 'aceita campos em branco como zero, como vêm do formulário' do
    entry = described_class.create!(date: Date.current, description: 'Formulário', lines_attributes: [
                                      { chart_account_id: chart('5.4.01').id, debit: '3500', credit: '' },
                                      { chart_account_id: chart('1.1.01').id, debit: '', credit: '3500' }
                                    ])
    expect(entry.total_debit).to eq(3500)
  end

  it 'recusa lançamento desbalanceado' do
    entry = described_class.new(date: Date.current, description: 'Errado', lines_attributes: [
                                  { chart_account: chart('5.4.01'), debit: 100 },
                                  { chart_account: chart('1.1.01'), credit: 90 }
                                ])
    expect(entry).not_to be_valid
    expect(entry.errors[:base].join).to include('não batem')
  end

  it 'recusa conta sintética' do
    entry = described_class.new(date: Date.current, description: 'Sintética', lines_attributes: [
                                  { chart_account: chart('5.4'), debit: 100 },
                                  { chart_account: chart('1.1.01'), credit: 100 }
                                ])
    expect(entry).not_to be_valid
  end

  it 'recusa linha com débito e crédito ao mesmo tempo' do
    entry = described_class.new(date: Date.current, description: 'Dupla', lines_attributes: [
                                  { chart_account: chart('5.4.01'), debit: 100, credit: 100 },
                                  { chart_account: chart('1.1.01'), credit: 100 }
                                ])
    expect(entry).not_to be_valid
  end

  it 'estorna gerando lançamento inverso e marcando o original' do
    entry = post_entry(date: Date.new(2026, 12, 1), debit: '5.4.01', credit: '1.1.01', amount: 1000)
    reversal = entry.reverse!(date: Date.new(2026, 12, 3))

    expect(entry.reload.status).to eq('reversed')
    expect(reversal.lines.find_by(chart_account: chart('1.1.01')).debit).to eq(1000)
    expect { entry.reverse! }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it 'bloqueia lançamento em período fechado' do
    Finance::AccountingPeriod.for_date(Date.new(2026, 11, 1)).close!(nil)
    expect do
      post_entry(date: Date.new(2026, 11, 15), debit: '5.4.01', credit: '1.1.01', amount: 10)
    end.to raise_error(ActiveRecord::RecordInvalid, /período contábil fechado/)
  end
end
