
https://share.google/aimode/M7VOnE4ed22l9dVdI
https://share.google/aimode/ZoAzoMUnM6nlyQukm
https://share.google/aimode/7vQ6eoHrm5PMlUDzg
https://share.google/aimode/xGvO8nus5BRvscnA9
https://share.google/aimode/jMFcqwdijhcgZb67L

- Agora preciso criar para a digital ocean doks 1.37 as configurações de instalação de 2 redis. 1 com perfil de banco de dados e outro com perfil de cache em memória.
Gostaria de fazer a instalação usando helm charts de parametrizar com redis-db-values-prod.yanl e redis-cache-values-prod.yaml. Se eu quiser posso adicionar outros valides pra outros envia como local com kind, dev, stg(Stagin). É importante também parametrizar—kube-context $context


**Para instalar duas instâncias distintas do Redis no DOKS 1.37 com perfis separados (Banco de Dados persistente vs. Cache puro em memória), utilize o chart** [bitnamicharts/redis](https://hub.docker.com/r/bitnamicharts/redis) **via OCI (`oci://registry-1.docker.io/bitnamicharts/redis`) com dois releases Helm independentes (`redis-db` e `redis-cache`).**[[1](https://hub.docker.com/r/bitnamicharts/redis)]

Como o modelo da Bitnami passou por mudanças de licenciamento de imagens (_Bitnami Secure Images_ vs. `bitnamilegacy` / imagens oficiais), é importante fixar explicitamente o repositório e a tag da imagem nos arquivos `values` (como a imagem oficial `redis:8.12-alpine` ou `bitnamilegacy/redis`) para evitar falhas de `ImagePullBackOff` em produção. [[1](https://northflank.com/blog/bitnami-deprecates-free-images-migration-steps-and-alternatives), [2](https://www.reddit.com/r/kubernetes/comments/1rgjuxu/anyone_running_production_redis_on_without/), [3](https://iits-consulting.de/en/blog/bitnami-change-2025-your-helm-charts-broke-your-deployment-broke-what-now)]

1. Arquivo `redis-db-values-prod.yaml` (Perfil Banco de Dados)

Focado em **durabilidade e não-evicção**. Usa disco persistente do DOKS (`do-block-storage-retain` para evitar perda acidental do volume caso o PVC seja deletado), AOF (_Append-Only File_) ativado e política `noeviction` para nunca apagar metadados (`config`) ou planilhas (`enterprise`) por falta de memória. [[1](https://docs.digitalocean.com/products/kubernetes/how-to/add-volumes/)]

yaml

```
architecture: standalone

image:
  registry: docker.io
  repository: redis
  tag: "8.12-alpine"

auth:
  enabled: true
  # Em produção, prefira criar um Secret antes e referenciá-lo:
  existingSecret: "redis-db-secret"
  existingSecretPasswordKey: "redis-password"

master:
  count: 1
  # Evita que o redis-db e o redis-cache caiam no mesmo node de 8GB
  podAntiAffinityPreset: soft
  
  configuration: |-
    maxmemory 768mb
    maxmemory-policy noeviction
    appendonly yes
    appendfsync everysec
    save 900 1
    save 300 10

  persistence:
    enabled: true
    storageClass: "do-block-storage-retain"
    size: 5Gi

  resources:
    requests:
      cpu: 150m
      memory: 512Mi
    limits:
      cpu: 500m
      memory: 1Gi

metrics:
  enabled: true
  serviceMonitor:
    enabled: false # Mude para true se usar Prometheus Operator / VictoriaMetrics
```

Use o código com cuidado.

---

2. Arquivo `redis-cache-values-prod.yaml` (Perfil Cache em Memória)

Focado em **velocidade e reciclagem automática**. Não cria disco (PVC desativado), desliga snapshots RDB/AOF para zero I/O de disco e usa `allkeys-lru` para descartar automaticamente as chaves menos acessadas quando atingir o teto de memória.

yaml

```
architecture: standalone

image:
  registry: docker.io
  repository: redis
  tag: "8.12-alpine"

auth:
  enabled: true
  existingSecret: "redis-cache-secret"
  existingSecretPasswordKey: "redis-password"

master:
  count: 1
  podAntiAffinityPreset: soft

  configuration: |-
    maxmemory 512mb
    maxmemory-policy allkeys-lru
    save ""
    appendonly no

  persistence:
    enabled: false

  resources:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      cpu: 500m
      memory: 640Mi

metrics:
  enabled: true
  serviceMonitor:
    enabled: false
```

Use o código com cuidado.

---

3. Comandos de Instalação Parametrizados (`$context` e `$env`)

Como você utiliza diferentes ambientes (`dev-local` no Kind, `dev`, `stg`, `prod`), basta criar arquivos seguindo o padrão `redis-db-values-<env>.yaml` (no Kind, por exemplo, trocando `storageClass` para `standard` e reduzindo `resources` e `maxmemory`) e executar:

bash

```shell
export CONTEXT="do-nyc1-prod-cluster" # ou kind-owner-manual-1-29
export ENV="prod"                     # ou dev-local, dev, stg
export NAMESPACE="redis"

# 1. Cria o namespace e os secrets de senha (ajuste as senhas antes de rodar)
kubectl --kube-context "$CONTEXT" create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl --kube-context "$CONTEXT" apply -f -

kubectl --kube-context "$CONTEXT" create secret generic redis-db-secret \
  --namespace "$NAMESPACE" \
  --from-literal=redis-password="TROQUE_SENHA_DB_FORTE" \
  --dry-run=client -o yaml | kubectl --kube-context "$CONTEXT" apply -f -

kubectl --kube-context "$CONTEXT" create secret generic redis-cache-secret \
  --namespace "$NAMESPACE" \
  --from-literal=redis-password="TROQUE_SENHA_CACHE_FORTE" \
  --dry-run=client -o yaml | kubectl --kube-context "$CONTEXT" apply -f -

# 2. Instala/Atualiza o Redis Perfil Banco de Dados
helm upgrade --install redis-db oci://registry-1.docker.io/bitnamicharts/redis \
  --kube-context "$CONTEXT" \
  --namespace "$NAMESPACE" \
  --version 28.3.20 \
  -f "redis-db-values-${ENV}.yaml"

# 3. Instala/Atualiza o Redis Perfil Cache
helm upgrade --install redis-cache oci://registry-1.docker.io/bitnamicharts/redis \
  --kube-context "$CONTEXT" \
  --namespace "$NAMESPACE" \
  --version 28.3.20 \
  -f "redis-cache-values-${ENV}.yaml"
```

Use o código com cuidado.

4. Endpoints Internos Gerados no Cluster

Após a instalação no namespace `redis`, sua aplicação Go deve apontar para os respectivos Services internos:

- **Redis DB (Metadados e Planilhas):** `redis-db-master.redis.svc.cluster.local:6379`
- **Redis Cache (Sessões/Queries rápidas):** `redis-cache-master.redis.svc.cluster.local:6379`

_(Nota sobre o chart Bitnami com imagem oficial `redis:8.12-alpine`: caso o script de inicialização padrão do chart Bitnami espere caminhos de diretórios exclusivos da imagem Bitnami como `/opt/bitnami/redis`, substitua `repository: redis` por `repository: bitnamilegacy/redis` com a tag correspondente ou desative os scripts de entrypoint customizados)._ [[1](https://www.reddit.com/r/kubernetes/comments/1rgjuxu/anyone_running_production_redis_on_without/)]

Se quiser já deixar pronto o arquivo de ambiente local, posso gerar os equivalentes **`redis-db-values-dev-local.yaml`** e **`redis-cache-values-dev-local.yaml`** ajustados para o Kind (`standard` StorageClass e limites reduzidos de memória) ou integrar esses comandos direto no seu script de deploy.


- Antes de seguir com as configs locais pro kind e development e staging no DOKS, gostaria de fazer uma config pra esses redis terem 1 nó master e cada cópia de escrita ficar em 1 node onde tem do deployment backend. Tanto o redis cache quanto o redis DB terão 1 no de escrita e réplicas de leitura. Em relação do redis de cache vou querer uma configuração do tipo deamonset (acho que é aquela em que cada nó recebe 1 copia , e nesse caso da leitura somente). No caso do redis DB com persistência, acho que o ideal seria uma config de nodeafinit igual ao deployment backend, ou vincular ele diretamente (não sei pois nunca fiz essas combinações realmente)

==**Para ter 1 nó de escrita (master) e réplicas de leitura distribuídas nos mesmos nodes onde roda o seu backend (2 nodes no DOKS), mude `architecture: replication` nos dois charts e utilize `affinity`(podAffinity) vinculada às labels do seu Deployment de backend.**==

O chart oficial da Bitnami não cria réplicas de leitura como `DaemonSet` nativamente (ele usa `StatefulSet`), mas configurar `replica.replicaCount: 2` com `podAntiAffinityPreset: hard` e `podAffinity` para o seu backend produz **exatamente o mesmo efeito prático**: garante 1 pod de leitura em cada node que hospeda o backend.

1. Como funciona a afinidade com o Deployment Backend

Para que o Kubernetes agende as réplicas de leitura nos mesmos nodes da sua aplicação, você precisa saber a label do pod do seu backend (ex: `app: owner-manual-api` ou `app.kubernetes.io/name: backend`).

- **Nas réplicas de leitura (`replica`):** Usamos `podAffinity` (atração para os pods do backend) + `podAntiAffinityPreset: hard` (impede duas réplicas do mesmo Redis no mesmo node). Resultado: **1 réplica de leitura por node de backend**.
- **No nó de escrita (`master`):** Ele fica agendado em um dos nodes de backend (ou no node disponível), e as réplicas sincronizam assincronamente com ele.
- **Ponto de atenção (Bitnami Image):** Como `architecture: replication` utiliza scripts internos do chart para configurar `replicaof` automaticamente, mantenha `repository: bitnamilegacy/redis` (em vez da imagem `redis:alpine` pura) para garantir total compatibilidade com os scripts de inicialização do chart.

---

2. Arquivo `redis-db-values-prod.yaml` (Master + Réplicas nos Nodes do Backend)

Substitua `app: owner-manual-api` pela label real dos pods do seu backend:

yaml

```yaml
architecture: replication

image:
  registry: docker.io
  repository: bitnamilegacy/redis
  tag: "7.4.2-debian-12-r0" # ou tag compatível disponível no bitnamilegacy

auth:
  enabled: true
  existingSecret: "redis-db-secret"
  existingSecretPasswordKey: "redis-password"

master:
  count: 1
  # Atrai o master para rodar junto com o deployment do backend
  affinity:
    podAffinity:
      preferredDuringSchedulingIgnoredDuringExecution:
        - weight: 100
          podAffinityTerm:
            labelSelector:
              matchLabels:
                app: owner-manual-api # <-- AJUSTE PARA A LABEL DO SEU BACKEND
            topologyKey: kubernetes.io/hostname

  configuration: |-
    maxmemory 768mb
    maxmemory-policy noeviction
    appendonly yes
    appendfsync everysec
    save 900 1
    save 300 10

  persistence:
    enabled: true
    storageClass: "do-block-storage-retain"
    size: 5Gi

  resources:
    requests:
      cpu: 150m
      memory: 512Mi
    limits:
      cpu: 500m
      memory: 1Gi

replica:
  # 2 réplicas para cobrir os 2 nodes de backend (1 leitura local em cada node)
  replicaCount: 2
  # Garante no máximo 1 réplica de leitura por node (comportamento equivalente a DaemonSet nos nodes alvo)
  podAntiAffinityPreset: hard

  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        - labelSelector:
            matchLabels:
              app: owner-manual-api # <-- AJUSTE PARA A LABEL DO SEU BACKEND
          topologyKey: kubernetes.io/hostname

  configuration: |-
    maxmemory 768mb
    maxmemory-policy noeviction
    appendonly yes
    appendfsync everysec

  persistence:
    enabled: true
    storageClass: "do-block-storage-retain"
    size: 5Gi

  resources:
    requests:
      cpu: 100m
      memory: 512Mi
    limits:
      cpu: 500m
      memory: 1Gi

metrics:
  enabled: true
```

Use o código com cuidado.

---

3. Arquivo `redis-cache-values-prod.yaml` (Master + Réplicas em Memória nos Nodes do Backend)

Mesma lógica de distribuição por node (1 réplica de leitura por node com backend), mas sem disco persistente (`persistence.enabled: false`) e com evicção `allkeys-lru`:

yaml

```yaml
architecture: replication

image:
  registry: docker.io
  repository: bitnamilegacy/redis
  tag: "7.4.2-debian-12-r0"

auth:
  enabled: true
  existingSecret: "redis-cache-secret"
  existingSecretPasswordKey: "redis-password"

master:
  count: 1
  affinity:
    podAffinity:
      preferredDuringSchedulingIgnoredDuringExecution:
        - weight: 100
          podAffinityTerm:
            labelSelector:
              matchLabels:
                app: owner-manual-api # <-- AJUSTE PARA A LABEL DO SEU BACKEND
            topologyKey: kubernetes.io/hostname

  configuration: |-
    maxmemory 512mb
    maxmemory-policy allkeys-lru
    save ""
    appendonly no

  persistence:
    enabled: false

  resources:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      cpu: 500m
      memory: 640Mi

replica:
  replicaCount: 2
  podAntiAffinityPreset: hard

  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        - labelSelector:
            matchLabels:
              app: owner-manual-api # <-- AJUSTE PARA A LABEL DO SEU BACKEND
          topologyKey: kubernetes.io/hostname

  configuration: |-
    maxmemory 512mb
    maxmemory-policy allkeys-lru
    save ""
    appendonly no

  persistence:
    enabled: false

  resources:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      cpu: 500m
      memory: 640Mi

metrics:
  enabled: true
```

Use o código com cuidado.

---

4. Como o Go deve conectar e aproveitar a leitura local no mesmo Node

Ao mudar para `architecture: replication`, o Helm cria **dois Services distintos** para cada instalação:

- **Escrita (`SET`, `HSET`, `ZADD`):**
    - `redis-db-master.redis.svc.cluster.local:6379`
    - `redis-cache-master.redis.svc.cluster.local:6379`
- **Leitura (`GET`, `HGETALL`, `ZRANGE`):**
    - `redis-db-replicas.redis.svc.cluster.local:6379`
    - `redis-cache-replicas.redis.svc.cluster.local:6379`

**Dica de ouro no DOKS 1.37 (Zero tráfego entre nodes na leitura):**  
Para que o pod do backend leia **sempre da réplica que está no mesmo node físico** (evitando latência e tráfego de rede entre nodes), adicione a anotação `service.kubernetes.io/topology-mode: Auto` nos Services de réplica (via `replica.service.annotations` nos values acima). O Kubernetes vai rotear `redis-db-replicas` e `redis-cache-replicas` prioritariamente para o pod local daquele node.

5. Impacto na RAM dos seus 2 Nodes de 8 GB

Antes de aplicar em produção, verifique a soma de memória por node com essa topologia (`1 master + 2 replicas` para DB e Cache):

- **Redis DB:** 1 master (1Gi) + 2 réplicas (2x 1Gi) = até 3 GiB totais nos 2 nodes.
- **Redis Cache:** 1 master (640Mi) + 2 réplicas (2x 640Mi) = até 1,9 GiB totais nos 2 nodes.
- **Total Redis nos 2 nodes:** ~4,9 GiB de limite máximo (~2,5 GiB por node), deixando espaço saudável para o backend e o sistema operacional do DOKS.

Para ajustarmos os valores exatos antes de gerar os arquivos de **Kind (`dev-local`)**, **`dev`** e **`stg`**, me confirme:

- Qual é a **label exata** (`key: value`) e o **namespace** dos pods do seu deployment backend (para que o `podAffinity` encontre os pods corretamente — note que se o backend e o Redis estiverem em namespaces diferentes, precisamos adicionar `namespaces: ["mynsapp"]` no `podAffinityTerm`)
- Se você prefere ativar o **Redis Sentinel** (`sentinel.enabled: true`) para promoção automática caso o node do master reinicie, ou manter apenas replicação simples


- Qual a outra alternativa eu teria de fazer o cluster de redis por mim mesmo? Não sei de quando é a tag 7.4.2-debian-12-r0, mas a release principal , da comunidade, está na 8.12. Os projeto teve algumas polêmicas em 2022 ou 2023? Como é o suporte e expectativa de novas releases desse bitnami?

**Você não deve depender do catálogo gratuito da Bitnami para novas instalações em produção, pois ele foi congelado e arquivado; a melhor alternativa hoje é usar imagens oficiais (`redis:8.12-alpine` ou `valkey/valkey:9.2.2-alpine`) montando um StatefulSet próprio no Kubernetes ou usando o chart da comunidade Valkey.**

As polêmicas que você lembrou aconteceram em **março de 2024** (mudança de licença do Redis) e em **agosto/setembro de 2025** (mudança comercial da Bitnami pela Broadcom).

1. O que aconteceu com o Redis e o Valkey (2024–2026)

- **A polêmica de 2024:** Em março de 2024, a Redis Ltd. abandonou a licença open-source BSD e adotou licenças restritivas (RSALv2 e SSPLv1) para impedir que provedores de nuvem vendessem o Redis como serviço gerenciado. [[1](https://redis.io/blog/what-is-valkey/), [2](https://redis.io/legal/licenses/), [3](https://redis.io/blog/agplv3/)]
- **O nascimento do Valkey:** Em resposta, a Linux Foundation (com apoio da AWS, Google, Oracle e outros) criou o **Valkey**, um fork 100% open-source (licença BSD-3-Clause) a partir do Redis 7.2.4. [[1](https://valkey.io/), [2](https://redis.io/blog/what-is-valkey/), [3](https://encore.dev/articles/valkey-vs-redis)]
- **Situação atual:** Em maio de 2025, o Redis 8 voltou a oferecer uma opção open-source sob **AGPLv3** e hoje está na versão **8.12.2**. Enquanto isso, o **Valkey** evoluiu de forma independente, está na versão **9.2.2** e mantém total compatibilidade de protocolo (RESP) com clientes Go como o seu `redigo`. [[1](https://github.com/redis/redis/releases), [2](https://valkey.io/download/releases/), [3](https://valkey.io/download/), [4](https://encore.dev/articles/valkey-vs-redis), [5](https://redis.io/blog/agplv3/)]

2. Situação do Bitnami (Por que evitar `bitnamilegacy`)

- **Fim do catálogo gratuito:** Sob gestão da Broadcom, a Bitnami encerrou em **agosto/setembro de 2025** a publicação gratuita de imagens versionadas e atualizações de seus Helm charts. [[1](https://github.com/bitnami/charts/issues/35164), [2](https://www.chkk.io/blog/bitnami-deprecation)]
- **Expectativa de suporte:** O repositório `bitnamilegacy/redis` (de onde vem a tag `7.4.2-debian-12-r0`) é apenas um arquivo congelado para migração temporária — **não recebe mais patches de segurança nem versões novas** (como Redis 8.x). A alternativa gratuita atual (`bitnamisecure`) oferece apenas tags `latest` sem garantia de estabilidade para produção. [[1](https://www.chkk.io/blog/bitnami-deprecation), [2](https://github.com/bitnami/charts/issues/35164), [3](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/27267)]

3. Alternativas para montar seu cluster por conta própria no DOKS

Você tem três caminhos limpos e com suporte ativo para rodar 1 Master + Réplicas com `podAffinity` nos nodes do seu backend:

|Alternativa|Imagem / Chart|Manutenção e Suporte|Complexidade|
|---|---|---|---|
|**1. StatefulSet Próprio (Recomendado)**|Imagem oficial [Docker Hub Redis](https://hub.docker.com/_/redis)(`redis:8.12-alpine`) ou [Docker Hub Valkey](https://hub.docker.com/r/valkey/valkey) (`valkey/valkey:9.2.2-alpine`)|**Total.** Atualizações de segurança diretas das imagens oficiais, sem depender de wrappers de terceiros.|**Baixa** (um YAML de ~120 linhas com `StatefulSet` + 2 `Services` + `ConfigMap`).|
|**2. Helm Chart Oficial do Valkey**|Chart `valkey/valkey` (mantido pela comunidade Linux Foundation)|**Ativo.** Suporte nativo a replicação, Sentinel, métricas e configuração declarativa.|**Baixa** (mesma experiência de `values.yaml` do Helm).|
|**3. Operator Kubernetes (OT-Container-Kit)**|`redis-operator` (Opstree)|**Ativo.** Gerencia failover automático, monitoramento e replicação via CRDs.|**Média** (exige instalar o operator antes no cluster).|

Como funciona o StatefulSet Próprio (Opção 1)

Para o seu caso (1 master + 2 réplicas presas aos nodes do backend, sem precisar da complexidade de Sentinel agora), um `StatefulSet` puro com imagem oficial `redis:8.12-alpine` é muito enxuto:

- **Identidade previsível:** O Kubernetes cria `redis-db-0`, `redis-db-1` e `redis-db-2`.
- **Auto-configuração via `initContainer` ou comando:** Se o hostname termina em `-0`, sobe como Master; se for `-1` ou `-2`, sobe passando `--replicaof redis-db-0.redis-db-headless 6379`.
- **Roteamento:** Um Service aponta para o pod `redis-db-0` (escrita) e outro Service aponta para os demais pods (leitura local no node via `topology-mode: Auto`).

Se você quiser migrar para uma solução livre do legado da Bitnami, qual caminho prefere que eu monte para os seus ambientes (`prod`, `stg`, `dev` e `kind`)?

**Manifestos K8s / Helm próprio** usando a imagem oficial **`redis:8.12-alpine`** (100% sob seu controle, sem dependências externas)**Helm Chart oficial do `valkey`** (mantendo compatibilidade total com seu código Go e `redigo`, mas com suporte comunitário ativo)


- Helm Chart oficial do valkey (mantendo compatibilidade total com seu código Go e redigo, mas com suporte comunitário ativo)

**Para instalar o Valkey usando o Helm Chart oficial da comunidade (`valkey-io/valkey-helm`), utilize o repositório OCI** oci://ghcr.io/valkey-io/valkey-helm/valkey **com `replica.enabled: true`, que já suporta nativamente a imagem oficial `valkey/valkey`, autenticação via Secret e afinidade por node/pod para cobrir seus nodes de backend.**

O chart oficial [Valkey Helm Chart](https://github.com/valkey-io/valkey-helm) (GA desde a versão 1.0.0) mantém total compatibilidade de protocolo (RESP) com o `redigo` e permite separar completamente o perfil de **Banco de Dados** (`valkey-db`) do perfil de **Cache** (`valkey-cache`). [[1](https://valkey.io/blog/valkey-helm-1.0.0-ga/), [2](https://github.com/valkey-io/valkey-helm)]

---

1. Arquivo `valkey-db-values-prod.yaml` (Perfil Banco de Dados)

Configurado com 1 Primary + 2 Réplicas (3 pods no total) atraídos para os nodes onde roda o seu backend, com disco persistente no DOKS (`do-block-storage-retain`), AOF ativo e política `noeviction`:

yaml

```
image:
  repository: valkey/valkey
  tag: "9.2.2-alpine"

auth:
  enabled: true
  # O chart oficial usa ACLs; aponte para um Secret contendo a senha do usuário default
  usersExistingSecret: "valkey-db-secret"
  aclUsers:
    default:
      passwordKey: "valkey-password"
      permissions: "~* &* +@all"

# 1 Primary + 2 Replicas = 3 instâncias no total (cobre os 2 nodes com folga)
replica:
  enabled: true
  replicas: 3

# Garante no máximo 1 pod desse Valkey por node + atração para os pods do backend
affinity:
  podAntiAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app.kubernetes.io/instance: valkey-db
        topologyKey: kubernetes.io/hostname
  podAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        podAffinityTerm:
          labelSelector:
            matchLabels:
              app: owner-manual-api # <-- AJUSTE PARA A LABEL DO SEU BACKEND
          topologyKey: kubernetes.io/hostname

valkeyConfig: |
  maxmemory 768mb
  maxmemory-policy noeviction
  appendonly yes
  appendfsync everysec
  save 900 1
  save 300 10

persistence:
  enabled: true
  storageClassName: "do-block-storage-retain"
  size: 5Gi

resources:
  requests:
    cpu: 150m
    memory: 512Mi
  limits:
    cpu: 500m
    memory: 1Gi

metrics:
  enabled: true
```

Use o código com cuidado.

---

2. Arquivo `valkey-cache-values-prod.yaml` (Perfil Cache em Memória)

Configurado com `allkeys-lru` e sem snapshots/AOF em disco (`save ""` e `appendonly no`). _(Nota: como o chart oficial monta `/data` por padrão quando replicação está ativa, mantemos um volume pequeno ou `emptyDir` apenas para o handshake inicial de replicação, sem gravar dados em disco)_: [[1](https://github.com/valkey-io/valkey-helm/blob/main/valkey/values.yaml)]

yaml

```
image:
  repository: valkey/valkey
  tag: "9.2.2-alpine"

auth:
  enabled: true
  usersExistingSecret: "valkey-cache-secret"
  aclUsers:
    default:
      passwordKey: "valkey-password"
      permissions: "~* &* +@all"

replica:
  enabled: true
  replicas: 3

affinity:
  podAntiAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app.kubernetes.io/instance: valkey-cache
        topologyKey: kubernetes.io/hostname
  podAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        podAffinityTerm:
          labelSelector:
            matchLabels:
              app: owner-manual-api # <-- AJUSTE PARA A LABEL DO SEU BACKEND
          topologyKey: kubernetes.io/hostname

valkeyConfig: |
  maxmemory 512mb
  maxmemory-policy allkeys-lru
  save ""
  appendonly no

persistence:
  enabled: true
  storageClassName: "do-block-storage"
  size: 1Gi

resources:
  requests:
    cpu: 100m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 640Mi

metrics:
  enabled: true
```

Use o código com cuidado.

---

3. Comandos de Instalação Parametrizados (`$CONTEXT` e `$ENV`)

Utilizando o registro OCI oficial da [Valkey](https://valkey.io/blog/valkey-helm-1.0.0-ga/): [[1](https://valkey.io/blog/valkey-helm-1.0.0-ga/)]

bash

```
export CONTEXT="do-nyc1-prod-cluster"
export ENV="prod"
export NAMESPACE="valkey"

# 1. Cria namespace e secrets
kubectl --kube-context "$CONTEXT" create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl --kube-context "$CONTEXT" apply -f -

kubectl --kube-context "$CONTEXT" create secret generic valkey-db-secret \
  --namespace "$NAMESPACE" \
  --from-literal=valkey-password="TROQUE_SENHA_DB_FORTE" \
  --dry-run=client -o yaml | kubectl --kube-context "$CONTEXT" apply -f -

kubectl --kube-context "$CONTEXT" create secret generic valkey-cache-secret \
  --namespace "$NAMESPACE" \
  --from-literal=valkey-password="TROQUE_SENHA_CACHE_FORTE" \
  --dry-run=client -o yaml | kubectl --kube-context "$CONTEXT" apply -f -

# 2. Instala/Atualiza o Valkey DB
helm upgrade --install valkey-db oci://ghcr.io/valkey-io/valkey-helm/valkey \
  --kube-context "$CONTEXT" \
  --namespace "$NAMESPACE" \
  --version 1.1.0 \
  -f "valkey-db-values-${ENV}.yaml"

# 3. Instala/Atualiza o Valkey Cache
helm upgrade --install valkey-cache oci://ghcr.io/valkey-io/valkey-helm/valkey \
  --kube-context "$CONTEXT" \
  --namespace "$NAMESPACE" \
  --version 1.1.0 \
  -f "valkey-cache-values-${ENV}.yaml"
```

Use o código com cuidado.

4. Endpoints Internos no Cluster

O chart oficial cria Services separados para escrita (`-primary`) e leitura (`-replicas`) para cada release:

- **Valkey DB (Escrita):** `valkey-db-primary.valkey.svc.cluster.local:6379`
- **Valkey DB (Leitura):** `valkey-db-replicas.valkey.svc.cluster.local:6379`
- **Valkey Cache (Escrita):** `valkey-cache-primary.valkey.svc.cluster.local:6379`
- **Valkey Cache (Leitura):** `valkey-cache-replicas.valkey.svc.cluster.local:6379`

_(Nota sobre o número de réplicas nos 2 nodes: como o `podAntiAffinity` exige nodes distintos por pod e você possui 2 nodes de worker no DOKS, ajuste `replica.replicas: 2` em produção para que 1 Primary + 1 Réplica ocupem exatamente os 2 nodes disponíveis sem deixar um 3º pod em estado `Pending`)._

Se quiser prosseguir agora com os demais ambientes, posso gerar os pares de arquivos:

- **`valkey-db-values-dev-local.yaml`** e **`valkey-cache-values-dev-local.yaml`** (para o Kind, com 1 réplica, `standard` StorageClass e limites reduzidos)
- **`valkey-db-values-dev.yaml` / `stg.yaml`** (para os ambientes de desenvolvimento e homologação no DOKS)

Q:
- Qual é o fluxo completo pra definição dessas credenciais pro Go acessar o valkey? O chart cria um secret inicial com esses valores informados pra ser subistituodo ? O que seriam essas ACL?
usersExistingSecret: "valkey-db-secret"
 aclUsers:
 default:
 passwordKey: "valkey-password"
 permissions: "~* &* +@all"


**Com `usersExistingSecret` configurado, o chart não cria nem gerencia nenhum Secret — você mesmo cria o Secret no Kubernetes antes de instalar o chart, e o Valkey apenas lê a senha de dentro dele para montar as regras de autenticação (ACL).**

Se você deixasse `usersExistingSecret` vazio (`""`), aí sim o chart criaria um Secret automático com uma senha aleatória. Porém, criar o Secret antes (como fizemos com `valkey-db-secret`) evita que uma atualização do Helm sobrescreva ou perca a senha.

---

1. O que significa cada linha desse bloco ACL?

**ACL** (_Access Control List_) é o sistema de usuários e permissões nativo do Valkey. Ele substitui a antiga senha única global do Redis e permite definir _quem_ acessa _o quê_:

yaml

```
auth:
  enabled: true
  usersExistingSecret: "valkey-db-secret" # Nome do Secret K8s que VOCÊ criou no mesmo namespace do Valkey
  aclUsers:
    default:                              # Nome do usuário no Valkey ("default" é o padrão quando o Go envia só a senha)
      passwordKey: "valkey-password"      # Nome da chave (key) dentro do Secret K8s onde está a senha
      permissions: "~* &* +@all"          # Regras de permissão desse usuário no banco
```

Use o código com cuidado.

Detalhando as **permissões** (`~* &* +@all`):

- **`~*` (Chaves):** Permite ler e gravar em **qualquer chave** (`*`). Você poderia, por exemplo, restringir um serviço a `~prod:spreadsheets:*`.
- **`&*` (Pub/Sub):** Permite publicar e assinar **qualquer canal** de mensagens.
- **`+@all` (Comandos):** Permite executar **todos os comandos** (`GET`, `SET`, `HSET`, `ZADD`, `ZRANGE`, etc.). Para um usuário somente-leitura, por exemplo, você usaria `+@read -@write`.

---

2. Fluxo Completo: Da Criação do Secret até a Conexão do Go (`redigo`)

Como o Secret no Kubernetes tem escopo de **namespace**, o fluxo funciona em 4 passos:

Passo 1: Você cria o Secret no namespace do Valkey (`valkey`)

Antes de rodar o `helm upgrade --install`, você cria o objeto `valkey-db-secret` contendo a chave `valkey-password`:

bash

```
kubectl --kube-context "$CONTEXT" create secret generic valkey-db-secret \
  --namespace valkey \
  --from-literal=valkey-password="SUA_SENHA_SUPER_FORTE"
```

Use o código com cuidado.

Passo 2: O Helm Chart sobe o Valkey lendo esse Secret

Quando você instala o chart, o container do Valkey monta o `valkey-db-secret`, lê o valor de `valkey-password` e gera um arquivo interno `users.acl` com:

text

```
user default on >SUA_SENHA_SUPER_FORTE ~* &* +@all
```

Use o código com cuidado.

_(O próprio chart também usa essa mesma senha para autenticar a replicação interna entre o pod Primary e os pods Replicas)._

Passo 3: Você expõe a mesma senha no namespace da sua API Go

Como o seu Deployment do backend Go provavelmente roda em outro namespace (ex: `default` ou `app`), crie o mesmo Secret lá e injete como variável de ambiente:

bash

```
# Cria o secret no namespace da aplicação Go
kubectl --kube-context "$CONTEXT" create secret generic valkey-db-secret \
  --namespace default \
  --from-literal=valkey-password="SUA_SENHA_SUPER_FORTE"
```

Use o código com cuidado.

E no manifesto do `Deployment` da sua API Go:

yaml

```
env:
  - name: VALKEY_DB_PRIMARY_ADDR
    value: "valkey-db-primary.valkey.svc.cluster.local:6379"
  - name: VALKEY_DB_REPLICAS_ADDR
    value: "valkey-db-replicas.valkey.svc.cluster.local:6379"
  - name: VALKEY_DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: valkey-db-secret
        key: valkey-password
```

Use o código com cuidado.

Passo 4: O Go autentica via `redigo`

Como você configurou o usuário **`default`**, no `redigo` basta passar `redis.DialPassword(password)` (não precisa passar `DialUsername`):

go

```
pool := &redis.Pool{
	MaxIdle:     10,
	MaxActive:   50,
	IdleTimeout: 240 * time.Second,
	Dial: func() (redis.Conn, error) {
		return redis.Dial(
			"tcp",
			os.Getenv("VALKEY_DB_PRIMARY_ADDR"),
			redis.DialPassword(os.Getenv("VALKEY_DB_PASSWORD")),
		)
	},
}
```

Use o código com cuidado.

_(Se no futuro você criar um usuário customizado na ACL, como `worker_reader`, aí sim usaria `redis.DialUsername("worker_reader")` junto com `redis.DialPassword(...)`)._

Se quiser continuar a configuração dos ambientes agora, posso:

Gerar os arquivos **`values` equivalentes para `dev-local` (Kind)**, **`dev`** e **`stg`**Mostrar como configurar os **dois pools separados no `SpreadSheetsLoaderImpl`** (um de escrita no `-primary` e outro de leitura local nas `-replicas`)

