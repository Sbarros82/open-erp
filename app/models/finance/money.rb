# frozen_string_literal: true

module Finance
  module Money
    module_function

    def parse_cents(raw)
      text = raw.to_s.strip
      return unless text.match?(/\A[0-9]{1,8}(?:[.,][0-9]{1,2})?\z/)

      (BigDecimal(text.tr(',', '.')) * 100).to_i
    end
  end
end
