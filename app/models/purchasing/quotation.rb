# frozen_string_literal: true

module Purchasing
  # Pedido de cotação: itens e quantidades enviados a vários fornecedores, que respondem
  # pelo link. A melhor resposta aprovada vira uma compra (rascunho) no ERP.
  class Quotation < ApplicationRecord
    acts_as_tenant :account

    MAX_ITEMS = 10 # o mesmo limite da compra do ERP
    STATUSES = { 'draft' => 'Rascunho', 'sent' => 'Aguardando respostas', 'closed' => 'Concluída', 'cancelled' => 'Cancelada' }.freeze

    class InvalidTransition < StandardError; end

    belongs_to :created_by, class_name: 'User', optional: true
    belongs_to :awarded_invite, class_name: 'Purchasing::QuotationInvite', optional: true
    belongs_to :purchase_document, class_name: 'Operations::Document', optional: true
    has_many :items, -> { order(:id) }, class_name: 'Purchasing::QuotationItem', inverse_of: :quotation, dependent: :destroy
    has_many :invites, -> { order(:id) }, class_name: 'Purchasing::QuotationInvite', inverse_of: :quotation, dependent: :destroy

    validates :respond_by, presence: true
    validates :status, inclusion: { in: STATUSES.keys }
    validate :items_limit

    before_create :assign_number

    scope :open, -> { where(status: %w[draft sent]) }
    scope :ordered, -> { order(id: :desc) }

    def label
      "Cotação nº #{number}"
    end

    def status_label
      STATUSES[status]
    end

    def open?
      %w[draft sent].include?(status)
    end

    def accepting_answers?
      status == 'sent' && respond_by >= Date.current
    end

    def responded_invites
      invites.select(&:responded?)
    end

    # Menor preço de cada item entre as respostas recebidas.
    def best_prices
      @best_prices ||= items.to_h do |item|
        prices = responded_invites.filter_map { |inv| inv.price_for(item)&.unit_price_cents }
        [item.id, prices.min]
      end
    end

    def send_invites!(url_for:)
      raise InvalidTransition, 'A cotação não está aberta.' unless open?
      raise InvalidTransition, 'Inclua ao menos um item.' if items.empty?
      raise InvalidTransition, 'Inclua ao menos um fornecedor.' if invites.empty?

      transaction do
        update!(status: 'sent', sent_at: Time.current)
        invites.includes(:supplier).reject(&:sent_at?).each do |invite|
          invite.update!(sent_at: Time.current)
          QuotationMailer.invite(invite, url_for.call(invite)).deliver_later if invite.supplier.email.present?
        end
      end
    end

    # Aprova a resposta de um fornecedor e cria a compra em rascunho com os preços dele.
    def award!(invite, user:)
      with_lock do
        raise InvalidTransition, 'A cotação não está aberta.' unless open?
        raise InvalidTransition, 'Este fornecedor ainda não respondeu.' unless invite.responded? && invite.quotation_id == id

        priced = items.includes(:product).filter_map { |item| [item, invite.price_for(item)&.unit_price_cents] if invite.price_for(item)&.unit_price_cents }
        raise InvalidTransition, 'A resposta não tem preço para nenhum item.' if priced.empty?

        doc = Operations::Document.new(account_id: account_id, kind: 'purchase', supplier: invite.supplier, created_by: user,
                                       first_due_on: Date.current + 30, installments: 1)
        priced.each { |item, cents| doc.items.build(product: item.product, quantity: item.quantity, unit_price_cents: cents) }
        doc.save!
        update!(status: 'closed', awarded_invite: invite, purchase_document: doc)
        doc
      end
    end

    def cancel!
      raise InvalidTransition, 'A cotação já foi concluída.' if status == 'closed'

      update!(status: 'cancelled')
    end

    private

    def assign_number
      self.number ||= (self.class.unscoped.where(account_id: account_id).maximum(:number) || 0) + 1
    end

    def items_limit
      errors.add(:base, "Uma cotação pode ter até #{MAX_ITEMS} itens.") if items.reject(&:marked_for_destruction?).size > MAX_ITEMS
    end
  end
end
