# Piloto administrativo de Clínica

O módulo é opcional por empresa e usa o mesmo Contas a receber do ERP. Não exige o módulo Educação. É uma agenda operacional, não um prontuário.

## Teste em homologação

1. Use um banco separado, com backup, e aplique `bin/rails db:migrate`. Ative o módulo para a empresa de teste com `bin/rails 'snap_erp:enable_clinic[ID]'`.
2. Em **Clínica**, cadastre um profissional fictício e um procedimento fictício de 40 minutos por R$ 150,50. Depois selecione um cliente fictício existente e agende. O horário é interpretado no fuso configurado no ERP.
3. Agendar não cria cobrança. A agenda bloqueia horários sobrepostos para o mesmo profissional; um cancelamento não gera cobrança e libera o horário.
4. Conclua um atendimento cujo horário já começou. **Contas a receber** mostra uma parcela no valor do agendamento, com vencimento no dia da conclusão. Repetir a conclusão não duplica a cobrança. A baixa é manual e registra quem recebeu e quando.
5. Aplique a configuração somente à empresa que precisa do módulo. Antes de produção, valide permissões, restauração e as rotinas de atendimento.

Não incluído: estoque de insumos, pacotes de sessões, remarcação direta (cancele e crie outro horário), estorno, pagamentos online, emissão fiscal, prontuário, anamnese, fotos e dados de saúde.
