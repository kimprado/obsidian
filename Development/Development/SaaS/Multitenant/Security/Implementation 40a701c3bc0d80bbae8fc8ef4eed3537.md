# Implementation

1 - É viável ter um repositório web para admin e sua tela de login, e outro subdomínios com outros front-ends de features específicas com sue próprio login, mas que apontam todos para os mesmos serviços de autenticação? Além disso para aplicações web posso usar uma estratégia de rotas na URL para servir apps diferentes mas aproveitando a mesma sessão como se fosse um SSO?

**Sim, as duas estratégias não só são viáveis como são consideradas padrões de excelência (best practices)** no desenvolvimento de arquiteturas SaaS modernas. Ambas resolvem o problema de isolamento de experiência do usuário enquanto mantêm a centralização do controle (Control Plane).

Abaixo, explico como implementar cada uma delas de forma segura e eficiente.

---

**🌐 Cenário 1: Repositórios Diferentes com Subdomínios (Ex: `://saas.com` e `://saas.com`)**

Nesse modelo, você separa o código-fonte e o deploy dos seus front-ends, mas unifica o back-end de autenticação (Identity Provider - IdP).

- **Como funciona o Login Único (SSO) com Subdomínios:**
    - **Compartilhamento de Cookies (Recomendado):** Se a sua API de autenticação emitir um Cookie (Session ou JWT) com a flag `Domain=.saas.com`, esse cookie será enviado automaticamente pelo navegador tanto para `://saas.com` quanto para `://saas.com`. O usuário faz login em uma tela e já fica autenticado na outra.
    - **Redirecionamento Oauth2/OIDC (Alternativa):** Se os domínios forem completamente diferentes (ex: `admin.com` e `cliente.com`), você usa o padrão de redirecionamento. O app redireciona o usuário para `://saas.com`, o login é feito lá, e o usuário volta com um token.

| **Subdomínio** | **Front-end** | **Quem acessa?** | **Endpoint da API de Auth consumido** |
| --- | --- | --- | --- |
| **`://saas.com`** | Repositório A (React/Vue/Next) | Suporte SaaS e Admins Globais | `/api/v1/auth/login` (Valida se `tenant_id IS NULL`) |
| **`://saas.com`** | Repositório B (Outra tecnologia/repo) | Funcionários e Clientes do Tenant | `/api/v1/auth/login` (Exige contexto de tenant) |

---

**🛣️ Cenário 2: Estratégia de Rotas na URL aproveitando a mesma sessão (Ex: `://saas.com` e `://saas.com`)**

Essa estratégia funciona exatamente como um **SSO nativo baseado em caminhos (Path-based Routing)**. Como tudo roda sob o mesmo domínio exato (`saas.com`), o navegador compartilha 100% dos Cookies, `LocalStorage` e `SessionStorage` entre as aplicações de forma automática.

**Como servir Apps Diferentes (Repositórios Diferentes) na mesma URL?**

Para fazer isso mantendo repositórios separados no front-end, você utiliza um **Reverse Proxy** (como Nginx, Cloudflare Workers, AWS CloudFront ou Traefik) na frente das suas aplicações.

O proxy intercepta a requisição e direciona para o servidor/bucket correto de forma transparente para o usuário:

- Se a URL for `://saas.com*` ➡️ O Proxy busca os arquivos do **Repositório Admin**.
- Se a URL for `://saas.com*` ➡️ O Proxy busca os arquivos do **Repositório do Tenant**.
- Se a URL for `://saas.com*` ➡️ O Proxy direciona para o seu **Back-end/Microsserviços**.

**🔒 Como validar a sessão entre os Apps**

Como o Cookie/Token de sessão é o mesmo, o seu back-end ou o próprio Proxy (via *Edge Middleware*) deve validar o papel (*Role*) contido na sessão:

- Se o usuário tentar acessar `://saas.com` portando um token com a role `CUSTOMER`, o sistema bloqueia o acesso imediatamente (retornando HTTP 403) e o redireciona para a rota correta.

---

**⚖️ Qual das duas estratégias escolher?**

- **Escolha Subdomínios (`admin.` e `app.`) se:** Você quer isolamento total de rede, branding diferente para clientes (ex: permitir que o cliente use um domínio próprio como `://cliente.com`) ou se os times que desenvolvem o admin e o app de produto são completamente diferentes.
- **Escolha Rotas na URL (`/admin` e `/app`) se:** Você quer a forma mais simples e robusta de compartilhar sessão sem se preocupar com políticas complexas de CORS ou configuração de cookies multi-domínio, centralizando a segurança sob o mesmo guarda-chuva de domínio.

Se você optar pela estratégia de rotas ou subdomínios, me conte:

- Qual é a sua **infraestrutura de deploy ou nuvem** atual (ex: AWS, Vercel, Docker/Nginx local, Kubernetes)?
- Você pretende permitir que seus tenants usem **domínios customizados** no futuro (ex: `://empresadocliente.com`)?

Com essas respostas, posso te mostrar um exemplo prático de configuração de rotas no proxy ou explicar o impacto disso nos cookies de sessão.

2 -