# Services apps/helm

[https://share.google/aimode/XjBzzlz4pwVkprELa](https://share.google/aimode/XjBzzlz4pwVkprELa)

[https://share.google/aimode/Kmd7hvbKeJu5UbZof](https://share.google/aimode/Kmd7hvbKeJu5UbZof)

[https://share.google/aimode/jDjnOOGNWireFrf2D](https://share.google/aimode/jDjnOOGNWireFrf2D)

**Sim, você pode instalar tanto o RabbitMQ quanto o Redis no Rancher** — **além de praticamente qualquer aplicação empacotada como Helm Chart ou manifesto Kubernetes nos clusters gerenciados por ele**. [[1](https://dev.to/womakerscode/introducao-ao-rancher-4ppi), [2](https://www.youtube.com/watch?v=d8zuMOwBPhk)]

O Rancher não limita você a um conjunto fixo de ferramentas. Ele atua como uma camada de gerenciamento e governança para clusters Kubernetes, permitindo implantar soluções por meio de **Charts/Apps**(repositórios Helm), **catálogos/aplicações** ou diretamente via **YAML/kubectl**. [[1](https://dev.to/womakerscode/introducao-ao-rancher-4ppi), [2](https://www.youtube.com/watch?v=d8zuMOwBPhk)]

**O que costuma ser instalado no Rancher**

**Mensageria e Cache:** RabbitMQ, Redis, Apache Kafka.

- **Mensageria e Cache:** RabbitMQ, Redis, Apache Kafka.

**Bancos de Dados:** PostgreSQL, MySQL, MariaDB, MongoDB.

- **Bancos de Dados:** PostgreSQL, MySQL, MariaDB, MongoDB.

**Monitoramento e Logs:** Prometheus, Grafana, Alertmanager, pilha ELK (Elasticsearch, Logstash, Kibana), Loki.

- **Monitoramento e Logs:** Prometheus, Grafana, Alertmanager, pilha ELK (Elasticsearch, Logstash, Kibana), Loki.

**CI/CD, Ingress e Infraestrutura:** NGINX Ingress, cert-manager, GitLab/GitHub runners, Argo CD, entre outros. [[1](https://www.youtube.com/watch?v=0V7Lct-KfwI&t=36), [2](https://dev.to/womakerscode/introducao-ao-rancher-4ppi), [3](https://pt.linkedin.com/pulse/top-5-open-source-monitoring-tools-kubernetes-sajiya-mirza?tl=pt), [4](https://www.youtube.com/watch?v=NTRLWcryaCA)]

- **CI/CD, Ingress e Infraestrutura:** NGINX Ingress, cert-manager, GitLab/GitHub runners, Argo CD, entre outros. [[1](https://www.youtube.com/watch?v=0V7Lct-KfwI&t=36), [2](https://dev.to/womakerscode/introducao-ao-rancher-4ppi), [3](https://pt.linkedin.com/pulse/top-5-open-source-monitoring-tools-kubernetes-sajiya-mirza?tl=pt), [4](https://www.youtube.com/watch?v=NTRLWcryaCA)]

**Pontos de atenção na prática**

**Em produção:** Para bancos de dados, filas (como RabbitMQ) e caches (como Redis), prefira **Helm Charts** ou **Operators** oficiais/bem mantidos, com **PersistentVolumes** configurados para não perder dados em reinicializações de pods.

- **Em produção:** Para bancos de dados, filas (como RabbitMQ) e caches (como Redis), prefira **Helm Charts** ou **Operators** oficiais/bem mantidos, com **PersistentVolumes** configurados para não perder dados em reinicializações de pods.

**Observabilidade:** O RabbitMQ (a partir da versão 3.8, via plugin Prometheus na porta `15692`) e o Redis podem expor métricas para serem coletadas pelo Prometheus e visualizadas no Grafana. [[1](https://www.youtube.com/watch?v=v0Huju3tef4&t=80)]

- **Observabilidade:** O RabbitMQ (a partir da versão 3.8, via plugin Prometheus na porta `15692`) e o Redis podem expor métricas para serem coletadas pelo Prometheus e visualizadas no Grafana. [[1](https://www.youtube.com/watch?v=v0Huju3tef4&t=80)]

**Recursos:** Ferramentas de monitoramento, logs e mensageria consomem bastante CPU, memória e disco em cargas altas; vale dimensionar bem o cluster antes de subir tudo junto. [[1](https://www.youtube.com/watch?v=v0Huju3tef4&t=80), [2](https://dev.to/womakerscode/introducao-ao-rancher-4ppi)]

- **Recursos:** Ferramentas de monitoramento, logs e mensageria consomem bastante CPU, memória e disco em cargas altas; vale dimensionar bem o cluster antes de subir tudo junto. [[1](https://www.youtube.com/watch?v=v0Huju3tef4&t=80), [2](https://dev.to/womakerscode/introducao-ao-rancher-4ppi)]

Para mais detalhes introdutórios sobre o catálogo de ferramentas, veja o artigo Introdução ao Rancher no DEV Community. [[1](https://dev.to/womakerscode/introducao-ao-rancher-4ppi)]

Se você quiser avançar, me diga:

- Se o ambiente é **teste/estudo** ou **produção**
- Qual **distribuição Kubernetes** você está usando (ex.: RKE2, K3s, EKS, GKE)
- Se precisa de ajuda com a **arquitetura** (ex.: cluster único vs. alta disponibilidade) ou **passo a passo de instalação** do Redis/RabbitMQ

- 2

**Não vem 100% pronto para logs com Loki — o Rancher entrega o Prometheus + Grafana já integrados via chart oficial, mas o Loki exige instalação e parametrização manual via Helm.**

A stack nativa do Rancher (**Rancher Monitoring**) resolve métricas de ponta a ponta com quase zero configuração, mas para centralizar logs das suas aplicações com Loki, você precisa adicionar um coletor de logs (como Promtail ou Grafana Alloy) e conectar tudo no Grafana.

**O que já vem pronto vs. o que precisa configurar**

| **Componente** | **Status no Rancher** | **Nível de Configuração** |
| --- | --- | --- |
| **Prometheus + Grafana** | **Pronto e integrado** (Chart `rancher-monitoring`) | **Quase zero:** já instala ambos, cria dashboards padrão do cluster e configura o datasource do Prometheus automaticamente. |
| **Loki (Armazenamento de Logs)** | **Não vem integrado** na stack padrão de monitoramento | **Manual:** precisa instalar o Helm Chart oficial do Loki e definir armazenamento (disco local no `kind` e Volumes/Spaces no DOKS). |
| **Coletor de Logs (Alloy ou Promtail)** | **Não vem integrado** | **Manual:** instalado como *DaemonSet* para ler os logs dos pods em cada nó e enviá-los ao Loki. |
| **Integração Loki ↔ Grafana** | **Manual** | Precisa parametrizar nos `values.yaml` do Grafana (ou via ConfigMap/UI) para adicionar a URL interna do Loki como *Data Source*. |

---

**Como funciona na prática para os seus ambientes**

1. **Métricas (Prometheus + Grafana):**
    - No Rancher, vá em **Apps → Charts** e instale o **Monitoring** (`rancher-monitoring`).
    - Ele já sobe o Prometheus Operator, Alertmanager e Grafana configurados. Para coletar métricas das suas aplicações (como RabbitMQ, Redis ou suas APIs), basta criar recursos do tipo `ServiceMonitor` ou `PodMonitor`.
2. **Logs (Loki + Coletor):**
    - Adicione o repositório Helm oficial do Grafana (`https://github.io`) no Rancher.
    - Instale o **Loki** e um agente coletor (**Grafana Alloy** ou **Promtail** — o Alloy é o sucessor oficial recomendado pela Grafana Labs).
    - Para não configurar manualmente na interface gráfica toda vez que recriar o cluster, passe um `values.yaml` no chart do Grafana (ou via ConfigMap com a label `grafana_datasource: "1"`) apontando para o serviço interno do Loki (ex.: `http://cluster.local`).

**Diferenças importantes entre `kind` e DOKS**

- **No `kind` (Desenvolvimento local):**
    - Use o modo `SingleBinary` do Loki com armazenamento em `filesystem` (disco efêmero ou PVC local padrão do `kind`).
    - Reduza limites de CPU/memória nos `values` para não travar sua máquina local, pois `rancher-monitoring` + Loki consomem bastante RAM por padrão.
- **No DOKS (DigitalOcean Kubernetes — Staging/Prod):**
    - **Storage:** Em produção, evite depender apenas de discos locais para logs. Configure o Loki para gravar chunks no **DigitalOcean Spaces** (compatível com S3) e índices/cache em **Block Storage (PVCs)** da DigitalOcean.
    - **Escalabilidade:** Considere o modo `SimpleScalable` do Loki no ambiente de produção para separar leitura e escrita sem perder logs em picos de tráfego.

Se quiser, posso montar para você:

Um exemplo enxuto de **`values.yaml` para o `kind`** (baixo consumo de RAM e auto-descoberta do Loki no Grafana)A configuração de **persistência com DigitalOcean Spaces (S3)** para o Loki no DOKSUm exemplo de **`ServiceMonitor`** para o Prometheus raspar métricas das suas aplicações

Qual dessas partes você quer ver primeiro?

Para persistir os logs do <u>[Loki](https://www.google.com/search?kgmid=%2Fg%2F11vcn86cr8&q=A+configura%C3%A7%C3%A3o+de+persist%C3%AAncia+com+DigitalOcean+Spaces+%28S3%29+para+o+Loki+no+DOKS+loki)</u> no **DigitalOcean Spaces** dentro do DOKS, você deve configurar o **bloco `loki.storage` no `values.yaml` do Helm Chart oficial do Loki** apontando para o endpoint regional do seu Space e usando o schema `v13` (`tsdb`). [[1](https://grafana.com/docs/loki/latest/operations/storage/schema/), [2](https://docs.digitalocean.com/products/kubernetes/how-to/use-spaces/)]

**1. Pré-requisitos na DigitalOcean**

- **Crie um Space (Bucket):** No painel da DigitalOcean, crie um Space na **mesma região** do seu cluster DOKS (ex.: `nyc3`, `sfo3`, `ams3`) para evitar custos de transferência e latência. Mantenha a listagem de arquivos como **Privada** (*Restrict File Listing*).
- **Gere as chaves de acesso:** Em **API → Spaces Keys**, crie um par de `Access Key` e `Secret Key`. [[1](https://www.digitalocean.com/community/developer-center/how-to-install-loki-stack-in-doks-cluster), [2](https://docs.digitalocean.com/products/kubernetes/how-to/use-spaces/), [3](https://docs.digitalocean.com/products/spaces/reference/aws-sdks/), [4](https://www.youtube.com/watch?v=FlgEgOsZsNc&t=9), [5](https://docs.digitalocean.com/products/spaces/how-to/enable-versioning/)]

---

**2. Exemplo de `values.yaml` (Chart `grafana/loki` 3.x+)**

Este modelo usa o modo `SingleBinary` (ideal para clusters pequenos/médios no DOKS) ou pode ser adaptado para `SimpleScalable` em produção de alto volume: [[1](https://grafana.com/docs/loki/latest/setup/install/helm/install-scalable/), [2](https://grafana.com/docs/loki/latest/setup/install/helm/reference/)]

**yaml**

```
deploymentMode: SingleBinaryloki:auth_enabled:falsecommonConfig:replication_factor:1# Schema recomendado pelo Loki 3.x (substitui o antigo boltdb-shipper)schemaConfig:configs:
      -from:"2024-04-01"store: tsdbobject_store: s3schema: v13index:prefix: index_period:24h# Configuração do DigitalOcean Spacesstorage:type: s3bucketNames:chunks: seu-bucket-loki-chunksruler: seu-bucket-loki-ruleradmin: seu-bucket-loki-admins3:# Use o endpoint regional SEM o nome do bucket na frenteendpoint:https://digitaloceanspaces.comregion: nyc3accessKeyId: SUA_SPACES_ACCESS_KEYsecretAccessKey: SUA_SPACES_SECRET_KEYs3ForcePathStyle:falseinsecure:false# Desativa o MinIO embutido (usado apenas para testes locais)minio:enabled:falsesingleBinary:replicas:1# PVC pequeno no DOKS apenas para WAL (Write-Ahead Log) e cache temporário antes de enviar ao Spacespersistence:enabled:truesize:10GistorageClass: do-block-storage
```

Use code with caution.

---

**3. Pontos de atenção importantes no DOKS**

- **Endpoint vs. Bucket:** No DigitalOcean Spaces, o `endpoint` deve ser apenas `https://<regiao>.digitaloceanspaces.com` (ex.: `https://digitaloceanspaces.com`). Nunca coloque o nome do bucket na URL do endpoint, pois o SDK S3 já o adiciona automaticamente. [[1](https://docs.digitalocean.com/products/spaces/reference/aws-sdks/)]
- **Mesmo bucket para tudo:** Você não precisa criar 3 Spaces separados. Pode repetir o **mesmo nome de bucket** nos campos `chunks`, `ruler` e `admin` — o Loki organiza tudo em pastas/prefixos internos diferentes.
- **Protegendo as credenciais (GitOps / Rancher):** Se você versiona esse `values.yaml` no Git, evite deixar `accessKeyId` e `secretAccessKey` em texto puro. Crie um `Secret` no Kubernetes e passe as variáveis de ambiente via `extraEnvFrom` ativando `config.expand-env=true` nos argumentos do Loki.[[1](https://github.com/grafana/loki/issues/8572), [2](https://github.com/grafana/loki/issues/12249)]
- **Retenção de logs (Economia):** O Loki não apaga objetos antigos no S3 sozinho sem configuração. Você pode ativar a retenção via **Compactor** no próprio Loki ou configurar uma **Lifecycle Rule**diretamente no painel do DigitalOcean Spaces para expirar arquivos após *X* dias (ex.: 30 dias). [[1](https://docs.digitalocean.com/products/spaces/how-to/configure-lifecycle-rules/)]

Para mais detalhes sobre a integração entre DOKS e Spaces, consulte a [**documentação oficial da DigitalOcean sobre Spaces no Kubernetes**](https://docs.digitalocean.com/products/kubernetes/how-to/use-spaces/). [[1](https://docs.digitalocean.com/products/kubernetes/how-to/use-spaces/)]

Se quiser continuar, posso te mostrar:

- Como injetar as **chaves do Spaces via Kubernetes Secret** no `values.yaml` (sem expor senhas no Git)
- Como configurar o **Grafana Alloy** (coletor de logs) para enviar os logs dos pods para esse Loki
- Como conectar automaticamente esse **Loki como Data Source no Grafana** do `rancher-monitoring`

**Copying...**

Para rodar no **kind** sem consumir muita RAM e já integrar automaticamente ao Grafana do `rancher-monitoring`, você deve **configurar o Loki em modo `SingleBinary` com `filesystem` local (desativando o MinIO e componentes distribuídos) e criar um `ConfigMap` com a label `grafana_datasource: "1"` para auto-descoberta**.

**1. `values-loki-kind.yaml` (Chart `grafana/loki`)**

Este arquivo desativa todos os caches pesados (Memcached/Redis), o MinIO e os microserviços extras, mantendo o consumo na faixa de **150 MB a 300 MB de RAM**:

**yaml**

```
deploymentMode: SingleBinaryloki:auth_enabled:falsecommonConfig:replication_factor:1schemaConfig:configs:
      -from:"2024-04-01"store: tsdbobject_store: filesystemschema: v13index:prefix: index_period:24hstorage:type: filesystem# Evita erros de limite em testes locaislimits_config:allow_structured_metadata:truevolume_enabled:truesingleBinary:replicas:1resources:requests:cpu:50mmemory:128Milimits:memory:384Mipersistence:enabled:truesize:2Gi# Usa a StorageClass padrão 'standard' do kind# Desativa componentes pesados para ambiente localminio:enabled:falsechunksCache:enabled:falseresultsCache:enabled:falsebackend:replicas:0read:replicas:0write:replicas:0ingester:replicas:0querier:replicas:0queryFrontend:replicas:0queryScheduler:replicas:0distributor:replicas:0compactor:replicas:0indexGateway:replicas:0bloomCompactor:replicas:0bloomGateway:replicas:0
```

Use code with caution.

---

**2. Auto-descoberta do Loki no Grafana (`rancher-monitoring`)**

O Grafana instalado pelo `rancher-monitoring` possui um *sidecar* que monitora `ConfigMaps` em todos os namespaces procurando pela label `grafana_datasource: "1"`.

Basta aplicar o manifesto abaixo (pode ser via **Rancher UI → Import YAML** ou `kubectl apply -f`) para o Loki aparecer automaticamente como fonte de dados no Grafana:

**yaml**

```
apiVersion: v1kind: ConfigMapmetadata:name: loki-grafana-datasourcenamespace: cattle-monitoring-system# Mesmo namespace do rancher-monitoringlabels:grafana_datasource:"1"data:loki-datasource.yaml:|-
    apiVersion: 1
    datasources:
      - name: Loki
        type: loki
        access: proxy
        # Ajuste 'loki' no meio da URL caso instale o Loki em outro namespace
        url: http://cluster.local
        isDefault: false
        editable: true
```

Use code with caution.

---

**3. Dica extra para economizar RAM no `rancher-monitoring` no `kind`**

Por padrão, a stack de monitoramento do Rancher sobe várias réplicas e retém métricas por 10 dias. Ao instalar o `rancher-monitoring` no `kind`, vale reduzir esses valores na aba de edição de YAML para economizar mais ~1 GB de RAM:

**yaml**

```
prometheus:prometheusSpec:retention:6hresources:requests:cpu:100mmemory:300Milimits:memory:800Mialertmanager:enabled:false# Desativa alertas se não precisar testar localmente
```

Use code with caution.

*(Nota: sem um coletor como o **Grafana Alloy** ou **Promtail** instalado no cluster, o Loki estará pronto e conectado ao Grafana, mas ainda não receberá os logs dos pods.)*

Se quiser fechar o ciclo completo, posso te passar:

O **`values.yaml` enxuto do Grafana Alloy** (coletor de logs) pronto para enviar os logs do `kind` e do DOKS para o LokiUm exemplo de **`ServiceMonitor`** para o Prometheus raspar métricas das suas aplicações

**Sim, funciona exatamente da mesma forma em produção no DOKS** — e, na verdade, essa é a abordagem recomendada pela própria documentação do Rancher e do Grafana para provisionar *Data Sources* de forma declarativa (Infrastructure as Code / GitOps).

O mecanismo é nativo do *sidecar* (`kiwigrid/k8s-sidecar`) que roda junto ao container do Grafana dentro da stack `rancher-monitoring`, independentemente de o cluster ser `kind`, DOKS, EKS ou RKE2.

**Como funciona e por que é bom para produção**

- **Auto-detecção em tempo real:** Assim que o `ConfigMap` com a label `grafana_datasource: "1"` é criado ou atualizado no namespace `cattle-monitoring-system`, o *sidecar* recarrega a configuração no Grafana automaticamente sem precisar reiniciar o pod.
- **Sobrevive a atualizações:** Como o datasource fica definido como código no cluster (e não clicado manualmente na interface web), ele não se perde se o pod do Grafana for recriado ou se o chart `rancher-monitoring` for atualizado.

**Dois ajustes recomendados para o ambiente de Produção (DOKS)**

Para deixar o mesmo `ConfigMap` mais seguro e adequado para staging/produção, vale fazer duas pequenas mudanças em relação ao exemplo do `kind`:

**yaml**

```
apiVersion: v1kind: ConfigMapmetadata:name: loki-grafana-datasourcenamespace: cattle-monitoring-systemlabels:grafana_datasource:"1"data:loki-datasource.yaml:|-
    apiVersion: 1
    datasources:
      - name: Loki
        type: loki
        access: proxy
        # Confirme se o nome do release e do namespace no DOKS correspondem à URL abaixo:
        url: http://cluster.local
        isDefault: false
        editable: false # <-- 1. Impede alterações manuais acidentais via UI em produção
        jsonData:
          maxLines: 1000 # <-- 2. Limita linhas por consulta para evitar travar o navegador/Loki em picos de log
```

Use code with caution.

**Checklist rápido para não falhar no DOKS**

- **URL do serviço:** O padrão `http://<nome-do-release>-gateway.<namespace>.svc.cluster.local`assume que você instalou o chart do Loki com o nome `loki` dentro do namespace `loki`. Se usar outro nome (ex.: `loki-prod`), ajuste a URL no `ConfigMap`.
- **Autenticação (se ativada):** Caso você mude `auth_enabled: true` no Loki em produção (para separar logs por *tenant* usando `X-Scope-OrgID`), será necessário adicionar o cabeçalho `httpHeaderName1: X-Scope-OrgID` em `jsonData` e o valor correspondente em `secureJsonData` (usando um `Secret` no lugar de `ConfigMap` com a mesma label `grafana_datasource: "1"`).

Quer que eu te mostre agora o **`values.yaml` do Grafana Alloy** (o coletor que lê os logs dos containers e entrega nesse Loki) configurado para funcionar tanto no `kind` quanto no DOKS?

Para coletar os logs de todos os pods e enviá-los ao Loki tanto no **kind** quanto no **DOKS**, você deve instalar o chart **`grafana/alloy` como um `DaemonSet`**, montando o diretório `/var/log/pods` dos nós e configurando um pipeline simples em *River* (a linguagem de configuração do Alloy) apontando para o gateway do Loki.

**1. `values-alloy.yaml` (Chart `grafana/alloy`)**

Este arquivo funciona de forma idêntica nos dois ambientes (assumindo que o Loki esteja instalado no namespace `loki` com release `loki`):

**yaml**

```
controller:# DaemonSet garante que 1 pod do Alloy rode em cada nó do cluster (kind ou DOKS)type: daemonset# Permite coletar logs inclusive de nós com taints (ex.: control-plane no kind ou nós dedicados)tolerations:
    -operator: Existsalloy:# Monta os logs dos containers diretamente do nómounts:varlog:truedockercontainers:false# Recursos enxutos (funciona bem no kind e escala leve no DOKS)resources:requests:cpu:50mmemory:128Milimits:memory:256MiconfigMap:create:truecontent:|-
      // 1. Descobre todos os pods rodando no cluster
      discovery.kubernetes "pods" {
        role = "pod"
      }

      // 2. Extrai metadados úteis (namespace, pod, container, app) como labels do Loki
      discovery.relabel "pod_logs" {
        targets = discovery.kubernetes.pods.targets

        rule {
          source_labels = ["__meta_kubernetes_namespace"]
          target_label  = "namespace"
        }
        rule {
          source_labels = ["__meta_kubernetes_pod_name"]
          target_label  = "pod"
        }
        rule {
          source_labels = ["__meta_kubernetes_pod_container_name"]
          target_label  = "container"
        }
        rule {
          source_labels = ["__meta_kubernetes_pod_label_app_kubernetes_io_name", "__meta_kubernetes_pod_label_app"]
          regex         = "^;*([^;]+)(;.*)?$"
          target_label  = "app"
        }
      }

      // 3. Lê os arquivos de log dos pods descobertos
      loki.source.kubernetes "pods" {
        targets    = discovery.relabel.pod_logs.output
        forward_to = [loki.write.default.receiver]
      }

      // 4. Envia os logs para o Loki
      loki.write "default" {
        endpoint {
          url = "http://cluster.local"
        }
      }# Desativa o coletor de configuração remota (desnecessário para uso padrão)configReloader:enabled:true
```

Use code with caution.

---

**2. Como instalar via Rancher (ou Helm CLI)**

1. Certifique-se de que o repositório Helm oficial da Grafana (`https://github.io`) esteja adicionado em **Apps → Repositories** no Rancher.
2. Instale o chart **`alloy`** no mesmo namespace do Loki (ex.: `loki`) colando o conteúdo acima no `values.yaml`.
3. **Verificação rápida:** Abra o Grafana (pelo menu *Monitoring → Grafana* no Rancher), vá em **Explore**, selecione o datasource **Loki** e rode a query `{namespace="default"}` (ou qualquer namespace da sua aplicação) para ver os logs chegando em tempo real.

---

**3. Ajuste opcional para Produção (DOKS)**

- **Filtrar ruído:** Em produção, se você não quiser enviar logs de namespaces do sistema (como `kube-system` ou `cattle-system`) para economizar espaço no DigitalOcean Spaces, basta adicionar uma regra de descarte dentro do bloco `discovery.relabel "pod_logs"`:
    
    **hcl**
    
    ```
    rule {
      source_labels = ["__meta_kubernetes_namespace"]
      regex         = "kube-system|cattle-.*"
      action        = "drop"
    }
    ```
    
    Use code with caution.
    

Agora que a parte de logs (Loki + Alloy + Grafana) está fechada, você gostaria de ver:

- Como injetar as **chaves do DigitalOcean Spaces via Secret** no Loki de produção (para não versionar senhas no `values.yaml`)
- Um exemplo de **`ServiceMonitor`** para o Prometheus raspar métricas das suas aplicações (APIs, RabbitMQ ou Redis)

**Copying...**