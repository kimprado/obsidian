
# Arquitetura de Infraestrutura, Observabilidade e Autenticação

> **Status:** Em implantação (Fase 1 - Enxuta)  
> **Contexto:** Equipe técnica reduzida (3 pessoas). Prioridade em estabilidade operacional e evolução do produto, evitando *overengineering* de infraestrutura de identidade no curto prazo.

---

## 1. Decisões de Arquitetura (ADRs)

### ADR-01: Stack de Observabilidade e Gestão com Usuários Locais (Curto Prazo)
* **Decisão:** Implantar **Grafana, VictoriaMetrics, Loki, Tempo e Rancher** utilizando **usuários locais** neste momento, adiando a implantação do **Authentik** (IdP interno).
* **Motivo:** Com 3 técnicos, o custo operacional de manter PostgreSQL, Redis, backups e certificados de um IdP próprio não se paga agora. O foco deve ser dar visibilidade e estabilidade ao produto.
* **Preparação para o futuro:**
  1. Cadastrar todos os usuários locais usando o **e-mail corporativo** (`nome@suaempresa.com.br`) como username/e-mail para facilitar o vínculo automático futuro.
  2. Manter **contas administrativas locais de emergência (*break-glass*)** salvas no **1Password** em todas as ferramentas críticas (mesmo após ativar o SSO no futuro).
  3. Proteger endpoints sem autenticação nativa (VictoriaMetrics, Loki, Tempo) via rede interna/VPN ou `BasicAuth` no Traefik.

### ADR-02: Fonte da Verdade de Identidade Interna (Médio/Longo Prazo)
* **Decisão:** Utilizar o **Google Workspace** como fonte única da verdade para usuários ativos e grupos de acesso, conectado futuramente ao **Authentik** (atuando como *Identity Broker* OIDC/SAML).
* **Padronização:** Criar grupos no Google Workspace no formato `funcao@suaempresa.com.br` (ex: `devops-admins@suaempresa.com.br`). No futuro, um *Property Mapping* no Authentik (`group.name.split('@')[0]`) extrairá apenas o prefixo para as ferramentas.

### ADR-03: Autenticação do Produto Principal (JWT + JWKS + RBAC)
* **Decisão:** Utilizar **OAuth 2.1 / OIDC com PKCE** e **Access Tokens JWT curtos** (< 600 bytes, expiração de 5–15 min) contendo apenas identidade (`sub`, `sid`, `tenant_id`) e papéis macro (`roles`), evitando o inchaço de token (*Token Bloat* / limite de 4KB–8KB de headers/cookies).
* **Permissões Granulares:** Resolvidas no backend via **cache em Redis** mapeando `tenant_id + role` para ações específicas.
* **Revogação:** Inclusão da claim `sid` (Session ID) no JWT combinada com *Refresh Token Rotation*.

---

## 2. Snippets de Configuração (Traefik Proxy + Kubernetes)

### 2.1. Habilitar Plugin JWT no Traefik (`values.yaml` do Helm)
```yaml
experimental:
  plugins:
    jwt:
      moduleName: https://github.com
      version: v1.9.0
```

### 2.2. Middleware de Validação JWT via JWKS (`jwt-middleware.yaml`)
*Valida assinatura assimétrica em memória RAM (cache do `/.well-known/jwks.json`) sem latência de rede por requisição.*

```yaml
apiVersion: traefik.io/v1alpha1
kind: Middleware
metadata:
  name: jwt-auth
  namespace: sua-app
spec:
  plugin:
    jwt:
      issuers:
        - https://seuproduto.com.br
      require:
        aud: api-seuproduto
      headers:
        X-User-Id: sub
        X-Tenant-Id: tenant_id
        X-User-Roles: roles
```

### 2.3. Roteamento com IngressRoute (`api-ingressroute.yaml`)
```yaml
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: api-backend-route
  namespace: sua-app
spec:
  entryPoints:
    - websecure
  routes:
    - match: Host(`https://seuproduto.com.br`) && PathPrefix(`/v1/public`)
      kind: Rule
      services:
        - name: backend-service
          port: 8080

    - match: Host(`https://seuproduto.com.br`) && PathPrefix(`/v1`)
      kind: Rule
      middlewares:
        - name: jwt-auth
      services:
        - name: backend-service
          port: 8080
```

---

## 3. Links e Referências Úteis

* **Gestão de Grupos (Google Workspace):** [Google Admin Console - Grupos](https://google.com)
* **Plugin Traefik JWT (Open Source):** [Dynamic JWT Validation Middleware (Traefik Catalog)](https://traefik.io)
* **IdP Futuro (Self-Hosted):** [Documentação Oficial Authentik](https://goauthentik.io)

---

## 4. Backlog Técnico (Próximas Fases)

- [ ] **Fase 1 (Atual):** Subir Grafana, VictoriaMetrics, Loki, Tempo e Rancher com usuários locais + senhas no 1Password.
- [ ] **Fase 1.1:** Proteger rotas internas de observabilidade (VM/Loki/Tempo) com `BasicAuth` ou restrição de rede no Traefik.
- [ ] **Fase 2:** Implementar fluxo OIDC + PKCE e endpoint `/.well-known/jwks.json` no produto principal + validação na borda via Traefik.
- [ ] **Fase 3 (Quando a equipe crescer):** Implantar Authentik no cluster K8s, integrar com Google Workspace e migrar Grafana, Rancher e AWS para SSO.
