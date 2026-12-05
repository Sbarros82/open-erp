# Perfis e assistente de acessos

**Acessos da equipe → Criar acesso com o assistente**. Informe nome e e-mail, escolha um perfil,
confira a empresa e as permissões e confirme. O sistema solicita o envio das instruções para
a pessoa criar a própria senha. Não compartilhe senhas entre usuários.

| Perfil | Acesso |
| --- | --- |
| Administrador (titular) | Administra a equipe e conserva as permissões atuais de dono da empresa. Não é concedido pelo assistente. |
| Secretaria | Clientes, turmas e matrículas, quando Educação estiver habilitada. |
| Recepção | Clientes e agenda, quando Clínica estiver habilitada. Pode concluir atendimentos, mas não altera procedimentos, preços ou baixas. |
| Financeiro | Contas a pagar e a receber, caixa, baixas e estornos. |

Os demais recursos e integrações legados não são liberados aos colaboradores. Esta fase
vincula cada novo e-mail a uma única empresa. Um e-mail que já existe não é transferido
ou vinculado automaticamente. O proprietário pode revogar um acesso sem apagar a conta
nem perder o histórico de autoria. A revogação bloqueia o próximo acesso, inclusive com
sessão aberta. A cobrança criada por uma matrícula/atendimento não é uma baixa financeira.

## Homologação do convite

1. Execute a migração da equipe e ative os módulos que serão usados.
2. Configure `ERP_MAIL_HOST` (subdomínio público, sem protocolo), `ERP_MAIL_FROM`,
   `ERP_SMTP_HOST`, `ERP_SMTP_USER`, `ERP_SMTP_PASSWORD` e, se necessário,
   `ERP_SMTP_PORT` (padrão 587). Use o cofre de segredos do ambiente.
3. Com a fila de e-mail ativa, convide uma conta fictícia e valide o link HTTPS,
   a definição de senha e o acesso pelo perfil. O link padrão do Devise expira em 6 horas.
4. Teste revogação com uma sessão já aberta. Antes de produção, revise também as APIs,
   integrações e rotas públicas herdadas que não fazem parte do assistente.

O painel de administração global do GoodJob não é exposto em produção. Em desenvolvimento
local, pode ser habilitado com `ENABLE_LOCAL_GOOD_JOB_DASHBOARD=1`.
