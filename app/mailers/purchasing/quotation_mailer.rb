# frozen_string_literal: true

module Purchasing
  class QuotationMailer < ApplicationMailer
    default from: -> { ENV.fetch('ERP_MAIL_FROM', 'compras@snap.ia.br') }

    def invite(invite, url)
      @invite = invite
      @quotation = invite.quotation
      @company = Account.find(@quotation.account_id).company_name
      @url = url
      mail(to: invite.supplier.email, subject: "Pedido de cotação nº #{@quotation.number} - #{@company}")
    end
  end
end
