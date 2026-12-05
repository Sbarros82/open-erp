# Núcleo operacional do Snap ERP

## Compras, vendas e estoque

1. Cadastre um fornecedor, um cliente e um produto físico na empresa de homologação.
2. Em **Compras do ERP**, salve um rascunho de 10 unidades a R$ 20 e confirme o recebimento. O estoque fica em 10 unidades e **Contas a pagar** recebe os R$ 200, divididos conforme o parcelamento escolhido.
3. Em **Vendas do ERP**, salve uma venda de 3 unidades a R$ 35 e confirme a saída. O estoque fica em 7 unidades e **Contas a receber** recebe R$ 105. O ERP bloqueia a saída sem saldo.
4. No **Estoque do ERP**, confira saldo e movimentações. Um saldo inicial pode ser registrado como ajuste motivado; não use esse ajuste para duplicar entradas já registradas pelo novo fluxo.
5. Uma confirmação não pode ser duplicada. Cancelar preserva o histórico e estorna as movimentações. Se já houver baixa, estorne a baixa no Financeiro antes de cancelar. O cancelamento de uma compra também é bloqueado se a reversão deixaria o saldo negativo.

## Contas e caixa

- A baixa é integral e manual. Recebimento entra no Caixa; pagamento sai. O estorno cria um registro compensatório e reabre o título, sem apagar o original.
- Contas em aberto não são caixa. O saldo registrado não é saldo bancário, não inclui contas fora do sistema e não substitui conciliação.
- Em um banco já usado pelos pilotos, a migração converte baixas anteriores registradas em Contas a receber em lançamentos iniciais de caixa, preservando data e operador.
- O escopo é um movimento de estoque por produto, em unidades inteiras, até 10 itens por documento, com até 24 parcelas mensais. Estoque, compras e vendas legados não são importados ou sincronizados automaticamente.

## Antes de publicar

Aplicar as migrações em homologação com PostgreSQL separado, conferir contas e estoques de abertura, rodar as verificações de isolamento e permissões, testar backup e restauração e desabilitar a criação pública de contas antes de expor o serviço. O compose local e seus dados de demonstração não devem ser usados como configuração de produção. Não há emissão fiscal, pagamento bancário, PDV, multiestoque, baixa parcial nem contabilidade nesta entrega.
