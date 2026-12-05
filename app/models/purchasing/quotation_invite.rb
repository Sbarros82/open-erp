# frozen_string_literal: true

module Purchasing
  # Convite de um fornecedor para cotar. O link enviado usa um id assinado (não dá para adivinhar
  # nem trocar pelo de outro fornecedor) e só aceita respostas enquanto a cotação está aberta.
  class QuotationInvite < ApplicationRecord
    LINK_PURPOSE = :supplier_quotation

    belongs_to :quotation, class_name: 'Purchasing::Quotation', inverse_of: :invites
    belongs_to :supplier
    has_many :prices, class_name: 'Purchasing::QuotationPrice', foreign_key: :invite_id, inverse_of: :invite, dependent: :destroy

    validates :supplier_id, uniqueness: { scope: :quotation_id }
    validates :delivery_days, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 365 }, allow_nil: true
    validates :payment_terms, length: { maximum: 120 }
    validates :notes, length: { maximum: 1000 }
    validate :supplier_belongs_to_account

    def token
      signed_id(purpose: LINK_PURPOSE, expires_in: [(quotation.respond_by - Date.current).to_i + 15, 15].max.days)
    end

    def self.find_by_token(token)
      find_signed(token.to_s, purpose: LINK_PURPOSE)
    end

    def responded?
      responded_at.present?
    end

    def price_for(item)
      (@prices_by_item ||= prices.index_by(&:item_id))[item.id]
    end

    def total_cents
      quotation.items.sum { |item| (price_for(item)&.unit_price_cents || 0) * item.quantity }
    end

    def quoted_items_count
      prices.to_a.count { |p| p.unit_price_cents.present? }
    end

    # Grava a resposta do fornecedor. Itens sem preço ficam como "não fornece".
    def answer!(price_params:, delivery_days:, payment_terms:, notes:)
      raise Quotation::InvalidTransition, 'Esta cotação não aceita mais respostas.' unless quotation.accepting_answers?

      transaction do
        quotation.items.each do |item|
          price = prices.find_or_initialize_by(item: item)
          price.unit_price_cents = Finance::Money.parse_cents(price_params[item.id.to_s])
          if price_params[item.id.to_s].present? && price.unit_price_cents.nil?
            errors.add(:base, "Preço inválido para #{item.product.name}. Use o formato 123,45.")
            raise ActiveRecord::RecordInvalid, self
          end
          price.save!
        end
        update!(delivery_days: delivery_days.presence, payment_terms: payment_terms.to_s.strip.presence,
                notes: notes.to_s.strip.presence, responded_at: Time.current)
      end
    end

    private

    def supplier_belongs_to_account
      errors.add(:supplier, 'não pertence a esta empresa') if supplier && quotation && supplier.account_id != quotation.account_id
    end
  end
end
