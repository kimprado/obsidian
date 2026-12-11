# Notion - How TO

Here are the complete translations of the previous three resources into English, fully formatted and ready to be copied and pasted directly into your Notion.

---

**1. Wiki Database Properties (Notion Configuration)**

To transform your page into an organized, easily filterable Wiki, configure the following **properties** in your Engineering Wiki database:

- **Verification Owner:** *Person* type. Assign this to the Tech Lead or Security Engineer responsible for keeping the document updated.
- **Verification Status:** Enable Notion's native Wiki *Verification* feature (it creates a "Verified" badge with an expiration date). Set the expiration to **6 months** (essential for security).
- **Domain / Scope:** *Select* type. Options: `Security`, `Core Architecture`, `Infrastructure`, `Integrations`. (For this doc, use `Security`).
- **Criticality Level:** *Select* type. Options: `🔴 High`, `🟡 Medium`, `🟢 Low`. (Authentication must be `🔴 High`).
- **IdP / Provider:** *Select* type. Options: `Auth0`, `Keycloak`, `Cognito`, `Azure AD`, etc.

---

**2. Mermaid Chart Code (OIDC Flow)**

In Notion, type `/mermaid`, select the code block, and paste the text below. It will automatically render an interactive sequence diagram of the **Authorization Code Flow with PKCE** (the most secure standard for modern web/mobile apps):

**mermaid**

```
sequenceDiagram
    autonumber
    actor User as User (Browser/App)
    participant Client as Application (Client)
    participant IdP as Identity Provider (Auth0/Keycloak)
    participant API as Our API (Backend)

    User->>Client: Clicks "Login"
    Note over Client: Generates Code Verifier and Code Challenge (PKCE)
    Client->>User: Redirects to IdP with Code Challenge
    User->>IdP: Enters credentials (User/Pass)
    IdP->>Client: Redirects back with "Authorization Code"

    Note over Client: Token Exchange
    Client->>IdP: Sends Authorization Code + Code Verifier
    IdP->>IdP: Validates Code Verifier against Code Challenge
    IdP->>Client: Returns ID Token, Access Token & Refresh Token

    Note over Client: Accessing Protected Resources
    Client->>API: HTTP Request + Bearer [Access Token]
    API->>API: Validates Token Signature (JWKS) & Scopes
    API->>Client: Returns protected data
    Client->>User: Displays logged-in screen
```

Use o código com cuidado.

---

**3. Technical Specification Content (Markdown)**

Copy the content below and paste it directly into your Notion page:

**markdown**

```
# 🔐 Technical Specification: Authentication and Authorization with OIDC## 1. Overview & ContextThis document defines the security standard for user authentication and API authorization using the **OpenID Connect (OIDC)** protocol built on top of the OAuth 2.0 framework.

* **Identity Provider (IdP):**[e.g., Auth0 / Keycloak / AWS Cognito]***Flow Used:** Authorization Code Flow with PKCE (Proof Key for Code Exchange).***Target Audience:** Web Applications (SPA) and Mobile Apps consuming our internal APIs.---## 2. Requested Scopes & ClaimsWhen initiating the login flow, the application must explicitly request the following scopes to guarantee the user's identity and minimal required data:

| Scope | Returned Claim | Description / Internal Usage |
| :--- | :--- | :--- |
| `openid` | `sub` | **Mandatory.** Unique identifier for the user in the IdP (Subject ID). |
| `profile` | `name`, `picture` | Display name for the UI and the user's avatar URL. |
| `email` | `email`, `email_verified` | User's email address. Used for account reconciliation in our database. |
| `offline_access` | `refresh_token` | Requested to obtain a refresh token (when applicable). |---## 3. Token Management & Lifecycle
To mitigate the risk of credential leakage, token lifecycles follow strict expiration rules:### 3.1 Time-to-Live (TTL)***ID Token:** 1 hour (Used exclusively by the client side to render the user profile).***Access Token (JWT):** 15 minutes (Short lifespan for stateless validation across APIs).***Refresh Token:** 7 days (Used to renew the Access Token without forcing a user logout).### 3.2 Storage Strategy (Security)* **Web Applications (SPA):** Tokens **must not** be stored in`localStorage` or`sessionStorage` due to XSS vulnerability risks. They should be managed via **HttpOnly, SameSite=Strict Cookies** (Backend-for-Frontend - BFF pattern) or kept strictly in memory within the application state if the API is exposed directly.***Mobile Applications:** Stored natively using encrypted storage mechanisms such as **iOS Keychain** and **Android Keystore**.---## 4. Token Validation in the API (Backend)Our APIs validate the`Access Token` asynchronously (*Stateless*) to ensure optimal performance:

1. **Issuer Validation (`iss`):** Must exactly match our IdP's URL.
2. **Audience Validation (`aud`):** Must match our registered API Identifier.
3. **Expiration Validation (`exp`):** Reject any request if the current timestamp is greater than`exp`.
4. **Signature Validation (JWKS):** The API periodically fetches the IdP's public keys from the`/.well-known/jwks.json` endpoint to validate the JWT's cryptographic signature, avoiding an HTTP request to the IdP on every user call.---## 5. Required Environment VariablesConfiguration variables that must be mapped across Staging and Production environments:```env
OIDC_ISSUER_URL=https://your-idp.com
OIDC_CLIENT_ID=your_client_id_here
OIDC_AUDIENCE=https://yourcompany.com
```>⚠️ **Warning:** Never commit sensitive credentials or client secrets (Client Secrets) to the code repository. Always use the official infrastructure secrets manager.
```

Use o código com cuidado.

Now that the documentation is fully translated into English, what should we refine next?

- We can detail the **technical steps to configure Refresh Token Rotation**.
- We can write a **code snippet in Node.js or Python to handle the JWT validation**.
- We can create a **security testing checklist for your QA team** to validate this implementation.

PT_BR:

Aqui estão os três recursos completos e prontos para você copiar, colar e estruturar o seu Notion para documentar o fluxo de autenticação OIDC.

---

**1. Propriedades do Banco de Dados da Wiki (Configuração no Notion)**

Para transformar sua página em uma Wiki organizada e fácil de filtrar, configure as seguintes **propriedades (Properties)** no banco de dados da sua Wiki de Engenharia:

- **Proprietário (Verification Owner):** Tipo *Person*. Atribua ao Tech Lead ou Engenheiro de Segurança responsável por manter o documento atualizado.
- **Status de Verificação:** Ative o recurso nativo de *Verification* da Wiki do Notion (ele cria um selo de "Verificado" com data de expiração). Configure a expiração para **6 meses** (essencial para segurança).
- **Domínio / Escopo:** Tipo *Select*. Opções: `Segurança`, `Arquitetura Core`, `Infraestrutura`, `Integrações`. (Para este doc, use `Segurança`).
- **Nível de Criticidade:** Tipo *Select*. Opções: `🔴 Alta`, `🟡 Média`, `🟢 Baixa`. (Autenticação deve ser `🔴 Alta`).
- **IdP / Provedor:** Tipo *Select*. Opções: `Auth0`, `Keycloak`, `Cognito`, `Azure AD`, etc.

---

**2. Código do Gráfico Mermaid (Fluxo OIDC)**

No Notion, digite `/mermaid`, selecione o bloco de código e cole o texto abaixo. Ele gerará automaticamente um diagrama de sequência interativo do fluxo **Authorization Code com PKCE** (o padrão mais seguro para aplicações web/mobile atuais):

**mermaid**

```
sequenceDiagram
    autonumber
    actor Usuario as Usuário (Browser/App)
    participant Cliente as Aplicação (Client)
    participant IdP as Provedor de Identidade (Auth0/Keycloak)
    participant API as Nossa API (Backend)

    Usuario->>Cliente: Clica em "Login"
    Note over Cliente: Gera Code Verifier e Code Challenge (PKCE)
    Cliente->>Usuario: Redireciona para o IdP com Code Challenge
    Usuario->>IdP: Insere credenciais (User/Pass)
    IdP->>Cliente: Redireciona de volta com o "Authorization Code"

    Note over Cliente: Troca do Código pelo Token
    Cliente->>IdP: Envia Authorization Code + Code Verifier
    IdP->>IdP: Valida Code Verifier contra Code Challenge
    IdP->>Cliente: Retorna ID Token, Access Token & Refresh Token

    Note over Cliente: Acesso aos Recursos Protegidos
    Cliente->>API: Requisição HTTP + Bearer [Access Token]
    API->>API: Valida assinatura do Token (JWKS) e escopos
    API->>Cliente: Retorna os dados protegidos
    Cliente->>Usuario: Exibe a tela logada
```

Use o código com cuidado.

---

**3. Conteúdo da Especificação Técnica (Markdown)**

Copie o conteúdo abaixo e cole diretamente em uma página do seu Notion. Ele já vem estruturado tecnicamente para o cenário de OIDC:

**markdown**

```
# 🔐 Especificação Técnica: Autenticação e Autorização com OIDC## 1. Visão Geral e ContextoEsta documentação define o padrão de segurança para autenticação de usuários e autorização de APIs utilizando o protocolo **OpenID Connect (OIDC)** sobre o framework OAuth 2.0.

* **Provedor de Identidade (IdP):**[Ex: Auth0 / Keycloak / AWS Cognito]***Fluxo Utilizado:** Authorization Code Flow com PKCE (Proof Key for Code Exchange).***Público-alvo:** Aplicações Web (SPA) e Mobile que consomem nossas APIs internas.---## 2. Escopos (Scopes) e Claims SolicitadosAo iniciar o fluxo de login, a aplicação deve solicitar obrigatoriamente os seguintes escopos para garantir a identidade e os dados mínimos do usuário:

| Escopo | Claim Retornado | Descrição / Uso Interno |
| :--- | :--- | :--- |
| `openid` | `sub` | **Obrigatório.** Identificador único do usuário no IdP (ID de Assunto). |
| `profile` | `name`, `picture` | Nome exibido na interface e URL do avatar do usuário. |
| `email` | `email`, `email_verified` | E-mail do usuário. Usado para conciliação no nosso banco de dados. |
| `offline_access` | `refresh_token` | Solicitado para obter o token de atualização (quando aplicável). |---## 3. Gestão e Ciclo de Vida dos Tokens
Para mitigar riscos de vazamento de credenciais, o ciclo de vida dos tokens gerados segue regras rígidas:### 3.1 Tempo de Expiração (TTL)***ID Token:** 1 hora (Utilizado apenas pelo cliente para renderizar o perfil).***Access Token (JWT):** 15 minutos (Curto tempo de vida para validação stateless nas APIs).***Refresh Token:** 7 dias (Utilizado para renovar o Access Token sem deslogar o usuário).### 3.2 Estratégia de Armazenamento (Segurança)* **Aplicações Web (SPA):** Os tokens **não** devem ser salvos no`localStorage` ou`sessionStorage` devido ao risco de ataques XSS. Devem ser gerenciados via **HttpOnly, SameSite=Strict Cookies** (padrão Backend-for-Frontend - BFF) ou mantidos estritamente em memória no estado da aplicação se a API for exposta diretamente.***Aplicações Mobile:** Armazenados nativamente de forma criptografada usando **iOS Keychain** e **Android Keystore**.---## 4. Validação de Tokens na API (Backend)Nossas APIs validam o`Access Token` de forma assíncrona (*Stateless*) para garantir performance:

1. **Validação do Emissor (`iss`):** Deve corresponder exatamente à URL do nosso IdP.
2. **Validação do Público-alvo (`aud`):** Deve corresponder ao Identificador da nossa API.
3. **Validação de Expiração (`exp`):** Rejeitar requisições se o timestamp atual for maior que`exp`.
4. **Validação de Assinatura (JWKS):** A API busca periodicamente as chaves públicas do IdP no endpoint`/.well-known/jwks.json` para validar a assinatura criptográfica do JWT, sem precisar fazer uma requisição HTTP ao IdP a cada chamada do usuário.---## 5. Variáveis de Ambiente NecessáriasConfigurações necessárias que devem ser mapeadas nos ambientes de Staging e Produção:```env
OIDC_ISSUER_URL=https://seu-idp.com
OIDC_CLIENT_ID=seu_client_id_aqui
OIDC_AUDIENCE=https://suaempresa.com
```>⚠️ **Atenção:** Nunca commite credenciais ou segredos de clientes confidenciais (Client Secrets) no repositório de código. Use o gerenciador de segredos oficial da infraestrutura.
```

Use o código com cuidado.

---

Com a documentação estruturada, o que gostaria de refinar agora?

- Podemos detalhar o **passo a passo técnico de como configurar o mecanismo de rotação do Refresh Token (Refresh Token Rotation)**.
- Podemos escrever o **exemplo de código em Node.js/Python para validação do JWT nas suas APIs**.
- Podemos criar a **lista de testes de segurança que o time de QA deve executar** para validar essa implementação.