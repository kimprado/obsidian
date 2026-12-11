# k9s configuration

Research

[https://share.google/aimode/tDYCtH3u056x4OuXs](https://share.google/aimode/tDYCtH3u056x4OuXs)

[https://share.google/aimode/EVxuFogyDADi63NLx](https://share.google/aimode/EVxuFogyDADi63NLx)

[https://share.google/aimode/i3l8PL7mdnx5w4foV](https://share.google/aimode/i3l8PL7mdnx5w4foV)

 - Stern as plugin

- Stern as plugin
- Metrics Server

```yaml
plugins:
  # Combine logs from pods matching the active k9s filter ($FILTER) or current pod ($NAME)
  stern-filtered:
    shortCut: Shift-K
    confirm: false
    description: "Logs with Stern (filter or pod)"
    scopes:
      - pods
    command: bash
    background: false
    args:
      - -c
      - |
        QUERY="${FILTER:-$NAME}"
        stern "$QUERY" -n "$NAMESPACE" --context "$CONTEXT"

  # Interactively select multiple pods across all namespaces and stream logs with Stern
  stern-multi-select-all-ns:
    shortCut: Shift-M
    confirm: false
    description: "Logs with Stern (multi-select)"
    scopes:
      - pods
    command: bash
    background: false
    args:
      - -c
      - |
        SELECTED=$(kubectl get pods -A --context "$CONTEXT" \
          -o custom-columns=NS:.metadata.namespace,POD:.metadata.name --no-headers \
          | fzf -m --prompt="Select pods (Tab to mark): ")

        [ -z "$SELECTED" ] && exit 0

        NAMESPACES=$(echo "$SELECTED" | awk '{print $1}' | sort -u | paste -sd ',' -)
        PODS=$(echo "$SELECTED" | awk '{print $2}' | sort -u | paste -sd '|' -)

        stern "^($PODS)$" -n "$NAMESPACES" --context "$CONTEXT" --tail 50
        read -p "Stern exited. Press Enter to return to k9s..."

  # Interactively select multiple pods across single or all namespaces
  stern-multi-select:
    shortCut: Shift-Z
    confirm: false
    description: "Logs with Stern (multi-select)"
    scopes:
      - pods
    command: bash
    background: false
    args:
      - -c
      - |
        if [ "$NAMESPACE" = "all" ] || [ "$NAMESPACE" = "-" ]; then
          NS_FLAG="-A"
        else
          NS_FLAG="-n $NAMESPACE"
        fi

        SELECTED=$(kubectl get pods $NS_FLAG --context "$CONTEXT" \
          -o custom-columns=NS:.metadata.namespace,POD:.metadata.name --no-headers \
          | fzf -m --prompt="Select pods (Tab to mark): ")

        [ -z "$SELECTED" ] && exit 0

        NAMESPACES=$(echo "$SELECTED" | awk '{print $1}' | sort -u | paste -sd ',' -)
        PODS=$(echo "$SELECTED" | awk '{print $2}' | sort -u | paste -sd '|' -)

        stern "^($PODS)$" -n "$NAMESPACES" --context "$CONTEXT"

  # Combine logs using the selected pod's name prefix
  stern-pod-prefix:
    shortCut: Shift-L
    confirm: false
    description: "Logs with Stern (pod prefix)"
    scopes:
      - pods
    command: bash
    background: false
    args:
      - -c
      - |
        PREFIX=$(echo "$NAME" | sed -E 's/-[a-z0-9]{8,10}-[a-z0-9]{5}$|-[0-9]+$//')
        stern "$PREFIX" -n "$NAMESPACE" --context "$CONTEXT"

  # Combine logs from all pods managed by a Deployment, StatefulSet, or DaemonSet
  stern-controller:
    shortCut: Shift-L
    confirm: false
    description: "Logs with Stern (resource)"
    scopes:
      - deployments
      - statefulsets
      - daemonsets
    command: bash
    background: false
    args:
      - -c
      - |
        stern "$NAME" -n "$NAMESPACE" --context "$CONTEXT"

```

**1. O que faz o `kubectl rollout status`?**

O comando **`kubectl rollout status deployment/metrics-server -n kube-system`** bloqueia o seu terminal e acompanha em tempo real o progresso da implantação (ou atualização) de um Deployment, ReplicaSet ou DaemonSet até que **todas as réplicas novas estejam criadas, saudáveis (`Ready`) e as antigas encerradas**.

- **Na prática:** Sem esse comando, o `helm upgrade --install` termina assim que envia o YAML para a API do Kubernetes (mesmo que o container ainda esteja baixando a imagem ou falhando no `readinessProbe`). O `rollout status` espera o Kubernetes confirmar `"deployment "metrics-server" successfully rolled out"` antes de devolver o prompt, garantindo que o próximo comando (`k view-allocations -u`) não rode antes do pod estar pronto.

---

**2. Por que sugerir um `Application` do ArgoCD 2.4 (GitOps)?**

Como você já mencionou que o seu ambiente usa **ArgoCD 2.4**, instalar componentes de infraestrutura manualmente com `helm upgrade --install` gera dois riscos comuns:

1. **Drift (desvio de configuração):** Se alguém ou um pipeline sincronizar o cluster pelo ArgoCD, alterações feitas "na mão" via CLI podem ser sobrescritas ou ficar invisíveis no painel do ArgoCD.
2. **Reprodutibilidade do stack legado:** Ao declarar o `metrics-server` (com a versão exata `3.11.0` e o parâmetro `-kubelet-insecure-tls`) em um manifesto `Application` no Git, qualquer recriação de cluster sobe automaticamente com as mesmas versões travadas para o conjunto **Traefik 2.6.3 + cert-manager 1.7.1 + ArgoCD 2.4**.

---

**3. Manifesto `Application` compatível com ArgoCD 2.4**

No **ArgoCD 2.4** (que ainda não possuía suporte a *multiple sources* por Application, introduzido apenas no ArgoCD 2.6), a forma limpa e nativa de instalar um chart Helm externo mantendo os values declarados é embutir o bloco `helm.values` diretamente no `spec.source`:

**yaml**

```
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: metrics-server
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: default
  source:
    repoURL: https://github.io
    chart: metrics-server
    targetRevision: 3.11.0
    helm:
      releaseName: metrics-server
      values: |
        # Compatible with Kubernetes 1.21 - 1.24 stack
        # (Traefik 2.6.3 / ArgoCD 2.4 / cert-manager 1.7.1)
        args:
          - --kubelet-insecure-tls
  destination:
    server: https://default.svc
    namespace: kube-system
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=false

```

Use o código com cuidado.

**Detalhes importantes desse manifesto para o ArgoCD 2.4**

- **`targetRevision: 3.11.0`**: Trava a versão exata do chart (`metrics-server v0.6.4`) sem depender de tags móveis.
- **`helm.values`**: Substitui a necessidade de carregar um arquivo `metrics-server-legacy.yaml` separado (já que o ArgoCD 2.4 aceita apenas uma única `source` por `Application`).
- **`selfHeal: true` e `prune: true`**: Garante que, se alguém alterar os argumentos do Deployment manualmente via `kubectl edit`, o ArgoCD restaura o estado declarado no Git automaticamente.

Quer ajustar algum detalhe desse manifesto `Application`, como:

- **Trocar o `project` ou `namespace`** onde o seu ArgoCD está instalado?
- **Adicionar `resources` (requests/limits de CPU e memória)** no bloco `helm.values` para o `metrics-server`?

- Production Digital Ocean - DOKS

No **DOKS (DigitalOcean Kubernetes)** em produção, **você não deve usar `--kubelet-insecure-tls`** — o DOKS gerencia os certificados TLS dos kubelets automaticamente com rotação válida. Em vez disso, o ajuste recomendado para o DOKS é priorizar o **`InternalIP`** em `--kubelet-preferred-address-types` (para o tráfego ficar na rede privada VPC). [[1](https://github.com/digitalocean/DOKS/issues/2), [2](https://medium.com/@kubelet/dont-kubelet-insecure-tls-a9b8b16e8c67), [3](https://www.digitalocean.com/community/questions/how-to-run-metrics-server-in-managed-k8s)]

**1. Ponto crítico de compatibilidade: `K8s 1.21–1.24` vs. `DOKS v1.34.13`**

De acordo com a matriz oficial de compatibilidade do metrics-server: [[1](https://github.com/kubernetes-sigs/metrics-server)]

- O **metrics-server 0.6.x** (chart `3.11.0`, usado no stack legado 1.21–1.24) suporta **Kubernetes 1.25+** (e versões anteriores), mas **não é suportado no Kubernetes 1.34**. [[1](https://kubernetes-sigs.github.io/metrics-server/), [2](https://github.com/kubernetes-sigs/metrics-server)]
- Para **Kubernetes 1.34+ (`v1.34.13`)**, a linha oficialmente suportada é o **metrics-server 0.9.x**. [[1](https://github.com/kubernetes-sigs/metrics-server)]
- **Por que os mesmos `values` funcionam em ambos:** os parâmetros da interface do chart (`defaultArgs`, `replicas`, `podDisruptionBudget`, `resources`) são compatíveis entre a linha legada e a atual — basta manter o mesmo arquivo `values` e apontar a `-version` do chart para cada ambiente (`3.11.0` no legado `1.21–1.24` e a versão atual no DOKS `1.34.13`). [[1](https://github.com/kubernetes-sigs/metrics-server)]
- *(Nota: clusters DOKS recentes frequentemente já vêm com o `metrics-server` pré-instalado no `kube-system` como componente gerenciado — confira com `kubectl get deploy metrics-server -n kube-system` antes de instalar para não duplicar).*

---

**2. Arquivo `metrics-server-doks.yaml` (Pronto para Produção no DOKS)**

Este `values.yaml` remove o `--kubelet-insecure-tls`, força a coleta via rede interna da VPC (`InternalIP`), ativa alta disponibilidade (2 réplicas com `PodDisruptionBudget`) e define `resources` adequados para produção: [[1](https://medium.com/@kubelet/dont-kubelet-insecure-tls-a9b8b16e8c67), [2](https://github.com/digitalocean/DOKS/issues/2), [3](https://www.digitalocean.com/community/questions/how-to-run-metrics-server-in-managed-k8s), [4](https://kubernetes-sigs.github.io/metrics-server/)]

**yaml**

```
# metrics-server-doks.yaml
# Production-ready values for DigitalOcean Kubernetes (DOKS)
# Safe for both legacy clusters (chart 3.11.0 / K8s 1.21-1.24) and DOKS v1.34.13 (chart 3.13+)

replicas: 2

defaultArgs:
  - --cert-dir=/tmp
  - --kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname
  - --kubelet-use-node-status-port
  - --metric-resolution=15s

# Do NOT set --kubelet-insecure-tls on DOKS; DigitalOcean rotates valid kubelet certs automatically

podDisruptionBudget:
  enabled: true
  minAvailable: 1

resources:
  requests:
    cpu: 100m
    memory: 200Mi
  limits:
    cpu: 250m
    memory: 512Mi

topologySpreadConstraints:
  - maxSkew: 1
    topologyKey: kubernetes.io/hostname
    whenUnsatisfiable: ScheduleAnyway
    labelSelector:
      matchLabels:
        app.kubernetes.io/name: metrics-server

```

Use o código com cuidado.

---

**3. Como instalar em cada ambiente usando esse arquivo**

- **No DOKS `v1.34.13` (usa a versão mais recente compatível com K8s 1.34):**
    
    **bash**
    
    ```bash
    helm upgrade --install metrics-server metrics-server/metrics-server \
      --namespace kube-system \
      -f metrics-server-doks.yaml
    
    ```
    
    Use o código com cuidado.
    
- **No cluster legado `K8s 1.21–1.24` (fixando o chart `3.11.0`):**
    
    **bash**
    
    ```bash
    helm upgrade --install metrics-server metrics-server/metrics-server \
      --namespace kube-system \
      --version 3.11.0 \
      -f metrics-server-doks.yaml
    
    ```
    
    Use o código com cuidado.
    

Quer que eu gere também a versão **DOKS Production do manifesto `Application` do ArgoCD** com esses parâmetros (sem `--kubelet-insecure-tls` e com alta disponibilidade)?

- DOKS Production do manifesto Application do ArgoCD

Aqui está o manifesto **`Application` do ArgoCD** pronto para produção no **DOKS (DigitalOcean Kubernetes)**, sem `--kubelet-insecure-tls`, priorizando a rede interna da VPC (`InternalIP`), com alta disponibilidade (2 réplicas + `PodDisruptionBudget`) e compatível tanto com o **ArgoCD 2.4** quanto com versões mais recentes:

**[CODE-REVIEW]**

Version 3.14.0?
**yaml**

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: metrics-server
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: default
  source:
    repoURL: https://github.io
    chart: metrics-server
    # Use 3.11.0 for legacy K8s 1.21-1.24 clusters, or latest chart (e.g., 3.13.x) for DOKS v1.34.13
    targetRevision: 3.13.0
    helm:
      releaseName: metrics-server
      values: |
        replicas: 2

        defaultArgs:
          - --cert-dir=/tmp
          - --kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname
          - --kubelet-use-node-status-port
          - --metric-resolution=15s

        podDisruptionBudget:
          enabled: true
          minAvailable: 1

        resources:
          requests:
            cpu: 100m
            memory: 200Mi
          limits:
            cpu: 250m
            memory: 512Mi

        topologySpreadConstraints:
          - maxSkew: 1
            topologyKey: kubernetes.io/hostname
            whenUnsatisfiable: ScheduleAnyway
            labelSelector:
              matchLabels:
                app.kubernetes.io/name: metrics-server
  destination:
    server: https://default.svc
    namespace: kube-system
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=false

```

Use o código com cuidado.

**Checklist antes de aplicar no DOKS**

1. **Verifique se o DOKS já gerencia o `metrics-server`:** em clusters DOKS criados recentemente, a DigitalOcean já instala o `metrics-server` no `kube-system`. Se ele já existir como recurso gerenciado pelo DOKS, não aplique este `Application` para evitar conflito de `APIService` (`v1beta1.metrics.k8s.io`).
2. **Ajuste o `targetRevision`:** mantenha `3.13.0` (ou superior) para o **DOKS v1.34.13**, ou altere para `3.11.0` se for aplicar em um cluster legado **K8s 1.21–1.24**.

Se precisar adaptar esse mesmo padrão de `Application` do ArgoCD para os outros componentes do seu stack (**Traefik** ou **cert-manager**), ou se já estivermos encerrados por hoje, é só falar!