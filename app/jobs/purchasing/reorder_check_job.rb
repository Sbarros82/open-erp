# frozen_string_literal: true

module Purchasing
  # Roda todo dia: para cada empresa com estoque mínimo configurado, cria uma cotação em rascunho
  # com o que está abaixo do mínimo. Não envia nada aos fornecedores: o envio é sempre uma decisão
  # de quem compra.
  class ReorderCheckJob < ApplicationJob
    queue_as :default

    def perform
      Product.unscoped.where('min_stock > 0').distinct.pluck(:account_id).each do |account_id|
        ReorderSuggestion.create_draft!(account_id, origin: 'auto')
      end
    end
  end
end
