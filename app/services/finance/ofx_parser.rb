# frozen_string_literal: true

module Finance
  # Lê extratos OFX (versão 1.x em SGML ou 2.x em XML), como os que os bancos brasileiros exportam.
  # Só extrai o que a conciliação usa: transações, período e saldo.
  class OfxParser
    class ParseError < StandardError; end

    Transaction = Struct.new(:fitid, :posted_on, :amount_cents, :name, :memo, keyword_init: true)
    Result = Struct.new(:transactions, :starts_on, :ends_on, :ledger_balance_cents, keyword_init: true)

    def self.parse(raw)
      new(raw).parse
    end

    def initialize(raw)
      @text = normalize(raw.to_s)
    end

    def parse
      raise ParseError, 'O arquivo não parece um extrato OFX.' unless @text.match?(/<OFX>/i)

      blocks = @text.scan(%r{<STMTTRN>(.*?)</STMTTRN>}mi).flatten
      raise ParseError, 'O extrato não tem lançamentos.' if blocks.empty?

      transactions = blocks.each_with_index.filter_map { |block, i| transaction(block, i) }
      Result.new(transactions: transactions,
                 starts_on: date(tag(@text, 'DTSTART')) || transactions.map(&:posted_on).min,
                 ends_on: date(tag(@text, 'DTEND')) || transactions.map(&:posted_on).max,
                 ledger_balance_cents: cents(tag(@text[%r{<LEDGERBAL>.*?(</LEDGERBAL>|<AVAILBAL>|\z)}mi].to_s, 'BALAMT')))
    end

    private

    def normalize(raw)
      bytes = raw.dup.force_encoding('BINARY')
      encoding = bytes.match?(/CHARSET:\s*1252|encoding="?(windows-1252|iso-8859-1)/i) ? 'Windows-1252' : 'UTF-8'
      text = bytes.force_encoding(encoding)
      text = text.encode('UTF-8', invalid: :replace, undef: :replace, replace: '') unless encoding == 'UTF-8' && text.valid_encoding?
      text.scrub('')
    end

    def transaction(block, index)
      posted_on = date(tag(block, 'DTPOSTED'))
      amount = cents(tag(block, 'TRNAMT'))
      return if posted_on.nil? || amount.nil? || amount.zero?

      name = clean(tag(block, 'NAME'))
      memo = clean(tag(block, 'MEMO'))
      fitid = clean(tag(block, 'FITID')).presence ||
              Digest::SHA256.hexdigest([posted_on, amount, name, memo, index].join('|'))[0, 32]
      Transaction.new(fitid: fitid, posted_on: posted_on, amount_cents: amount, name: name, memo: memo)
    end

    def tag(text, name)
      text[/<#{name}>\s*([^<\r\n]*)/i, 1]&.strip
    end

    def date(value)
      return unless value.to_s.match?(/\A\d{8}/)

      Date.strptime(value[0, 8], '%Y%m%d')
    rescue ArgumentError
      nil
    end

    def cents(value)
      return if value.blank?

      text = value.strip
      text = text.delete('.').tr(',', '.') if text.include?(',')
      (BigDecimal(text) * 100).round.to_i
    rescue ArgumentError
      nil
    end

    def clean(value)
      value.to_s.gsub(/&amp;/i, '&').squish.first(255)
    end
  end
end
