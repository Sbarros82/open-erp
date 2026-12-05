# Snap ERP modular — primeira entrega

O núcleo financeiro registra recebíveis por empresa, sem depender do módulo Educação. Educação é opcional e parte do cadastro de clientes existente. Não há código condicionado a nome de empresa, nem dados de clientes reais.

## Executar o piloto

1. Trabalhe em ambiente de desenvolvimento ou homologação com banco separado. No Windows, use `docker compose -f docker-compose.local.yml up -d --build`.
2. Em um ambiente existente, faça backup e aplique `bin/rails db:migrate` antes de usar as telas.
3. Descubra o ID da empresa fictícia pelo console administrativo, depois ative o módulo com `bin/rails 'snap_erp:enable_education[ID]'` (ou `docker compose -f docker-compose.local.yml exec app bin/rails 'snap_erp:enable_education[ID]'`). Troque ID pelo número da empresa. Educação fica desativada até essa ação.
4. Crie um cliente fictício na empresa e uma turma em **Educação**. Salve a matrícula como rascunho com um total de R$ 900 e 3 parcelas. Confirme a matrícula e confira três parcelas de R$ 300 em **Contas a receber**.
5. Registre a baixa integral da primeira parcela. O painel deve mostrar R$ 300 recebidos e R$ 600 em aberto, sem movimentar estoque.

A confirmação é transacional, respeita vagas e não duplica parcelas. As parcelas são mensais, calculadas a partir da data original do primeiro vencimento, e diferenças de arredondamento são distribuídas em centavos. A baixa é manual e guarda data e usuário; não movimenta conta bancária. Compras já existentes sem empresa não recebem uma associação presumida: devem ser conciliadas antes de qualquer vinculação.

## Limites desta entrega

- Sem ficha clínica, dados de saúde, pagamentos online, emissão fiscal, estorno ou baixa parcial.
- O primeiro piloto cadastra o nome do curso na turma, sem catálogo acadêmico separado.
- A separação implantada cobre o fluxo novo e o módulo de compras alterado, não é uma auditoria de todos os módulos herdados.
- Antes de dados reais, validar mecanismos de backup/restauração, perfis de usuários, migração e operação. Clínica, integrações e regras avançadas são próximas etapas.
