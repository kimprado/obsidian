
- Research 

https://share.google/aimode/tL2OERH1llX2VO3NU


Aqui está a arquitetura completa e refeita para **ArgoCD 3.6+ (DOKS 1.37)** + **Traefik 3.8.0**, substituindo o contador simples por uma **lista estruturada de objetos no `values.yaml`**.

Dessa forma, cada instância carrega seu próprio `id` e pode ter parâmetros exclusivos (variáveis de ambiente, réplicas, recursos, middlewares específicos no Traefik, etc.), mantendo a atualização centralizada das tags via Kustomize.

---

1. Configuração no `values.yaml` do ArgoCD

No `values.yaml` da release do seu ArgoCD, garanta que o Kustomize tenha permissão para invocar o Helm e ler caminhos relativos:

yaml

```
configs:
  cm:
    kustomize.buildOptions: "--enable-helm --load-restrictor LoadRestrictionsNone"
```

Use code with caution.

---

2. Estrutura de Diretórios no Repositório Git

Organize a pasta que a `Application` do ArgoCD vai sincronizar:

![](data:image/png;base64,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)

---

3. Arquivos do Chart Helm (`deploy/chart/`)

A. `deploy/chart/Chart.yaml`

yaml

```
apiVersion: v2
name: app-instancias
description: Chart interno para instâncias dinâmicas roteadas via Traefik 3.8
type: application
version: 0.1.0
```

Use code with caution.

B. `deploy/chart/values.yaml`

Aqui você define uma lista limpa de instâncias. Cada item tem seu `id` (string ou número) e aceita overrides opcionais (como `replicas`, `env` ou `middlewares`) sem precisar alterar os templates:

yaml

```
imagem:
  repository: minha-registry/traefik-plugin-api
  tag: latest # Será sobrescrito pelo Kustomize

defaults:
  replicas: 1
  port: 8080
  host: api.interna.local
  entryPoint: web

instancias:
  - id: "1"
    env:
      TENANT_PLAN: "enterprise"
      CUSTOM_TIMEOUT: "30s"
  - id: "2"
    replicas: 2
    env:
      TENANT_PLAN: "pro"
  - id: "alpha-03" # Suporta IDs alfanuméricos se precisar no futuro
    middlewares:
      - name: rate-limit-especial
  # ... adicione quantas instâncias precisar
```

Use code with caution.

C. `deploy/chart/templates/services.yaml`

Itera sobre `.Values.instancias` usando o `.id` de cada objeto:

yaml

```
{{- range .Values.instancias }}
---
apiVersion: v1
kind: Service
metadata:
  name: meu-app-{{ .id }}-api
  labels:
    app.kubernetes.io/name: meu-app-api
    app.kubernetes.io/instance: meu-app-{{ .id }}-api
    app-id: "{{ .id }}"
spec:
  selector:
    app: meu-app-{{ .id }}-api
  ports:
    - name: http
      port: 80
      targetPort: {{ $.Values.defaults.port }}
{{- end }}
```

Use code with caution.

D. `deploy/chart/templates/deployments.yaml`

Injeta as variáveis de ambiente exclusivas de cada instância e aplica valores padrão caso algum campo opcional seja omitido:

yaml

```
{{- range .Values.instancias }}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: meu-app-{{ .id }}-api
  labels:
    app.kubernetes.io/name: meu-app-api
    app.kubernetes.io/instance: meu-app-{{ .id }}-api
    app-id: "{{ .id }}"
spec:
  replicas: {{ .replicas | default $.Values.defaults.replicas }}
  selector:
    matchLabels:
      app: meu-app-{{ .id }}-api
  template:
    metadata:
      labels:
        app: meu-app-{{ .id }}-api
        app-id: "{{ .id }}" # Útil para filtrar fluxos no Cilium Hubble
    spec:
      containers:
        - name: api
          image: "{{ $.Values.imagem.repository }}:{{ $.Values.imagem.tag }}"
          ports:
            - containerPort: {{ $.Values.defaults.port }}
          env:
            - name: APP_ID
              value: "{{ .id }}"
            {{- range $key, $val := .env }}
            - name: {{ $key }}
              value: "{{ $val }}"
            {{- end }}
{{- end }}
```

Use code with caution.

E. `deploy/chart/templates/ingressroute.yaml` (Traefik 3.8.0)

No **Traefik v3**, a API oficial é `traefik.io/v1alpha1` e o matcher `Header` exige exatamente 2 argumentos (nome e valor exato), usando crases `` ` `` para envolver os valores. Este template gera todas as rotas dentro de um único `IngressRoute` e suporta middlewares por instância:

yaml

```
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: roteamento-interno-apps
spec:
  entryPoints:
    - {{ .Values.defaults.entryPoint }}
  routes:
  {{- range .Values.instancias }}
    - match: Host(`{{ $.Values.defaults.host }}`) && Header(`x-app-id`, `{{ .id }}`)
      kind: Rule
      {{- if .middlewares }}
      middlewares:
        {{- toYaml .middlewares | nindent 8 }}
      {{- end }}
      services:
        - name: meu-app-{{ .id }}-api
          port: 80
  {{- end }}
```

Use code with caution.

_(Dica para Traefik 3.8: se você quiser que o match do header ignore diferenças entre maiúsculas/minúsculas no nome do header, o Traefik v3 já faz isso por padrão. Caso precise de match por regex no valor, troque `Header` por `HeaderRegexp`)._

---

4. Ponto de Entrada Kustomize (`deploy/kustomization.yaml`)

Este é o arquivo que a `Application` do ArgoCD lê. Ele manda o Kustomize renderizar o chart local (`./chart`) primeiro e, em seguida, substitui a tag da imagem em todos os `Deployments` gerados:

yaml

```
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

helmGlobals:
  chartHome: .

helmCharts:
  - name: chart
    releaseName: app-instancias
    valuesFile: chart/values.yaml

images:
  - name: minha-registry/traefik-plugin-api
    newTag: v1.4.2 # Seu CI atualiza apenas este campo
```

Use code with caution.

---

5. Exemplo de `Application` no ArgoCD

Aponte o `source.path` para o diretório `deploy` (onde está o `kustomization.yaml`) e defina o namespace único onde todas as instâncias vão rodar:

yaml

```
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: app-instancias-prod
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com
    targetRevision: main
    path: deploy
  destination:
    server: https://default.svc
    namespace: apps-internos # Mesmo namespace para observabilidade centralizada no Cilium
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

Use code with caution.

---

Fluxo de Operação no Dia a Dia

1. **Adicionar ou remover uma instância:** Você edita apenas a lista `instancias:` em `deploy/chart/values.yaml`. Se remover um item, o `prune: true` do ArgoCD apaga automaticamente o `Deployment`, `Service` e a regra no `IngressRoute` daquela instância.
2. **Atualizar a versão da aplicação:** Seu pipeline roda `kustomize edit set image minha-registry/traefik-plugin-api=minha-registry/traefik-plugin-api:v1.4.3` dentro da pasta `deploy/`. O ArgoCD renderiza o Helm novamente e aplica a nova tag nos 20 pods simultaneamente.
3. **Observabilidade no Cilium:** Como todos os pods recebem a label `app-id: "<id>"` no mesmo namespace (`apps-internos`), você consegue isolar o tráfego de uma instância específica no Hubble usando o filtro `--label app-id=1` ou ver a topologia completa entre o Traefik e os 20 serviços de uma só vez.

Se quiser refinar algum ponto específico antes de colocar em produção, me avise:

- Se alguma instância precisa montar **Secrets ou ConfigMaps exclusivos** (posso incluir a lógica dinâmica no `deployments.yaml`)
- Se você quer adicionar uma **rota de fallback** no `IngressRoute` caso chegue uma requisição sem o header `x-app-id` ou com um ID inexistente