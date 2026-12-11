# Global Strategies

É viável modelar os funcionários do Saas (ex: suporte), funcionários do tenant, e clientes do tenant todos com a mesma entidade e no mesmo banco de dados, alterando apenas os papéis que podem assumir?

**Sim, é totalmente viável** e, na verdade, esta é uma das abordagens mais comuns e eficientes para arquiteturas SaaS multi-tenant (*shared database, shared schema*). Centralizar os usuários em uma única entidade — geralmente chamada de `User` ou `Account` — simplifica drasticamente os processos de autenticação, segurança e auditoria.

A diferenciação de quem é quem e o que cada um pode fazer é resolvida através de **vínculos de relacionamento (Inquilino)** e **atribuição de permissões (Papéis/RBAC)**.

---

**🛠️ Como Modelar essa Estrutura**

Para que essa modelagem única funcione com segurança, a sua tabela de usuários ou o seu modelo de dados precisa de dois conceitos-chave: **Escopo (Tenant ID)** e **Papel (Role)**.

**1. A Estrutura de Campos Essenciais**

- **`tenant_id` (Opcional/Anulável):**
    - Para funcionários e clientes do Tenant, este campo aponta para o ID do inquilino correspondente.
    - Para os funcionários do próprio SaaS (como o suporte ou administradores globais), este campo fica **nulo (`NULL`)**, indicando que eles operam no nível da plataforma (Control Plane).
- **`role` ou `roles` (Papéis):**
    - Define o que o usuário pode fazer dentro do escopo dele (ex: `SUPER_ADMIN`, `TENANT_ADMIN`, `TENANT_SUPPORT`, `TENANT_USER`, `CUSTOMER`).

**2. Matriz de Identidade na Prática**

| **Tipo de Usuário** | **`tenant_id`** | **Exemplo de Role** | **Escopo de Acesso (Data Plane)** |
| --- | --- | --- | --- |
| **Funcionário do SaaS** (Suporte/Admin) | `NULL` | `GLOBAL_SUPPORT` | Enxerga a plataforma inteira e pode "incorporar" (fazer *impersonate*) em tenants para ajudar. |
| **Funcionário do Tenant** (Gerente) | `123` | `TENANT_ADMIN` | Controle total, mas **apenas** dentro do Tenant `123`. |
| **Funcionário do Tenant** (Operador) | `123` | `TENANT_OPERATOR` | Acesso limitado às ferramentas de trabalho do Tenant `123`. |
| **Cliente final do Tenant** | `123` | `CUSTOMER` | Acesso restrito ao seu próprio perfil de compras/dados dentro do Tenant `123`. |

---

**⚖️ Prós e Contras dessa Abordagem**

**👍 Vantagens**

- **Autenticação Unificada:** Você precisa de apenas uma tela de login e um único microsserviço ou lógica de autenticação (JWT, OAuth) para validar as credenciais.
- **Flexibilidade Extrema:** Se um cliente final do tenant for promovido a funcionário do tenant, basta alterar a Role dele. Não há necessidade de migrar dados entre tabelas.
- **Auditoria Centralizada:** Logs de acessos, alterações de senha e atividades ficam concentrados em um único histórico.

**👎 Riscos e Cuidados Críticos**

- **Risco de Vazamento de Dados (Exploit de ID):** O maior perigo é um erro de código permitir que um `CUSTOMER` do Tenant A acesse dados do Tenant B. É **obrigatório** implementar filtros globais no banco de dados (como *Row-Level Security* / RLS no PostgreSQL) para garantir que toda query filtre automaticamente pelo `tenant_id` do usuário logado.
- **Complexidade no Suporte Global:** Permitir que funcionários do SaaS com `tenant_id = NULL` acessem dados de clientes exige uma política rígida de controle. O ideal é que o suporte precise de uma autorização temporária (token de acesso ou log estrito) para visualizar o Data Plane de um cliente.

---

**💡 Alternativa Híbrida (Para Casos Específicos)**

Se os seus "Clientes do Tenant" tiverem propriedades e ciclos de vida absurdamente diferentes dos "Funcionários" (ex: um e-commerce onde o cliente tem dados de entrega, cartão salvo, pontos de fidelidade, e o funcionário tem apenas dados corporativos), uma alternativa comum é:

1. Manter a tabela `User` unificada apenas para **Credenciais** (ID, e-mail, senha hash, role).
2. Criar tabelas satélites como `EmployeeProfile` e `CustomerProfile` ligadas por chave estrangeira ao `User`, guardando ali os dados específicos de cada modelo de negócio.

Para te ajudar a desenhar a segurança dessa estrutura, você poderia me dizer:

- Qual **banco de dados** ou ORM você planeja usar (ex: PostgreSQL com RLS, MySQL, Prisma, Hibernate)?
- Os seus clientes finais terão fluxos de cadastro muito diferentes dos funcionários (ex: auto-registro público vs. convite por e-mail)?

Com isso, posso sugerir uma estratégia de segurança ou de tabelas satélites mais precisa para o seu projeto.

[Adoption](Global%20Strategies/Adoption%2040b701c3bc0d80768f7ff9cfc3a11f2a.md)