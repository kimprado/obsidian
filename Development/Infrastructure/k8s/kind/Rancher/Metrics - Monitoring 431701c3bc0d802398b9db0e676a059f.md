# Metrics - Monitoring

- Research

[https://share.google/aimode/tpaQimM1TxUoJXtZr](https://share.google/aimode/tpaQimM1TxUoJXtZr)

[https://share.google/aimode/mrnTVazqQbmyaKbap](https://share.google/aimode/mrnTVazqQbmyaKbap)

- rancher 2.16 como instalar o antigo pacote default monitoring do rancher (que já vinha grafana + prometheus integrados)?

No **Rancher 2.16**, o antigo pacote monolítico (`rancher-monitoring`) foi **descontinuado e desmembrado** (processo iniciado no Rancher 2.15). [[1](https://www.suse.com/blog/the-path-to-modern-observability-why-were-evolving-the-suse-rancher-observability-stack/), [2](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

Você não encontrará mais o aplicativo único que instalava tudo junto por padrão. Para ter exatamente a mesma experiência integrada (Grafana + Prometheus + Alertmanager + painéis nativos na interface do Rancher), agora é necessário instalar **dois pacotes em sequência**: [[1](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

**1. Por que mudou?**

A SUSE/Rancher aposentou o antigo `rancher-monitoring` porque ele empacotava forks customizados e pesados, atrasando correções de segurança. O novo modelo separa a coleta de dados da visualização: [[1](https://www.suse.com/blog/the-path-to-modern-observability-why-were-evolving-the-suse-rancher-observability-stack/), [2](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

**`kube-prometheus-stack` (Upstream):** Fornece o motor puro (Prometheus Operator, Prometheus, Alertmanager, Grafana e exporters).

- **`kube-prometheus-stack` (Upstream):** Fornece o motor puro (Prometheus Operator, Prometheus, Alertmanager, Grafana e exporters).

**`rancher-monitoring-dashboards`:** Adiciona os dashboards pré-configurados do Rancher e os proxies que fazem os botões do Grafana/Prometheus aparecerem integrados no menu da UI do Rancher. [[1](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

- **`rancher-monitoring-dashboards`:** Adiciona os dashboards pré-configurados do Rancher e os proxies que fazem os botões do Grafana/Prometheus aparecerem integrados no menu da UI do Rancher. [[1](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

---

**2. Como instalar no Rancher 2.16 (Passo a passo)**

**Passo 1: Instalar a stack base (`kube-prometheus-stack`)**

No painel do Rancher, selecione o cluster desejado.

- No painel do Rancher, selecione o cluster desejado.

No menu lateral esquerdo, vá em **Apps** > **Repositories** e certifique-se de que o repositório oficial `prometheus-community` (`https://github.io`) está adicionado (caso não esteja, crie-o como *http(s) URL*).

- No menu lateral esquerdo, vá em **Apps** > **Repositories** e certifique-se de que o repositório oficial `prometheus-community` (`https://github.io`) está adicionado (caso não esteja, crie-o como *http(s) URL*).

Vá em **Apps** > **Charts**, busque por **`kube-prometheus-stack`** e clique em **Install**.

- Vá em **Apps** > **Charts**, busque por **`kube-prometheus-stack`** e clique em **Install**.

**Atenção ao Namespace:** Instale-o preferencialmente no namespace **`cattle-monitoring-system`** (crie-o se não existir), pois a integração de UI do Rancher espera os serviços nesse local por padrão.

- **Atenção ao Namespace:** Instale-o preferencialmente no namespace **`cattle-monitoring-system`** (crie-o se não existir), pois a integração de UI do Rancher espera os serviços nesse local por padrão.

Configure o armazenamento persistente (StorageClass) para o Prometheus e Grafana se for ambiente de produção, e conclua a instalação.

- Configure o armazenamento persistente (StorageClass) para o Prometheus e Grafana se for ambiente de produção, e conclua a instalação.

**Passo 2: Instalar a integração e dashboards (`rancher-monitoring-dashboards`)**

Ainda em **Apps** > **Charts** no mesmo cluster, filtre pelos repositórios do Rancher (`Rancher Charts`).

- Ainda em **Apps** > **Charts** no mesmo cluster, filtre pelos repositórios do Rancher (`Rancher Charts`).

Busque por **`rancher-monitoring-dashboards`** e clique em **Install**.

- Busque por **`rancher-monitoring-dashboards`** e clique em **Install**.

Selecione o **mesmo namespace** onde você instalou o passo anterior (`cattle-monitoring-system`).

- Selecione o **mesmo namespace** onde você instalou o passo anterior (`cattle-monitoring-system`).

Nas opções de configuração (Values), verifique se os nomes dos serviços do Prometheus e do Grafana apontam corretamente para os criados pelo `kube-prometheus-stack` (geralmente o chart já detecta o padrão).

- Nas opções de configuração (Values), verifique se os nomes dos serviços do Prometheus e do Grafana apontam corretamente para os criados pelo `kube-prometheus-stack` (geralmente o chart já detecta o padrão).

Conclua a instalação. [[1](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

- Conclua a instalação. [[1](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

---

**3. Como verificar se funcionou**

Aguarde todos os pods ficarem `Running` no namespace `cattle-monitoring-system` (`kubectl get pods -n cattle-monitoring-system`).

- Aguarde todos os pods ficarem `Running` no namespace `cattle-monitoring-system` (`kubectl get pods -n cattle-monitoring-system`).

Recarregue a página do cluster no Rancher: a aba **Monitoring** voltará a aparecer no menu lateral esquerdo com os atalhos diretos para abrir o **Grafana**, **Prometheus** e **Alertmanager** já autenticados via proxy do Rancher. [[1](https://oneuptime.com/blog/post/2026-03-19-rancher-enable-monitoring/view), [2](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

- Recarregue a página do cluster no Rancher: a aba **Monitoring** voltará a aparecer no menu lateral esquerdo com os atalhos diretos para abrir o **Grafana**, **Prometheus** e **Alertmanager** já autenticados via proxy do Rancher. [[1](https://oneuptime.com/blog/post/2026-03-19-rancher-enable-monitoring/view), [2](https://planfold.io/en/blog/rancher-monitoring-dashboard)]

*(Nota: Caso você realmente precise do chart legado `rancher-monitoring` antigo, ele só pode ser forçado adicionando manualmente o repositório Git do `rancher/charts` apontando para uma branch antiga como `release-v2.14`, mas isso não é suportado no 2.16 e pode quebrar a interface do cluster).*

Se quiser ajuda para ajustar a configuração, me informe:

- Qual **distribuição Kubernetes** você está usando (RKE2, K3s, EKS, AKS, etc.)
- Se você precisa configurar **persistência de dados (StorageClass)**

Posso te passar o trecho exato do `values.yaml` para aplicar na instalação.

- Como eu faço o passo 5 (1. Configure o armazenamento persistente (StorageClass) para o Prometheus e Grafana se for ambiente de produção, e conclua a instalação.)? Marco a opção Customize helm options before install?

**Sim, você deve marcar exatamente a opção "Customize Helm options before install"** antes de avançar na tela de instalação do `kube-prometheus-stack`.

Ao marcar essa caixa e clicar em **Next**, o Rancher abrirá uma tela com um editor de código YAML (o `values.yaml`). O `kube-prometheus-stack` geralmente não traz opções visuais (formulários) na interface do Rancher para armazenamento, então a configuração é feita editando esse YAML diretamente.

---

**Como configurar o YAML na tela de instalação**

1. **Verifique o nome da sua StorageClass:**Antes de tudo, saiba o nome exato da sua StorageClass (você pode ver isso no menu esquerdo em **Storage** > **StorageClasses**, por exemplo: `longhorn`, `local-path`, `nfs-client`, `gp3`, etc.).
2. **Edite o YAML na aba de valores:**Na tela que abrir após clicar em *Next*, procure ou adicione os blocos de `storageSpec` (para o Prometheus) e `persistence` (para o Grafana) dentro da estrutura do YAML:

**yaml**

```yaml
grafana:
  persistence:
    enabled: true
    type: pvc
    storageClassName: "NOME_DA_SUA_STORAGECLASS"
    accessModes:
      - ReadWriteOnce
    size: 10Gi

prometheus:
  prometheusSpec:
    retention: 15d # Tempo que os dados ficam salvos (opcional, padrão é 10d)
    storageSpec:
      volumeClaimTemplate:
        spec:
          storageClassName: "NOME_DA_SUA_STORAGECLASS"
          accessModes: ["ReadWriteOnce"]
          resources:
            requests:
              storage: 50Gi

```

Use o código com cuidado.

*(Dica: Substitua `"NOME_DA_SUA_STORAGECLASS"` pelo nome real do seu ambiente e ajuste os tamanhos `10Gi` e `50Gi` conforme o espaço disponível no seu disco).*

1. **Finalize:**Após colar/ajustar esses parâmetros no YAML, clique em **Install** no canto inferior direito.

---

**Como validar se o armazenamento foi criado**

Após a instalação terminar, vá no menu lateral esquerdo em **Storage** > **PersistentVolumeClaims** (filtrando pelo namespace `cattle-monitoring-system`). Você deverá ver dois PVCs (um do Prometheus e um do Grafana) com o status **`Bound`** em verde.

Se quiser confirmar o comportamento do disco no seu cluster, me diga:

- Qual **StorageClass** você está utilizando (ex: Longhorn, NFS, local-path, nuvem)
- Quantos **nós (nodes)** seu cluster possui

Posso te ajudar a dimensionar o **tamanho ideal do disco** e a **retenção** para não lotar seu servidor.