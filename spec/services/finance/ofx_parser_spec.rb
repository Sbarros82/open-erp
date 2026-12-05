# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Finance::OfxParser do
  let(:raw) { file_fixture('extrato_exemplo.ofx').binread }

  it 'lê transações, período e saldo de um OFX 1.x (SGML, Windows-1252)' do
    result = described_class.parse(raw)
    expect(result.transactions.map(&:fitid)).to eq(%w[A001 A002 A003 A004])
    expect(result.transactions.map(&:amount_cents)).to eq([25_000, -1_290, -175_000, 9_999])
    expect(result.transactions.first.posted_on).to eq(Date.new(2026, 12, 5))
    expect(result.transactions[1].memo).to eq('Tarifa manutenção conta')
    expect([result.starts_on, result.ends_on]).to eq([Date.new(2026, 12, 1), Date.new(2026, 12, 10)])
    expect(result.ledger_balance_cents).to eq(1_558_609)
  end

  it 'lê OFX 2.x em XML' do
    xml = <<~OFX
      <?xml version="1.0" encoding="UTF-8"?><?OFX OFXHEADER="200" VERSION="211"?>
      <OFX><BANKMSGSRSV1><STMTTRNRS><STMTRS><BANKTRANLIST>
      <STMTTRN><TRNTYPE>DEBIT</TRNTYPE><DTPOSTED>20261203</DTPOSTED><TRNAMT>-5.00</TRNAMT><FITID>X1</FITID><MEMO>IOF</MEMO></STMTTRN>
      </BANKTRANLIST></STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>
    OFX
    trx = described_class.parse(xml).transactions.sole
    expect([trx.fitid, trx.amount_cents, trx.memo]).to eq(['X1', -500, 'IOF'])
  end

  it 'recusa arquivo que não é OFX' do
    expect { described_class.parse('data;valor') }.to raise_error(Finance::OfxParser::ParseError)
  end
end
