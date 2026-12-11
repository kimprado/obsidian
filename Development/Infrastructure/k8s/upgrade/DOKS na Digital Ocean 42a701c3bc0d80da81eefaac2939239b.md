# DOKS na Digital Ocean

- Resarch

[https://share.google/aimode/5dGpdoTYdqxY9eK9k](https://share.google/aimode/5dGpdoTYdqxY9eK9k) (redirecionamento)

[https://share.google/aimode/t9NF0LZ4eQMBLng4Q](https://share.google/aimode/t9NF0LZ4eQMBLng4Q)

[https://share.google/aimode/4vUoztp9lF0z5BU0I](https://share.google/aimode/4vUoztp9lF0z5BU0I)

[https://share.google/aimode/rdevWJUqK5ROA2uwy](https://share.google/aimode/rdevWJUqK5ROA2uwy) (bug letsencripti)

[https://share.google/aimode/X5On2799Yhj8m8UtX](https://share.google/aimode/X5On2799Yhj8m8UtX)

[https://share.google/aimode/DW8lmXPhe0N4pE1dG](https://share.google/aimode/DW8lmXPhe0N4pE1dG) (sweet spot)

[https://share.google/aimode/0pYyJBHk7LrhbwwDU](https://share.google/aimode/0pYyJBHk7LrhbwwDU)

[https://share.google/aimode/72sNtx6AlGoPecqYv](https://share.google/aimode/72sNtx6AlGoPecqYv)

[https://share.google/aimode/l358jR5abDpaDXWd1](https://share.google/aimode/l358jR5abDpaDXWd1)

[https://share.google/aimode/aEUSfSwqvfhYPs5tk](https://share.google/aimode/aEUSfSwqvfhYPs5tk)

[https://doc.traefik.io/traefik/migrate/v2-to-v3/](https://doc.traefik.io/traefik/migrate/v2-to-v3/)

[https://doc.traefik.io/traefik/migrate/v2-to-v3-details/](https://doc.traefik.io/traefik/migrate/v2-to-v3-details/)

Para atualizar a stack legada em produção (**DOKS 1.34**) sem indisponibilidade nas aplicações e sem perda de certificados TLS ou estado do GitOps, **execute a atualização em 4 fases sequenciais (de baixo risco para maior impacto em CRDs)**, validando antes no seu cluster **Kind** local com os mesmos manifestos.

**Resumo das Versões Alvo (Compatíveis com Kubernetes 1.34)**

| **Componente** | **Versão Atual** | **Versão Alvo Recomendada** | **Principal Quebra de Compatibilidade (Breaking Change)** |
| --- | --- | --- | --- |
| **1. Metrics Server** | Chart `3.14.0` *(não instalado)* | Chart **`3.14.0`** (App `0.8+`/`0.9+`) | Nenhuma quebra; já é a versão recomendada para K8s 1.34. |
| **2. Cert-Manager** | `v1.7.1` | **`v1.20.x` ou `v1.21.x`** | Remoção de APIs antigas (`v1alpha2`/`v1beta1`), exigência de atualização prévia de CRDs e ajuste de webhooks no DOKS. |
| **3. ArgoCD** | App `2.4.0` / Chart `4.9.4` | App **`v3.6.x`** / Chart **`10.20.x`** | Salto de major version (`2.x` → `3.x`), mudança de estrutura do `values.yaml` e atualização manual de CRDs antes do `helm upgrade`. |
| **4. Traefik** | App `2.6.3` / Chart `10.19.4` | App **`v3.7.x` / `v3.8.0`** / Chart **`42.4.x`** | **Remoção total do grupo `traefik.containo.us/v1alpha1`** (exige migrar todos os `IngressRoute` e `Middleware` para `traefik.io/v1alpha1`). |

---

**Pré-Requisito Obrigatório: Backup Completo Antes de Iniciar**

Antes de alterar qualquer CRD ou chart no cluster da DigitalOcean (`do-owner-production`), salve um backup de todos os recursos customizados e segredos críticos:

**bash**

```bash
mkdir -p ./backup-doks-$(date +%F)
cd ./backup-doks-$(date +%F)

# 1. Backup de Certificados, Issuers e Secrets TLS
kubectl --context do-owner-production get issuers,clusterissuers,certificates,certificaterequests -A -o yaml > backup-cert-manager.yaml
kubectl --context do-owner-production get secrets -A --field-selector type=kubernetes.io/tls -o yaml > backup-tls-secrets.yaml

# 2. Backup de Aplicações, Projetos e Segredos do ArgoCD
kubectl --context do-owner-production get applications,appprojects -n argocd -o yaml > backup-argocd-apps.yaml
kubectl --context do-owner-production get secrets -n argocd -l argocd.argoproj.io/secret-type -o yaml > backup-argocd-repos.yaml

# 3. Backup de todas as rotas e middlewares do Traefik (grupo legado containo.us)
kubectl --context do-owner-production get ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us,tlsoptions.traefik.containo.us -A -o yaml > backup-traefik-crds.yaml

```

Use o código com cuidado.

---

**Fase 1: Metrics Server (Risco Baixo — Zero Downtime)**

Como o Metrics Server ainda não está instalado em produção, você pode aplicá-lo diretamente com o chart **`3.14.0`** que já colocamos no seu script. [[1](https://artifacthub.io/packages/helm/metrics-server/metrics-server)]

1. **Ação:** Execute a instalação usando o arquivo `metrics-server-doks.yaml` (sem `-kubelet-insecure-tls`).
    
    **bash**
    
    ```bash
    helm --kube-context do-owner-production \
      upgrade --install metrics-server ./metrics-server-3.14.0.tgz \
      --namespace kube-system \
      --version 3.14.0 \
      -f metrics-server-doks.yaml
    ```
    
    Use o código com cuidado.
    
2. **Validação:** Aguarde 45 segundos e confirme que `kubectl top nodes` e `kubectl top pods -A` respondem sem erro. [[1](https://helmforge.dev/docs/charts/metrics-server/)]

---

**Fase 2: Cert-Manager (`v1.7.1` → `v1.21.x`) (Risco Médio)**

A versão `v1.7.1` está anos fora de suporte e utiliza APIs e flags incompatíveis com o Kubernetes 1.34. Como você instalou via manifesto estático (`cert-manager-v1.7.1.yaml`), a migração é direta, mas **nunca delete o namespace `cert-manager`** (isso apagaria os CRDs e poderia invalidar segredos vinculados). [[1](https://cert-manager.io/docs/releases/)]

1. **Auditoria de Recursos:** Verifique se algum `Certificate` ou `Issuer` nos seus repositórios ainda usa `apiVersion: cert-manager.io/v1alpha2` ou `v1beta1`. Todos devem estar em **`cert-manager.io/v1`**.
2. **Upgrade via Manifesto Oficial (ou Helm):**
    - Baixe o manifesto oficial da versão suportada para K8s 1.34 (`v1.21.x` ou `v1.20.x`): [[1](https://cert-manager.io/docs/releases/)]
        
        **bash**
        
        ```
        curl -L https://github.com -o cert-manager-v1.21.0.yaml
        kubectl --contextdo-owner-production apply -f cert-manager-v1.21.0.yaml
        ```
        
        Use o código com cuidado.
        
3. **Validação:**
    - Confira se os 3 pods (`cert-manager`, `cert-manager-cainjector`, `cert-manager-webhook`) estão `Running`.
    - Crie um `Certificate` de teste (staging Let's Encrypt ou self-signed) para garantir que o webhook de validação está respondendo ao API Server do K8s 1.34.

---

**Fase 3: ArgoCD (`2.4.0` / Chart `4.9.4` → `v3.6.x` / Chart `10.20.x`) (Risco Médio-Alto)**

O salto do ArgoCD `2.4` para o `3.6` atravessa várias versões principais. Seus pods das aplicações em produção **não caem** durante a atualização do ArgoCD, mas o painel e o sync param temporariamente. [[1](https://github.com/argoproj/argo-helm/releases), [2](https://artifacthub.io/packages/helm/argo/argo-cd)]

1. **Atualize os CRDs Manualmente Primeiro:** O Helm não atualiza CRDs existentes automaticamente (`Application`, `AppProject`, `ApplicationSet`). Baixe o chart `10.20.0` (ou mais recente) e aplique os CRDs antes do upgrade: [[1](https://artifacthub.io/packages/helm/argo/argo-cd), [2](https://argoproj.github.io/argo-helm/)]
    
    **bash**
    
    ```bash
    helm repo update argo
    helm pull argo/argo-cd --version 10.20.0
    tar -xzf argo-cd-10.20.0.tgz
    kubectl --context do-owner-production apply --server-side --force-conflicts -f argo-cd/templates/crds/
    
    ```
    
    Use o código com cuidado.
    
2. **Ajuste de `values.yaml` (ArgoCD 3.x):**
    - No ArgoCD 3.x, configurações antigas em `server.config` e `server.rbacConfig` foram movidas para o bloco raiz `configs.cm` e `configs.rbac`. Como você não passou `f` no seu script original, você não terá conflitos de chaves antigas de `values.yaml`.
    - Atenção apenas à senha admin: a estrutura do `argocd-secret` continua compatível com `admin.password` em bcrypt.
3. **Execute o Upgrade do Chart:**
    
    **bash**
    
    ```bash
    helm --kube-context do-owner-production \
      upgrade --install argocd ./argo-cd-10.20.0.tgz \
      --version 10.20.0 \
      -n argocd
    
    ```
    
    Use o código com cuidado.
    
4. **Validação:** Verifique se todas as `Applications` voltaram ao status `Synced` e `Healthy` (sem disparar recriações indesejadas em produção).

---

**Fase 4: Traefik (`2.6.3` / Chart `10.19.4` → `v3.7.x` / Chart `42.4.x`) (Risco Crítico — Exige Migração de CRDs)**

Esta é a etapa mais sensível porque **o Traefik v3 removeu completamente o grupo de API `traefik.containo.us/v1alpha1`**. Se você atualizar o Traefik antes de migrar os manifestos de rota, **todo o tráfego HTTP/HTTPS externo do cluster cairá imediatamente** até que as rotas sejam recriadas em `traefik.io/v1alpha1`. [[1](https://artifacthub.io/packages/helm/traefik/traefik/27.0.2)]

**Passo 4.1: Inventário e Conversão dos Manifestos (Antes de mexer no cluster)**

Liste tudo o que usa a API legada no cluster:

**bash**

```bash
kubectl --context do-owner-production get ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us,tlsoptions.traefik.containo.us -A

```

Use o código com cuidado.

Em todos os seus arquivos YAML (incluindo `traefik-dashboard-legacy.yaml`, `argocd-ingressroute.yaml` e os repositórios das suas aplicações no Git):

- Substitua `apiVersion: traefik.containo.us/v1alpha1` por **`apiVersion: traefik.io/v1alpha1`**.
- Revise regras de roteamento (`match: Host(...) && PathPrefix(...)`): no Traefik v3, a sintaxe de matchers v2 funciona se `core.defaultRuleSyntax: v2` for ativada nos argumentos adicionais, caso contrário expressões complexas com regex (`PathPrefix(`/api/{id:[0-9]+}`)`) exigem a sintaxe v3 (`PathRegexp`). **Ativar `defaultRuleSyntax=v2` na migração evita quebrar rotas antigas.** [[1](https://artifacthub.io/packages/helm/traefik/traefik/27.0.2)]

**Passo 4.2: Adaptação do `traefik-values-prod-legacy.yaml` para o Chart `42.4.x`**

O `values.yaml` do chart `10.19.4` tem chaves diferentes do chart `42.4.x`: [[1](https://artifacthub.io/packages/helm/traefik/traefik)]

- `providers.kubernetesCRD.allowCrossNamespace: true` (verifique se você usa `IngressRoute` apontando para `Middlewares` ou `Secrets` em outros namespaces).
- Certifique-se de que as anotações do Load Balancer da DigitalOcean (`service.beta.kubernetes.io/do-loadbalancer-*`) estejam mapeadas em `service.annotations`.
- **Importante:** Para não perder o IP público atual do Load Balancer da DigitalOcean (e evitar ter que alterar registros DNS no seu provedor), **faça o `helm upgrade` no mesmo release `traefik` e namespace `traefik`** sem deletar o `Service` existente.

**Passo 4.3: Execução da Atualização de CRDs e Chart**

1. Instale/atualize os novos CRDs do Traefik v3 (que criam o grupo `traefik.io/v1alpha1` em paralelo ao `traefik.containo.us/v1alpha1` existente):
    
    **bash**
    
    ```
    helm repo update traefik
    helm pull traefik/traefik --version42.4.3
    tar -xzf traefik-42.4.3.tgz
    kubectl --contextdo-owner-production apply --server-side --force-conflicts -f traefik/crds/
    ```
    
    Use o código com cuidado.
    
2. Aplique as versões atualizadas (`traefik.io/v1alpha1`) de todos os seus `IngressRoute`, `Middleware` e `TLSOption` (assim o cluster terá ambos os objetos cadastrados antes da virada).
3. Rode o `helm upgrade` para o Traefik v3:
    
    **bash**
    
    ```
    helm --kube-contextdo-owner-production \
      upgrade traefik ./traefik-42.4.3.tgz \
      --version42.4.3 \
      --namespace traefik \
      -f traefik-values-prod-v3.yaml
    ```
    
    Use o código com cuidado.
    
4. Após confirmar que todos os sites, certificados TLS e o dashboard do ArgoCD respondem normalmente, remova os objetos antigos do grupo `traefik.containo.us` para manter o cluster limpo. [[1](https://github.com/traefik/traefik-helm-chart/releases), [2](https://artifacthub.io/packages/helm/traefik/traefik)]

---

**Ordem Recomendada de Execução (Resumo Prático)**

1. **Semana 1 (Laboratório Kind):** Reproduza exatamente essas 4 fases no seu cluster `owner-manual-1-29` local e valide os novos arquivos de values (`traefik-values-dev-v3.yaml` e `traefik-values-prod-v3.yaml`).
2. **Semana 2 (Produção - Janela 1):** Execute **Backup** + **Fase 1 (Metrics Server)** + **Fase 2 (Cert-Manager)** + **Fase 3 (ArgoCD)**. Todas essas três etapas não interrompem o tráfego dos usuários finais.
3. **Semana 2 (Produção - Janela 2 / Baixo Tráfego):** Execute a **Fase 4 (Traefik v3)** com monitoramento em tempo real dos logs dos pods do Traefik (`kubectl logs -f -n traefik -l app.kubernetes.io/name=traefik`).

Se você quiser que eu monte os arquivos de configuração prontos para essa migração no seu repositório, me envie o conteúdo atual de:

- **`traefik-values-prod-legacy.yaml`**
- **`traefik-dashboard-legacy.yaml`** e **`argocd-ingressroute.yaml`**

Com eles, eu já te entrego os arquivos convertidos para o **Traefik v3 (`traefik.io/v1alpha1` + Chart `42.4.x`)** mantendo todas as suas anotações da DigitalOcean.

[https://share.google/aimode/aEUSfSwqvfhYPs5tk](https://share.google/aimode/aEUSfSwqvfhYPs5tk)

- 

Vamos tentar ser um pouco mais conservadores nesse guia passo a passo. Em vez de levar o Traefik direto pra V3, vamos antes decobri um release na 2.x, talvez 2.11+ que dê suporte para os dois formatos de api [traefik.io/v1alpha1](http://traefik.io/v1alpha1) e [traefik.containo.us/v1alpha1](http://traefik.containo.us/v1alpha1) ao mesmo tempo.  Com isso consigo ter uma previsão bem mais suave de zero downtime, e depois a migração pra v3 seria só a versão do chart ou algo mais simples. Faz sentido?

Outro ponto já instalei com o helm o metrics mais recente 0.9.0 em produção e validei ele, então pode remover-lo do guia.

helm list  -n kube-system  --kube-context do-owner-production
NAME          	NAMESPACE  	REVISION	UPDATED                                	STATUS  	CHART                	APP VERSION
metrics-server	kube-system	1       	2026-12-02 00:24:15.721012746 -0300 -03	deployed	metrics-server-3.14.0	0.9.0

**Faz total sentido e é exatamente a abordagem recomendada oficialmente pela Traefik (Blue/Green ou Canary de CRDs).** O **Traefik v2.11** (atualmente na release de segurança **`2.11.64`**, servida pela linha final do **Chart `27.x`**, como a `27.0.2` ou a última `27.x` disponível no seu `helm search repo`) é a ponte oficial criada justamente para suportar **simultaneamente** tanto o grupo legado `traefik.containo.us/v1alpha1` quanto o novo `traefik.io/v1alpha1`. [[1](https://community.traefik.io/t/new-security-update-for-traefik-2-11-2-11-64-3-7-3-7-20-and-3-8-3-8-0/30561), [2](https://traefik.io/blog/announcing-traefik-proxy-v2-11), [3](https://artifacthub.io/packages/helm/traefik/traefik)]

Com isso, você migra seus manifestos de rota no seu tempo, **com zero downtime**, e depois o salto para o Traefik v3 vira apenas um `helm upgrade` de versão de chart.

*(Metrics Server `3.14.0` / `0.9.0` removido do guia, já que você já validou em produção).*

---

**Visão Geral do Novo Plano Conservador (3 Fases)**

| **Ordem** | **Componente** | **De** | **Para** | **Impacto no Tráfego** |
| --- | --- | --- | --- | --- |
| **Fase 1** | **Cert-Manager** | `v1.7.1` | **`v1.21.0`** | Zero (não afeta tráfego existente) |
| **Fase 2** | **ArgoCD** | App `2.4.0` / Chart `4.9.4` | App **`v3.6.x`** / Chart **`10.20.0`** | Zero (apenas painel/sync pausa 1 min) |
| **Fase 3A** | **Traefik (Ponte v2.11)** | App `2.6.3` / Chart `10.19.4` | App **`v2.11.64`** / Chart **`27.x`** | **Zero (lê ambos os grupos de API)** |
| **Fase 3B** | **Migração de Rotas** | `traefik.containo.us/v1alpha1` | **`traefik.io/v1alpha1`** | **Zero (migração gradual via Git/YAML)** |
| **Fase 3C** | **Traefik (Corte v3)** | App `v2.11.64` / Chart `27.x` | App **`v3.8.0`** / Chart **`43.0.0`** | Zero (todos os manifestos já estarão em `traefik.io`) |

---

**Passo 0: Backup Rápido de Segurança (Antes de Começar)**

Rode uma única vez antes de mexer no cluster `do-owner-production`:

**bash**

```
mkdir -p ./backup-doks-$(date +%F)
kubectl --contextdo-owner-production get issuers,clusterissuers,certificates,secrets,applications,appprojects,ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us -A -o yaml > ./backup-doks-$(date +%F)/cluster-backup.yaml
```

Use o código com cuidado.

---

**Fase 1: Cert-Manager (`v1.7.1` → `v1.21.0`)**

Como você não tem `values` customizados e instalou via manifesto YAML estático, a atualização é direta e segura para o Kubernetes 1.34.

1. **Conferência rápida:** Garanta que seus `Certificate` e `Issuer` usam `apiVersion: cert-manager.io/v1` (não `v1alpha2`/`v1beta1`).
2. **Aplique o manifesto `v1.21.0`:**
    
    **bash**
    
    ```
    curl -L https://github.com -o cert-manager-v1.21.0.yaml
    kubectl --contextdo-owner-production apply -f cert-manager-v1.21.0.yaml
    ```
    
    Use o código com cuidado.
    
3. **Valide:***(Todos os pods devem ficar `Running` e todos os certificados existentes devem permanecer `Ready: True`).*
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get pods -n cert-manager
    kubectl --contextdo-owner-production get certificates -A
    ```
    
    Use o código com cuidado.
    

---

**Fase 2: ArgoCD (Chart `4.9.4` → `10.20.0`)**

Como você não usa `values` customizados (`USER-SUPPLIED VALUES: null`), basta atualizar os CRDs manualmente antes do `helm upgrade`.

1. **Baixe o chart `10.20.0` e extraia os CRDs:**
    
    **bash**
    
    ```
    helm repo update argo
    helm pull argo/argo-cd --version10.20.0
    tar -xzf argo-cd-10.20.0.tgz
    ```
    
    Use o código com cuidado.
    
2. **Atualize os CRDs via Server-Side Apply:**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production apply --server-side --force-conflicts -f argo-cd/templates/crds/
    ```
    
    Use o código com cuidado.
    
3. **Faça o upgrade da release `argocd`:**
    
    **bash**
    
    ```
    helm --kube-contextdo-owner-production \
      upgrade argocd ./argo-cd-10.20.0.tgz \
      --version10.20.0 \
      -n argocd
    ```
    
    Use o código com cuidado.
    
4. **Valide:**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get pods -n argocd
    kubectl --contextdo-owner-production get applications -n argocd
    ```
    
    Use o código com cuidado.
    

---

**Fase 3: Traefik em 3 Passos Seguros (`2.6.3` → `2.11.64` → `3.8.0`)**

**Etapa 3A: Subir para a Ponte `v2.11.64` (Chart `27.x`) — Suporte Dual de APIs**

A linha **27.x** do chart é a última da série v2 e instala os CRDs de ambos os grupos (`traefik.containo.us/v1alpha1` e `traefik.io/v1alpha1`) enquanto mantém suas rotas antigas funcionando imediatamente. [[1](https://artifacthub.io/packages/helm/traefik/traefik)]

1. **Descubra a versão exata mais recente da linha `27.x` no seu repositório Helm:***(Vamos chamar essa versão encontrada de `<CHART_27_VERSION>`, ex: `27.0.2`).*
    
    **bash**
    
    ```
    helm repo update traefik
    helm search repo traefik/traefik --versions | grep -E"27\.[0-9]+\.[0-9]+" | head -n5
    ```
    
    Use o código com cuidado.
    
2. **Baixe o chart `27.x` e instale os CRDs duais antes do upgrade:***(Confirme que ambos os grupos existem no cluster: `kubectl --context do-owner-production api-resources | grep traefik` — você verá `traefik.containo.us` e `traefik.io` lado a lado).*
    
    **bash**
    
    ```
    helm pull traefik/traefik --version <CHART_27_VERSION>
    tar -xzf traefik-<CHART_27_VERSION>.tgz
    kubectl --contextdo-owner-production apply --server-side --force-conflicts -f traefik/crds/
    ```
    
    Use o código com cuidado.
    
3. **Execute o upgrade para o Traefik `2.11.64` (mantendo o IP do Load Balancer da DigitalOcean):**
    
    **bash**
    
    ```
    helm --kube-contextdo-owner-production \
      upgrade traefik ./traefik-<CHART_27_VERSION>.tgz \
      --version <CHART_27_VERSION> \
      -n traefik \
      --set image.tag=v2.11.64
    ```
    
    Use o código com cuidado.
    
4. **Validação:** Verifique os logs (`kubectl --context do-owner-production logs -f -n traefik -l app.kubernetes.io/name=traefik`) e confirme que todos os seus sites e o dashboard do ArgoCD continuam respondendo sem nenhuma alteração nas rotas.

---

**Etapa 3B: Migrar Gradualmente seus Manifestos para `traefik.io/v1alpha1` (Sem Pressa)**

Agora que o Traefik `2.11.64` escuta os dois formatos ao mesmo tempo, você pode migrar seus arquivos com total tranquilidade:

1. **Liste tudo o que ainda está no grupo legado:**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us,tlsoptions.traefik.containo.us -A
    ```
    
    Use o código com cuidado.
    
2. **Converta um por um:**
    - Altere `apiVersion: traefik.containo.us/v1alpha1` para **`apiVersion: traefik.io/v1alpha1`** nos seus arquivos (`traefik-dashboard`, `argocd-ingressroute.yaml` e nas aplicações do ArgoCD).
    - Aplique o recurso novo (`traefik.io/v1alpha1`) e delete o recurso antigo (`traefik.containo.us/v1alpha1`).
3. **Checklist de conclusão da Etapa 3B:** O comando abaixo deve retornar **`No resources found`** para todos os tipos:
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us,tlsoptions.traefik.containo.us -A
    ```
    
    Use o código com cuidado.
    

---

**Etapa 3C: Salto Final para Traefik `v3.8.0` (Chart `43.0.0`)**

Quando não restar nenhum recurso em `traefik.containo.us/v1alpha1`, o upgrade para o Traefik v3 se resume a atualizar CRDs e rodar o `helm upgrade`: [[1](https://github.com/traefik/traefik-helm-chart)]

1. **Baixe o chart `43.0.0` e atualize os CRDs:**
    
    **bash**
    
    ```
    helm pull traefik/traefik --version43.0.0
    tar -xzf traefik-43.0.0.tgz
    kubectl --contextdo-owner-production apply --server-side --force-conflicts -f traefik/crds/
    ```
    
    Use o código com cuidado.
    
2. **Crie um arquivo mínimo `traefik-values-v3.yaml`** apenas para manter a compatibilidade de sintaxe de regras `v2` (como `Host` e `PathPrefix` antigos) e permitir `allowCrossNamespace`:
    
    **yaml**
    
    ```
    additionalArguments:
      -"--core.defaultRuleSyntax=v2"providers:kubernetesCRD:allowCrossNamespace:true
    ```
    
    Use o código com cuidado.
    
3. **Execute o upgrade final:**
    
    **bash**
    
    ```
    helm --kube-contextdo-owner-production \
      upgrade traefik ./traefik-43.0.0.tgz \
      --version43.0.0 \
      -n traefik \
      -f traefik-values-v3.yaml
    ```
    
    Use o código com cuidado.
    
4. **Limpeza opcional (após validar tudo em v3):** Remova os CRDs antigos do grupo `containo.us` para deixar o cluster limpo:
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production delete crd \
      ingressroutes.traefik.containo.us \
      ingressroutetcps.traefik.containo.us \
      ingressrouteudps.traefik.containo.us \
      middlewares.traefik.containo.us \
      middlewaretcps.traefik.containo.us \
      serverstransports.traefik.containo.us \
      tlsoptions.traefik.containo.us \
      tlsstores.traefik.containo.us \
      traefikservices.traefik.containo.us
    ```
    
    Use o código com cuidado.
    

Quer rodar o comando `helm search repo traefik/traefik --versions | grep -E "27\."` agora no seu terminal para confirmarmos a versão exata do chart `27.x` disponível no seu repo antes de atualizar seu script **`install-offline.sh`**?

- Vamos continuar da etapa  Etapa 3B, mas me dê todo o guia novamente. Não altere nada das etapas  Etapa 3B em diante para que fique igual às primeiras versões que me mandou.

Aqui está o guia completo, atualizado com as **Fases 1, 2 e 3A** já validadas (incluindo todas as correções de CRDs, labels/annotations de ownership do Helm, remoção de `Service`/`Deployment` com campos imutáveis e a versão `v1.21.3` do Cert-Manager) e mantendo **exatamente a estrutura e o texto original das Etapas 3B e 3C** que você pediu.

---

**Visão Geral do Plano Conservador (DOKS 1.34)**

| **Ordem** | **Componente** | **De** | **Para** | **Status / Impacto no Tráfego** |
| --- | --- | --- | --- | --- |
| **Fase 1** | **Cert-Manager** | `v1.7.1` | **`v1.21.3`** | Concluído no Kind (Zero downtime) |
| **Fase 2** | **ArgoCD** | App `2.4.0` / Chart `4.9.4` | App **`v3.6.x`** / Chart **`10.20.0`** | Concluído no Kind (Zero downtime) |
| **Fase 3A** | **Traefik (Ponte v2.11)** | App `2.6.3` / Chart `10.19.4` | App **`v2.11.64`** / Chart **`27.0.2`** | Concluído no Kind (Lê ambos os grupos de API) |
| **Fase 3B** | **Migração de Rotas** | `traefik.containo.us/v1alpha1` | **`traefik.io/v1alpha1`** | **Próximo passo** (Zero downtime) |
| **Fase 3C** | **Traefik (Corte v3)** | App `v2.11.64` / Chart `27.0.2` | App **`v3.8.0`** / Chart **`43.0.0`** | Zero downtime (manifestos já em `traefik.io`) |

---

**Passo 0: Backup Rápido de Segurança (Antes de Executar em Produção)**

Rode uma única vez antes de mexer no cluster `do-owner-production`:

**bash**

```
mkdir -p ./backup-doks-$(date +%F)
kubectl --contextdo-owner-production get issuers,clusterissuers,certificates,secrets,applications,appprojects,ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us -A -o yaml > ./backup-doks-$(date +%F)/cluster-backup.yaml
```

Use o código com cuidado.

---

**Fase 1: Cert-Manager (`v1.7.1` → `v1.21.3`)**

1. **Conferência rápida:** Garanta que seus `Certificate` e `Issuer` usam `apiVersion: cert-manager.io/v1` (não `v1alpha2`/`v1beta1`).
2. **Baixe e aplique o manifesto `v1.21.3`:**
    
    **bash**
    
    ```
    if [ ! -f ./cert-manager-v1.21.3.yaml ];then
      curl -fL https://github.com -o cert-manager-v1.21.3.yamlfi
    kubectl --contextdo-owner-production apply -f ./cert-manager-v1.21.3.yaml
    ```
    
    Use o código com cuidado.
    
3. **Valide:***(Todos os pods devem ficar `Running` e todos os certificados existentes devem permanecer `Ready: True`).*
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get pods -n cert-manager
    kubectl --contextdo-owner-production get certificates -A
    ```
    
    Use o código com cuidado.
    

---

**Fase 2: ArgoCD (Chart `4.9.4` → `10.20.0`)**

1. **Baixe o chart `10.20.0`:**
    
    **bash**
    
    ```
    helm repo update argoif [ ! -f ./argo-cd-10.20.0.tgz ];then
      helm pull argo/argo-cd --version10.20.0fi
    ```
    
    Use o código com cuidado.
    
2. **Renderize e aplique os CRDs atualizados via Server-Side Apply:**
    
    **bash**
    
    ```
    helm template argocd ./argo-cd-10.20.0.tgz \
      --show-only templates/crds/crd-application.yaml \
      --show-only templates/crds/crd-applicationset.yaml \
      --show-only templates/crds/crd-appproject.yaml \
      | kubectl --contextdo-owner-production apply --server-side --force-conflicts -f -
    ```
    
    Use o código com cuidado.
    
3. **Adicione os metadados de ownership para o Helm adotar os CRDs no upgrade:**
    
    **bash**
    
    ```
    for crdin applications.argoproj.io applicationsets.argoproj.io appprojects.argoproj.io;do
      kubectl --contextdo-owner-production label crd $crd app.kubernetes.io/managed-by=Helm --overwrite
      kubectl --contextdo-owner-production annotate crd $crd meta.helm.sh/release-name=argocd meta.helm.sh/release-namespace=argocd --overwritedone
    ```
    
    Use o código com cuidado.
    
4. **Remova o Service antigo (`ClusterIP` normal) para o Helm recriar como Headless (`clusterIP: None`):**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production delete service argocd-application-controller -n argocd --ignore-not-found
    ```
    
    Use o código com cuidado.
    
5. **Faça o upgrade da release `argocd`:**
    
    **bash**
    
    ```
    helm --kube-contextdo-owner-production \
      upgrade --install argocd ./argo-cd-10.20.0.tgz \
      --version10.20.0 \
      -n argocd \
      --create-namespace
    ```
    
    Use o código com cuidado.
    
6. **Valide:**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get pods -n argocd
    kubectl --contextdo-owner-production get applications -n argocd
    ```
    
    Use o código com cuidado.
    

---

**Fase 3: Traefik em 3 Passos Seguros (`2.6.3` → `2.11.64` → `3.8.0`)**

**Etapa 3A: Subir para a Ponte `v2.11.64` (Chart `27.0.2`) — Suporte Dual de APIs**

A linha **27.x** do chart é a última da série v2 e instala os CRDs de ambos os grupos (`traefik.containo.us/v1alpha1` e `traefik.io/v1alpha1`) enquanto mantém suas rotas antigas funcionando imediatamente.

1. **Baixe o chart `27.0.2` e extraia os CRDs:**
    
    **bash**
    
    ```
    helm repo update traefikif [ ! -f ./traefik-27.0.2.tgz ];then
      helm pull traefik/traefik --version27.0.2fi
    mkdir -p ./traefik-bridge
    tar -xzf traefik-27.0.2.tgz -C ./traefik-bridge --strip-components=1
    ```
    
    Use o código com cuidado.
    
2. **Aplique os CRDs duais (`containo.us` + `traefik.io`):***(Confirme que ambos os grupos existem no cluster: `kubectl --context do-owner-production api-resources | grep traefik` — você verá `traefik.containo.us` e `traefik.io` lado a lado).*
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production apply --server-side --force-conflicts -f ./traefik-bridge/crds/
    ```
    
    Use o código com cuidado.
    
3. **Remova apenas o `Deployment` antigo (`spec.selector` imutável), mantendo o `Service`/LoadBalancer da DigitalOcean intacto:**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production delete deployment traefik -n traefik --ignore-not-found
    ```
    
    Use o código com cuidado.
    
4. **Execute o upgrade para o Traefik `2.11.64` (mantendo o IP do Load Balancer da DigitalOcean):**
    
    **bash**
    
    ```
    helm --kube-contextdo-owner-production \
      upgrade --install traefik ./traefik-27.0.2.tgz \
      --version27.0.2 \
      -n traefik \
      --create-namespace \
      --set image.tag=v2.11.64
    ```
    
    Use o código com cuidado.
    
5. **Validação:** Verifique os logs (`kubectl --context do-owner-production logs -f -n traefik -l app.kubernetes.io/name=traefik`) e confirme que todos os seus sites e o dashboard do ArgoCD continuam respondendo sem nenhuma alteração nas rotas.

---

**Etapa 3B: Migrar Gradualmente seus Manifestos para `traefik.io/v1alpha1` (Sem Pressa)**

Agora que o Traefik `2.11.64` escuta os dois formatos ao mesmo tempo, você pode migrar seus arquivos com total tranquilidade:

1. **Liste tudo o que ainda está no grupo legado:**
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us,tlsoptions.traefik.containo.us -A
    ```
    
    Use o código com cuidado.
    
2. **Converta um por um:**
    - Altere `apiVersion: traefik.containo.us/v1alpha1` para **`apiVersion: traefik.io/v1alpha1`** nos seus arquivos (`traefik-dashboard`, `argocd-ingressroute.yaml` e nas aplicações do ArgoCD).
    - Aplique o recurso novo (`traefik.io/v1alpha1`) e delete o recurso antigo (`traefik.containo.us/v1alpha1`).
3. **Checklist de conclusão da Etapa 3B:** O comando abaixo deve retornar **`No resources found`** para todos os tipos:
    
    **bash**
    
    ```
    kubectl --contextdo-owner-production get ingressroutes.traefik.containo.us,ingressroutetcps.traefik.containo.us,middlewares.traefik.containo.us,tlsoptions.traefik.containo.us -A
    ```
    
    Use o código com cuidado.
    

---

**Etapa 3C: Salto Final para Traefik `v3.8.0` (Chart `43.0.0`)**

Quando não restar nenhum recurso em `traefik.containo.us/v1alpha1`, o upgrade para o Traefik v3 se resume a atualizar CRDs e rodar o `helm upgrade`:

1. **Baixe o chart `43.0.0` e atualize os CRDs:**
    
    **bash**
    
    ```bash
    helm pull traefik/traefik --version 43.0.0
    tar -xzf traefik-43.0.0.tgz
    kubectl --context do-owner-production apply --server-side --force-conflicts -f traefik/crds/
    
    ```
    
    Use o código com cuidado.
    
2. **Crie um arquivo mínimo `traefik-values-v3.yaml`** apenas para manter a compatibilidade de sintaxe de regras `v2` (como `Host` e `PathPrefix` antigos) e permitir `allowCrossNamespace`:
    
    **yaml**
    
    ```yaml
    additionalArguments:
      - "--core.defaultRuleSyntax=v2"
    providers:
      kubernetesCRD:
        allowCrossNamespace: true
    
    ```
    
    Use o código com cuidado.
    
3. **Execute o upgrade final:**
    
    **bash**
    
    ```bash
    helm --kube-context do-owner-production \
      upgrade traefik ./traefik-43.0.0.tgz \
      --version 43.0.0 \
      -n traefik \
      -f traefik-values-v3.yaml
    
    ```
    
    Use o código com cuidado.
    
4. **Limpeza opcional (após validar tudo em v3):** Remova os CRDs antigos do grupo `containo.us` para deixar o cluster limpo:
    
    **bash**
    
    ```bash
    kubectl --context do-owner-production delete crd \
      ingressroutes.traefik.containo.us \
      ingressroutetcps.traefik.containo.us \
      ingressrouteudps.traefik.containo.us \
      middlewares.traefik.containo.us \
      middlewaretcps.traefik.containo.us \
      serverstransports.traefik.containo.us \
      tlsoptions.traefik.containo.us \
      tlsstores.traefik.containo.us \
      traefikservices.traefik.containo.us
    
    ```
    
    Use o código com cuidado.
    

Você gostaria de revisar o **`argocd-ingressroute.yaml`** antes de rodar a **Etapa 3B**, ou prefere executar a **Etapa 3B** no Kind agora e me avisar quando zerar os recursos `containo.us`?

[Redirect](DOKS%20na%20Digital%20Ocean/Redirect%2042f701c3bc0d8014a759c39e077d2d67.md)