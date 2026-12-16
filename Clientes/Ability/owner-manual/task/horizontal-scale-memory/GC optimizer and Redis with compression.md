
- Research 

https://share.google/aimode/zhR2qOMMGkb9D7zKL
https://share.google/aimode/UU8jFtxOS4TAIMKqL
https://share.google/aimode/KOj1wXNx7a9Cw1rwq
https://share.google/aimode/8awokUYEo2I1ZK6dL
https://share.google/aimode/FOw5V6HpLUwH7faUm
https://share.google/aimode/wGRL5zOLt7r1CbDJt
https://share.google/aimode/vFcnCCwyf1k6TkSvr
https://share.google/aimode/TpIWW1nmtpUi6QfFQ
https://share.google/aimode/bSrhKFRWzi182YHT5
https://share.google/aimode/0wAe2HWrrxHQ3ToiC



- redis tem limite de tamanho dos valores de uma chave? tenho que add objetos go no redis . acho que i tipo de chave mais comum ja vai atender poi viu colocar o id na composicao do nome da chave. e isso é outra preocupacao, limite do tamanho dos nimes das chaves. os ids sao grandes uns 30-40 caracteres, sendo ids das planilhas google spreadsheets armazenadas no google drive

**Sim, o limite máximo do** [Redis](https://redis.io/) **é de 512 MB tanto para o nome da chave quanto para o valor armazenado (do tipo String).**

Portanto, usar IDs de 30 a 40 caracteres do Google Drive/Sheets na composição da chave e serializar suas structs Go (como JSON ou MessagePack) não chega nem perto de atingir o limite técnico do banco.

O que você precisa observar na prática

Embora o limite rígido de 512 MB não seja um problema para o seu caso, o desempenho e o consumo de memória exigem atenção:

- **Nomes de chaves (30–40 caracteres):** Esse tamanho é totalmente normal e seguro. Como você vai embutir o ID na chave (ex: `spreadsheets:config:1BxiMVs0XRA5nFMdKvBdBZjgmUUqptlbs74OgvE2upms`), o custo extra em RAM por chave será de apenas alguns bytes, algo irrelevante a menos que você armazene dezenas de milhões de registros.

- **Valores grandes e latência:** Como o Redis processa comandos em uma _single-thread_ principal, gravar ou ler valores muito grandes (acima de 100 KB ou alguns megabytes) pode travar brevemente outras operações enquanto os dados trafegam pela rede.

- **Tipo String vs. Hash para structs Go:**
    - **String (JSON/bytes):** É a abordagem mais comum e simples. Você serializa a struct inteira (`json.Marshal`), grava com `SET` e recupera com `GET`. Ideal se você sempre lê e escreve o objeto completo.
    - **Hash (`HSET`/`HGET`):** Útil se o seu objeto Go for grande e você precisar ler ou atualizar apenas um campo específico sem trafegar o objeto inteiro pela rede.

Exemplo de estruturação em Go

Para armazenar o objeto completo como String (JSON), o padrão mais direto é:

go

```go
type SpreadsheetConfig struct {
	ID    string `json:"id"`
	Title string `json:"title"`
	Owner string `json:"owner"`
}

// Composição da chave: ~65 caracteres (totalmente seguro)
key := fmt.Sprintf("spreadsheets:config:%s", config.ID)

// Serialização da struct Go
payload, err := json.Marshal(config)
if err != nil {
	return err
}

// Gravação no Redis (ex: usando Redigo)
_, err = conn.Do("SET", key, payload)
```

Use code with caution.

Se quiser otimizar essa implementação, me informe:

- O **tamanho estimado** de cada objeto serializado (alguns KBs ou vários MBs)
- Se você precisa **atualizar campos isolados** ou sempre substitui o objeto inteiro

Com isso, posso indicar se vale a pena usar compressão (como Gzip/Snappy) ou mudar para estruturas de Hash.


- sempre substitui o objeto inteiro. Os objetos json formatados pra humanos giram em torno de 1MB. São cerca de 350 hoje em dia e no Go eles mantém o servidor reportando cerca de 4.5 GB do pod do k8s

**Para o seu cenário, o tipo String é o ideal, mas você deve minificar e comprimir o JSON em Go antes de gravá-lo no** [Redis](https://redis.io/)**.**

Como você sempre substitui o objeto inteiro, o comando `SET` continua sendo a melhor escolha. Porém, objetos de 1 MB geram um tráfego de rede significativo e podem causar pequenos engasgos na _thread_principal do Redis.

1. O impacto no Redis e na Rede

Com 350 objetos de ~1 MB cada, o consumo total no [Redis](https://redis.io/) será de apenas **~350 MB de RAM**, o que é muito baixo e cabe facilmente em qualquer instância básica. O gargalo real será a **rede e o tempo de serialização**, pois trafegar 1 MB por requisição a cada leitura ou escrita consome banda e bloqueia o Redis por alguns milissegundos.

2. Otimizações recomendadas em Go

Para reduzir a latência e o uso de memória tanto no Redis quanto no seu pod Kubernetes (que atualmente está em 4,5 GB por manter essas estruturas na heap do Go):

- **Remova a formatação humana:** Use `json.Marshal` (compacto) em vez de `json.MarshalIndent`. Só a remoção de espaços e quebras de linha costuma reduzir o JSON em 20% a 30%.
- **Comprima os dados antes do `SET`:** JSONs de planilhas têm muitas chaves e textos repetitivos. Usar compressão **Snappy** (biblioteca `https://github.com`) ou **Zstandard/Zstd** (`https://github.com`) na aplicação Go reduz um payload de 1 MB para cerca de **100 KB a 150 KB** com custo de CPU quase zero.
- **Alívio no Pod K8s:** Ao tirar esses 350 objetos da memória do Go e movê-los para o Redis sob demanda, o consumo de RAM do seu pod deve cair drasticamente (de 4,5 GB para algumas dezenas ou centenas de megabytes), reduzindo também o trabalho do Garbage Collector (GC) do Go.

Exemplo de fluxo otimizado (Go + Redigo + Snappy)

O [Redis](https://pt.wikipedia.org/wiki/Redis) armazena bytes binários de forma nativa no tipo String, então você pode salvar o resultado comprimido diretamente:

go

```go
package cache

import (
	"encoding/json"
	"fmt"

	"https://github.com"
	"https://github.com"
)

func SaveConfig(conn redis.Conn, id string, cfg SpreadsheetConfig) error {
	key := fmt.Sprintf("spreadsheets:config:%s", id)

	// 1. Serializa sem indentação (compacto)
	rawJSON, err := json.Marshal(cfg)
	if err != nil {
		return err
	}

	// 2. Comprime os bytes (reduz ~1MB para ~120KB com baixíssima latência)
	compressed := snappy.Encode(nil, rawJSON)

	// 3. Salva no Redis (aceita []byte diretamente)
	_, err = conn.Do("SET", key, compressed)
	return err
}

func GetConfig(conn redis.Conn, id string) (SpreadsheetConfig, error) {
	var cfg SpreadsheetConfig
	key := fmt.Sprintf("spreadsheets:config:%s", id)

	// 1. Busca os bytes comprimidos
	compressed, err := redis.Bytes(conn.Do("GET", key))
	if err != nil {
		return cfg, err
	}

	// 2. Descomprime
	rawJSON, err := snappy.Decode(nil, compressed)
	if err != nil {
		return cfg, err
	}

	// 3. Deserializa para a struct Go
	err = json.Unmarshal(rawJSON, &cfg)
	return cfg, err
}
```

Use code with caution.

Se quiser ajustar ainda mais a performance desse fluxo, me informe:

- A **frequência de leitura** desses objetos (quantas requisições por segundo)
- Se os dados têm **prazo de validade (TTL)** ou se ficam salvos indefinidamente

Com isso, posso sugerir estratégias de expiração ou cache híbrido em memória para evitar chamadas repetidas ao Redis.


- Por que quando esses objetos estao na heap do Go em forma de structs eles ocupam tanta memória? Os 700 mb formatados foram uns 5gb em produção.

==**Essa explosão de memória (de ~700 MB em JSON para ~5 GB na RAM) acontece principalmente pelo overhead estrutural dos tipos de dados do Go (strings, slices e mapas) somado ao funcionamento do Garbage Collector (GC) e do alocador de memória.**==

Quando um texto JSON é convertido em structs Go na _heap_, os dados deixam de ser uma sequência contínua de bytes e passam a ser milhares de pequenos objetos espalhados pela memória.

1. O custo oculto das estruturas em Go

Em um arquivo JSON de 1 MB de uma planilha, quase todo o espaço é texto puro. Na memória do Go, cada pequeno dado ganha "metadados" de controle (em sistemas 64-bit):

- **Headers de String e Slice:** Cada `string` na struct não guarda apenas o texto; ela ocupa **16 bytes**extras para um ponteiro e o tamanho. Cada `slice` ocupa **24 bytes** extras (ponteiro, tamanho e capacidade). Em planilhas com dezenas de milhares de células, só os _headers_ das strings e slices já multiplicam o tamanho original por 3x ou 4x.
- **Capacidade ociosa de Slices:** Quando o `json.Unmarshal` lê arrays dinâmicos (como linhas e colunas), o Go vai dobrando a capacidade interna dos slices (`append`) conforme cresce. Isso deixa muita memória alocada e vazia no final de cada slice.
- **Mapas e Interfaces (`map[string]any`):** Se alguma parte da struct usa mapas ou `interface{}` / `any`, o custo dispara. Um `map` em Go aloca _buckets_ internos com bastante espaço livre para evitar colisões, além de exigir _boxing_ (alocação extra na heap) para cada valor primitivo.
- **Ponteiros e Alinhamento (_Memory Padding_):** Campos em structs são alinhados em blocos de 8 bytes. Uma struct mal ordenada ou cheia de ponteiros (`*string`, `*int`) desperdiça bytes preciosos em cada instância e obriga o GC a rastrear milhões de referências.

2. O efeito do Garbage Collector (GOGC)

O Go troca uso de RAM por velocidade de CPU. Por padrão (`GOGC=100`), o Garbage Collector só roda quando o tamanho da _heap_ **dobra** em relação à última coleta.

- Se os seus 350 objetos reais ocupam cerca de **2,2 GB** na heap, o Go deixa a memória crescer até **4,4 GB** antes de limpar o lixo gerado durante o `json.Unmarshal` e as atualizações anteriores.
- Além disso, o runtime do Go nem sempre devolve imediatamente ao sistema operacional (Linux/K8s) as páginas de memória que já foram limpas, mantendo o consumo reportado pelo pod lá no alto (RSS).

Como mitigar isso (além de mover para o Redis)

Se em algum momento você ainda precisar carregar ou processar essas planilhas no Go:

- **Defina `GOMEMLIMIT`:** A partir do Go 1.19, configurar a variável de ambiente `GOMEMLIMIT` (ex: `GOMEMLIMIT=1500MiB` em um pod de 2 GB) força o GC a trabalhar de forma mais agressiva antes de estourar o limite do Kubernetes (OOMKilled).
- **Use structs tipadas:** Evite `map[string]any` a todo custo para dados repetitivos como células de planilha.
- **Interning de strings:** Em planilhas, valores e chaves se repetem muito. Reutilizar ponteiros de strings idênticas evita alocar a mesma palavra milhares de vezes.

Se quiser investigar exatamente onde está o maior consumo no seu código atual, me diga:

- Se a struct usa **tipos fixos** ou **`map[string]any` / `interface{}`**
- Qual **versão do Go** está rodando nesse pod

Posso te mostrar como usar o **pprof** rapidamente para enxergar o mapa exato da heap ou ajustar o `GOMEMLIMIT`.



- Já uso pouco any/interface.
Estou no doks 1.37 e go1.27.3. Eu preciso sim trazer essa struct pra memória e fazer consultas sobre ela. Mas como estou refatorando a app pra usar redis e distribuir essas planilhas num conjunto de 20 “workers” não posso investir tempo em investigar com pprof. Acho que trabalhar com a parametrização das env vara pode trazer resultado  ais efetivo. Também estamos com projeto e data marcada pra iniciar a migração pra banco de dados o que deve aliviar o problema em processar muita coisa de uma vez em memória. Atualmente temos 2 nodes de 8gb totalizando 16gb. Mas a API é single instance e fica em 1 node só o pod.

Para o seu cenário de transição (DOKS 1.37, Go 1.27.3, node de 8 GB e migração para 20 workers + Redis), **configurar `GOMEMLIMIT` e `GOGC` via variáveis de ambiente no** [Kubernetes](https://kubernetes.io/) **é a solução mais rápida, segura e sem alteração de código.**

Como você vai trazer a planilha para a memória apenas sob demanda (via Redis) e distribuir a carga entre 20 workers, o risco imediato é o _spike_ de memória quando múltiplos workers deserializarem objetos de ~1 MB simultaneamente.

1. Ajuste das Env Vars no Deployment (K8s)

No seu manifesto do Kubernetes, adicione `GOMEMLIMIT` e ajuste o `GOGC` para impedir que o runtime do Go deixe a heap crescer até estourar os 8 GB do node (evitando `OOMKilled`):

yaml

```yaml
env:
  # Define o teto suave de memória do Go (deixe ~20% a 25% de folga para o SO, kubelet e outros pods no node de 8GB)
  - name: GOMEMLIMIT
    value: "4500MiB"
  # Reduz a agressividade de crescimento da heap antes do GC rodar (padrão é 100)
  - name: GOGC
    value: "50"
```

Use code with caution.

- **Por que `GOMEMLIMIT` funciona bem aqui:** Quando os 20 workers estiverem lendo e consultando planilhas ao mesmo tempo, o runtime do Go vai acelerar o Garbage Collector automaticamente assim que a memória se aproximar de `4500MiB`, limpando os objetos temporários do `json.Unmarshal` das requisições já finalizadas.
- **Por que `GOGC=50` ajuda:** Faz com que o GC rode quando a heap crescer 50% (em vez de 100%), evitando acúmulo excessivo de lixo entre requisições sem penalizar tanto a CPU.

2. Defina `resources.limits` no Pod

Para garantir que a sua API _single-instance_ não derrube o node inteiro de 8 GB (onde também rodam componentes críticos do sistema do DOKS) e para que o `GOMEMLIMIT` seja respeitado:

yaml

```yaml
resources:
  requests:
    memory: "2Gi"
    cpu: "1000m"
  limits:
    memory: "5500MiB" # Sempre acima do GOMEMLIMIT (~1GiB de margem para stacks e overhead nativo)
```

Use code with caution.

3. Dica rápida para os 20 Workers + Redis

Como cada planilha tem ~1 MB em JSON (e vira alguns MBs na heap ao ser deserializada), se todos os 20 workers pegarem planilhas diferentes ao mesmo tempo, o pico de memória será apenas daquelas 20 planilhas ativas (~100 MB a 200 MB de heap), e não mais das 350 planilhas presas em memória.

- **Limite a concorrência com um semáforo:** Se você usa goroutines para os 20 workers, garanta que seja um _worker pool_ fixo (ex: canal com buffer de 20). Assim, mesmo que cheguem 100 requisições simultâneas, apenas 20 planilhas são trazidas do Redis para a RAM por vez.
- **Evite reter referências:** Garanta que a variável da struct da planilha morra no escopo da função do worker assim que a consulta terminar, permitindo que o `GOMEMLIMIT` recicle aquela memória imediatamente.

Se quiser ajustar os números exatos do manifesto, me informe:

- Quanto de RAM os **outros pods** estão consumindo nesse mesmo node de 8 GB
- Quantas **vCPUs** cada node possui (para calibrar a pressão de CPU do `GOGC`)


- Até o ponto 2 você mandou muito bem, mas no ponto 3 Dica rápida para os 20 Workers + Redis, errou pois eu não fui claro anteriormente, eu pretendo rodar esses workers em processos diferentes cada 1 em suas próprias configs de deployment/service etc e vão ficar sob um proxy reverso do traefik que você já me ajudou a montar antes em outro chat.


Entendido perfeitamente! Como cada um dos **20 workers será um processo isolado** (seu próprio pod/deployment) atrás do **Traefik** nos seus **2 nodes de 8 GB (16 GB totais)** no DOKS, o dimensionamento da memória muda completamente.

Nesse modelo distribuído, você tem uma vantagem enorme: o isolamento de falhas e de memória por processo. Por outro lado, precisa dividir os recursos dos nodes entre os 20 pods + sistema + Traefik + Redis.

1. Novo cálculo de memória por Worker (2 nodes de 8 GB)

Em um node de 8 GB no DigitalOcean Kubernetes, cerca de **1,2 GB a 1,5 GB** ficam reservados para o sistema operacional, `kubelet`, Cilium e componentes do DOKS, sobrando cerca de **6,5 GB utilizáveis por node** (~13 GB no total).

Como o Kubernetes vai distribuir os 20 pods entre os 2 nodes (~10 workers por node), cada pod de worker terá em média **500 MiB a 600 MiB** disponíveis se todos estiverem ativos simultaneamente.

A configuração recomendada de `env` e `resources` para **cada Deployment de worker** é:

yaml

```yaml
env:
  # Teto suave por processo: evita que 1 worker estoure o pod ao deserializar planilhas
  - name: GOMEMLIMIT
    value: "400MiB"
  # Mantém o GC ágil em containers pequenos
  - name: GOGC
    value: "50"

resources:
  requests:
    memory: "256Mi"
    cpu: "100m"
  limits:
    memory: "512Mi" # ~112MiB de margem acima do GOMEMLIMIT para evitar OOMKilled
```

Use code with caution.

2. O impacto positivo dessa arquitetura

- **Fim do problema dos 5 GB:** Como cada worker busca no Redis apenas a planilha da requisição atual e a descarta logo após a consulta, cada pod vai operar confortavelmente usando entre **80 MiB e 250 MiB** de RAM.
- **Resiliência:** Se por algum motivo uma planilha gigante causar um pico de memória em 1 worker e o K8s reiniciá-lo (`OOMKilled`), os outros 19 workers continuam operando normalmente sob o Traefik sem derrubar a API inteira.
- **Cuidado com o `GOMAXPROCS`:** Em pods com `cpu` baixo (como `100m` a `500m`), o runtime do Go enxerga as vCPUs do _node_ inteiro e cria mais threads do que o necessário. Vale adicionar a env var `GOMAXPROCS=1`(ou `2`) nos workers para evitar contenção de CPU e troca de contexto excessiva no container.

3. Atenção ao roteamento no Traefik

Como você tem 20 deployments/services distintos (ex: `worker-01` a `worker-20`, ou um particionamento por faixa/cliente/planilha):

- Se o roteamento for **baseado no ID da planilha** (ex: hash ou prefixo via header/path no Traefik), você ainda ganha afinidade de cache caso decida manter a última planilha consultada em memória por alguns segundos naquele worker específico.
- Se for **round-robin** (um único Service apontando para os 20 pods via label comum, ou Weighted Round Robin no Traefik), qualquer worker atende qualquer planilha buscando direto do Redis — o que é ainda mais simples de gerenciar no K8s (basta um `Deployment` com `replicas: 20` se o código dos workers for idêntico).

Para afinar essa topologia antes da migração para o banco de dados, me diga:

- Os 20 workers executam o **mesmo binário/código** (podendo ser um único Deployment com 20 réplicas) ou têm **responsabilidades diferentes**?
- O **Redis** está rodando dentro desse mesmo cluster DOKS ou em um **Managed Database** externo?

- 20 réplicas idênticas mas com afinidade por header ex: x-sheets-id e que o traefik roteia pro service correto. Gostaria de explorar mais o armazenamento em um cache temporário em memória com tempo de vida de 11 min e no máximo 15 entradas(cálculo atual de 350/20(workers)). Eu estou construindo um proxy na API atual pra calcular a distribuição e aplicar o x-sheets-id e delegar maior parte das requests pro traefik a proxy

**Essa arquitetura de roteamento consistente (Consistent Hashing/Sharding) combinada com um cache LRU em memória de 15 entradas e TTL de 11 minutos é excelente.** Ela elimina o custo de rede e deserialização (`json.Unmarshal`) repetido no Redis, mantendo a RAM sob controle estrito.

Como o seu proxy vai garantir que o mesmo `x-sheets-id` caia sempre no mesmo worker (afinidade), cada pod gerencia apenas ~17 planilhas (`350 / 20`). Limitar o cache em memória a **15 itens** garante um teto previsível de RAM por container.

1. Cálculo de Memória com o Cache em RAM

Usando a proporção observada anteriormente (700 MB em JSON virando ~5 GB na heap, ou seja, um fator de expansão de **~7x**):

- **1 planilha de 1 MB** na heap ocupa cerca de **7 MB a 10 MB**.
- **15 planilhas simultâneas** no cache ocupam entre **105 MB e 150 MB** de heap fixa por worker.
- Somando o runtime do Go e as requisições em andamento, cada worker vai estabilizar por volta de **220 MiB a 300 MiB** — encaixando com folga no `GOMEMLIMIT=400MiB` e `limits.memory=512Mi` definidos antes.

2. Implementação do Cache LRU + TTL em Go

Para não reinventar a roda com controle de concorrência (`sync.RWMutex`) e limpeza de itens expirados, recomendo usar a biblioteca padrão de mercado da HashiCorp (`https://github.com`), que já suporta **limite máximo de itens (LRU)** e **TTL** nativamente de forma _thread-safe_:

go

```Go
package cache

import (
	"time"

	"https://github.com"
)

// SpreadsheetCache encapsula o cache em memória do worker
type SpreadsheetCache struct {
	lru *expirable.LRU[string, *SpreadsheetConfig]
}

func NewSpreadsheetCache() *SpreadsheetCache {
	// Máximo de 15 planilhas na RAM, com TTL de 11 minutos
	c := expirable.NewLRU[string, *SpreadsheetConfig](15, nil, 11*time.Minute)
	return &SpreadsheetCache{lru: c}
}

func (sc *SpreadsheetCache) Get(sheetID string) (*SpreadsheetConfig, bool) {
	return sc.lru.Get(sheetID)
}

func (sc *SpreadsheetCache) Set(sheetID string, cfg *SpreadsheetConfig) {
	sc.lru.Add(sheetID, cfg)
}

func (sc *SpreadsheetCache) Invalidate(sheetID string) {
	sc.lru.Remove(sheetID)
}
```

Use code with caution.

3. Como fica o fluxo no Worker (Cache Aside)

4. **Leitura (`GET`):** O worker verifica o `SpreadsheetCache` pelo `x-sheets-id`.
    - **Cache Hit:** Retorna a struct direto da RAM em nanossegundos (zero acesso ao Redis, zero `Unmarshal`).
    - **Cache Miss:** Busca os bytes comprimidos no Redis, descomprime, faz `json.Unmarshal`, salva no cache LRU por 11 minutos e responde.
5. **Escrita/Atualização (`POST`/`PUT`):** Como o proxy garante que a escrita daquela planilha também vai para o mesmo worker via `x-sheets-id`:
    - O worker atualiza o Redis (`SET`).
    - Atualiza imediatamente o item no cache local (`sc.Set(sheetID, novaStruct)`), mantendo o dado fresco sem precisar esperar os 11 minutos expirarem.

6. Ponto de atenção no Proxy (Distribuição)

Para calcular qual dos 20 workers (`1` a `20`) deve receber cada planilha no seu proxy em Go de forma uniforme e determinística, use um hash rápido como **FNV-1a** (da biblioteca padrão `hash/fnv`):

go

```Go
func getWorkerIndex(sheetID string, totalWorkers uint32) uint32 {
	h := fnv.New32a()
	h.Write([]byte(sheetID))
	// Retorna um número determinístico de 1 a 20
	return (h.Sum32() % totalWorkers) + 1
}
```

Use code with caution.

Assim, você injeta o resultado no header (ex: `X-Worker-ID: 07` ou mantém o `x-sheets-id` mapeado) para o Traefik despachar direto para o `Service` correspondente.

Se quiser refinar algum detalhe dessa etapa, me informe:

- Como você pretende **invalidar o cache** caso uma planilha seja atualizada fora do fluxo normal desse worker (ex: webhook ou processo em background)
- Se o seu proxy atual vai usar **Rendezvous Hashing** ou **módulo simples (`% 20`)** para lidar com eventuais mudanças no número de réplicas

Posso te ajudar a estruturar a invalidação via **Redis Pub/Sub** ou ajustar a lógica de roteamento.


- Essa função não faria com que a qtd de workers ficasse com quantidade desbalanceada? Talvez uns com 11 e outros com 25 ids ?
func getWorkerIndex(sheetID string, totalWorkers uint32) uint32 {
	h := fnv.New32a()


==**Sim, matematicamente você está certo: com 350 chaves aleatórias distribuídas em 20 baldes via hash (`% 20`), a variação estatística natural (distribuição binomial) faz com que a média seja 17,5, mas alguns workers recebam cerca de 10–12 IDs e outros cheguem a 24–26 IDs.**==

No entanto, isso **não é um problema** para a sua arquitetura por dois motivos:

1. **O limite rígido do cache LRU protege a RAM:** Como cada worker tem um teto máximo de **15 entradas** (`expirable.NewLRU(15, ...)`), mesmo que um worker receba 25 IDs diferentes ao longo do dia, ele nunca vai manter mais do que os **15 mais recentes/ativos** na memória ao mesmo tempo.
2. **Os outros 10 IDs ficam no Redis:** Se o worker precisar acessar o 16º ID, o LRU descarta o menos usado recentemente e busca o novo no Redis. O máximo que acontece nos workers com 25 IDs é uma taxa de _cache miss_ um pouco maior (e mesmo assim, apenas se todas as 25 planilhas forem acessadas dentro da mesma janela de 11 minutos).

E se você quiser balanceamento exato (17 ou 18 IDs por worker)?

Como o seu proxy já conhece o Redis e a lista de planilhas é pequena (~350), você pode usar um **mapeamento dinâmico no Redis** em vez de um cálculo matemático cego:

- **Como funciona:** Quando o proxy recebe um `sheetID` que ainda não tem dono, ele verifica no Redis (`HGET sheets:routing <sheetID>`). Se não existir, ele atribui ao worker que atualmente tem menos planilhas registradas (usando um `Sorted Set` de contagem por worker) e salva o vínculo no Redis (`HSETNX`).
- **Vantagem:** Garante distribuição perfeitamente uniforme (**17 ou 18 planilhas exatas por worker**), independente de sorte estatística.
- **Desvantagem:** Adiciona uma leitura rápida no Redis (ou cache local no próprio proxy) antes de rotear para o Traefik.

Qual escolher?

Para a sua fase atual (antes da migração para o banco de dados), **mantenha o `fnv.New32a() % 20`**. Ele roda em nanossegundos sem depender de estado externo, não tem risco de _race condition_ na atribuição de rotas e o seu teto de **15 entradas no LRU** já garante que nenhum worker estoure o limite de 512 MiB de memória do pod.


- redis set vs hset vs hmset preciso de ajuda pra decidir qual melhor estrutura pra armazenar valores. Eu estou guardando json compactado referente ao sheetID, mas preciso guardar outras informações também, referentes ao negócio e metadados das planilhas. É que eu tenho dois "esquemas" de planilha no google spreadsheets. Uma planilha global de configurações com configurações globais como url de arquivos na s3 e lista com mapeamento de todos os IDs das planilhas de dados, as quais constituem o outro "esquema" de dados e que somam as 350 que tratamos até então que ocupam a maior parte do espaço na memória do go e que serão salvos no redis compactadas.

quando eu normalizo os dados e faço o relacionamento entre a planilha de configurações posso dizer que a planilha de dados ganha os metadados da global.

As structs do 2 ficariam salvas nas seguintes keys(inclusive a de config só pelo código de compactação já estar na mão, mas não é obrigatório, apenas pra enterprise). Eu estava pensnado em fazer um papeamento assim:
Global:
fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, idE)

Dados(do tenante que chamo de enterprise):
fmt.Sprintf("%s:spreadsheets:enterprise:%s", l.config.RedisDB.Prefix, idE)

Repara que o idE é o mesmo <sheetID>. Mas o ponto é que eu já estou sentindo a necessidade de consultar a ModifiedTime vinda da planilha globa, e talvez uma estrutura HSET seja melhor do que um simples SET. Talvez com o HSET eu tenha facilidade em recuperar  diretamente a struct, pois estou usando as últimas versões do redis 8.12 e redigo 1.93.

Segue o meu struct da planilha de config. O campo Data do tipo  spreadsheetData está só pra representar a hierarquia, mas nem estou usando e pode sair se der trabalho recuperar do redis todos os campos menos ele já que pra fazer algumas operações como roteamento do proxy eu não preciso nem devo trazer pra heap do Go os dados dos enterprise(empreendimentos) em si.

```go
type spreadsheetConfig struct {
	ID            model.EnterpriseID
	spreadsheetID spreadsheetID
	MustProcess   string
	// Loaded        bool
	Active        bool
	URLFileServer string
	BasePath      string
	ModifiedTime  *time.Time
	Data          spreadsheetData
}
```

**Para o seu caso, a melhor abordagem é híbrida: use `HSET` (Hash) para os metadados (`spreadsheetConfig`) e mantenha `SET` (String comprimida) apenas para o payload pesado dos dados (`spreadsheetData`).**

Isso permite que o proxy e os workers consultem ou atualizem campos isolados como `ModifiedTime` ou `Active` em microssegundos, sem precisar descomprimir e carregar na _heap_ do Go o bloco pesado do empreendimento (`enterprise`).

1. Por que separar e escolher cada comando?

- **`HSET` vs `HMSET`:** O comando `HMSET` foi marcado como depreciado (_deprecated_) desde o Redis 4.0. No Redis 8.12, o **`HSET`** aceita múltiplos pares de campo/valor nativamente (ex: `HSET chave campo1 valor1 campo2 valor2`).
- **`HSET` para `config` (Metadados):** Permite ler apenas o `ModifiedTime` com `HGET` (para verificar se a planilha mudou no Drive) ou popular toda a struct leve usando `HGETALL` + `redis.ScanStruct` do pacote Redigo.
- **`SET` para `enterprise` (Dados pesados):** Como o `spreadsheetData` gira em torno de 1 MB, sempre é substituído por inteiro e precisa de compressão (Snappy/Zstd), o `SET` binário continua sendo a opção mais eficiente.

2. Organização das Chaves e Structs

Mantenha a separação de chaves que você já desenhou (pois o `ModifiedTime` tem ciclo de leitura diferente do payload pesado) e ajuste as tags `redis` na sua struct de metadados para o Redigo fazer o mapeamento automático:

go

```go
// Chave: %s:spreadsheets:config:%s (Hash via HSET)
type SpreadsheetConfig struct {
	ID            string `redis:"id"`
	SpreadsheetID string `redis:"spreadsheet_id"`
	MustProcess   string `redis:"must_process"`
	Active        bool   `redis:"active"`
	URLFileServer string `redis:"url_file_server"`
	BasePath      string `redis:"base_path"`
	// Salvar como Unix timestamp (int64) ou string RFC3339 facilita o ScanStruct no Redigo
	ModifiedTime  int64  `redis:"modified_time"` 
}

// Chave: %s:spreadsheets:enterprise:%s (String binária comprimida via SET)
// Armazena apenas o payload do spreadsheetData serializado + Snappy
```

Use o código com cuidado.

_(Nota: o campo `Data` sai da `SpreadsheetConfig` para evitar que alguém carregue os 10 MB de heap acidentalmente ao ler metadados)._

3. Como usar com Redigo 1.93

O Redigo possui helpers prontos (`redis.Args{}.AddFlat()` e `redis.ScanStruct()`) que evitam escrever cada campo manualmente:

Gravando os metadados (`HSET`)

go

```go
func SaveSpreadsheetConfig(conn redis.Conn, prefix string, cfg SpreadsheetConfig) error {
	key := fmt.Sprintf("%s:spreadsheets:config:%s", prefix, cfg.ID)
	
	// AddFlat expande automaticamente os campos da struct com base nas tags `redis:"..."`
	args := redis.Args{}.Add(key).AddFlat(cfg)
	_, err := conn.Do("HSET", args...)
	return err
}
```

Use o código com cuidado.

Lendo apenas o `ModifiedTime` (Ideal para o Proxy/Sync)

go

```go
func GetModifiedTime(conn redis.Conn, prefix, id string) (int64, error) {
	key := fmt.Sprintf("%s:spreadsheets:config:%s", prefix, id)
	return redis.Int64(conn.Do("HGET", key, "modified_time"))
}
```

Use o código com cuidado.

Lendo a struct inteira de metadados (`HGETALL`)

go

```go
func GetSpreadsheetConfig(conn redis.Conn, prefix, id string) (SpreadsheetConfig, error) {
	var cfg SpreadsheetConfig
	key := fmt.Sprintf("%s:spreadsheets:config:%s", prefix, id)

	values, err := redis.Values(conn.Do("HGETALL", key))
	if err != nil {
		return cfg, err
	}
	if len(values) == 0 {
		return cfg, redis.ErrNil
	}

	err = redis.ScanStruct(values, &cfg)
	return cfg, err
}
```

Use o código com cuidado.

Comparativo Resumido

|Estrutura / Comando|Chave|Uso Ideal no seu Fluxo|Custo de Rede / Heap|
|---|---|---|---|
|**`HSET` / `HGET` / `HGETALL`**||Proxy checar `Active`/`ModifiedTime` e workers lerem URLs S3.|Baixíssimo (apenas alguns bytes).|
|**`SET` / `GET` (Comprimido)**||Worker carregar o `spreadsheetData` no cache LRU de 15 itens.|~120 KB na rede; ~7–10 MB na heap apenas no worker responsável.|

Se quiser ajustar mais algum detalhe dessa modelagem, me diga:

- Se você precisa **listar todas as configurações ativas** de uma vez no proxy (ex: via índice em `Set`/`ZSet` ou `SCAN`)
- Como você prefere representar o **`ModifiedTime`** (Unix timestamp `int64` ou string ISO/RFC3339) para facilitar comparações com a API do Google Drive


- Prefiro representar ModifiedTime como string RFC3339(time.RFC3339).

preciso listar todas as configurações ativas de uma vez no proxy.

Pra fazer a listagem veja como ficou minha implementação equivalente ao `GetSpreadsheetConfig` e faça a listagem de acordo, pegando a conexão do recebedor `l *SpreadSheetsLoaderImpl`.

```go
func (l *SpreadSheetsLoaderImpl) GetSpreadsheetConfigDB(idE spreadsheetID) (s *spreadsheetConfigDB, err error) {
	var cfg SpreadsheetConfigRedis
	key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, idE.String())

	con := l.redisClient.Get()
	defer con.Close()

	values, err := redigo.Values(con.Do("HGETALL", key))
	if err != nil {
		return
	}
	if len(values) == 0 {

		return
	}

	err = redigo.ScanStruct(values, &cfg)
	s = &spreadsheetConfigDB{}
	s.fromRedis(&cfg)
	return
}
```


**Para listar todas as configurações ativas de uma vez no proxy sem bloquear o Redis (evitando `KEYS` ou dezenas de** ==**`SCAN` repetidos), use um índice em `SET` contendo os IDs ativos (`%s:spreadsheets:config:active`) combinado com Pipelining (`Send`/`Flush`/`Receive`) do Redigo.**==

1. Ajuste na Struct e Manutenção do Índice Ativo

Com `ModifiedTime` em `string` (RFC3339), o `redigo.ScanStruct` mapeia o valor diretamente sem conversões extras.

Ao salvar ou atualizar uma configuração, mantenha o índice de ativos atualizado na mesma conexão usando `SADD` ou `SREM`:

go

```go
type SpreadsheetConfigRedis struct {
	ID            string `redis:"id"`
	SpreadsheetID string `redis:"spreadsheet_id"`
	MustProcess   string `redis:"must_process"`
	Active        bool   `redis:"active"`
	URLFileServer string `redis:"url_file_server"`
	BasePath      string `redis:"base_path"`
	ModifiedTime  string `redis:"modified_time"` // Formato time.RFC3339
}

func (l *SpreadSheetsLoaderImpl) SaveSpreadsheetConfigDB(cfg SpreadsheetConfigRedis) error {
	con := l.redisClient.Get()
	defer con.Close()

	key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, cfg.ID)
	activeIndexKey := fmt.Sprintf("%s:spreadsheets:config:active", l.config.RedisDB.Prefix)

	// Pipeline para gravar o Hash e atualizar o Set de ativos em um único round-trip
	con.Send("HSET", redigo.Args{}.Add(key).AddFlat(cfg)...)
	if cfg.Active {
		con.Send("SADD", activeIndexKey, cfg.ID)
	} else {
		con.Send("SREM", activeIndexKey, cfg.ID)
	}

	return con.Flush()
}
```

Use o código com cuidado.

2. Listagem de Todas as Configurações Ativas (`ListActiveSpreadsheetConfigsDB`)

Usando o índice `SMEMBERS` + **Pipelining**, você busca as ~350 configurações em **apenas 2 round-trips de rede** (levando menos de 1–2 ms no total):

go

```go
func (l *SpreadSheetsLoaderImpl) ListActiveSpreadsheetConfigsDB() ([]*spreadsheetConfigDB, error) {
	con := l.redisClient.Get()
	defer con.Close()

	activeIndexKey := fmt.Sprintf("%s:spreadsheets:config:active", l.config.RedisDB.Prefix)

	// 1. Busca todos os IDs ativos do índice (O(N), instantâneo para ~350 itens)
	activeIDs, err := redigo.Strings(con.Do("SMEMBERS", activeIndexKey))
	if err != nil {
		return nil, err
	}
	if len(activeIDs) == 0 {
		return nil, nil
	}

	// 2. Enfileira todos os HGETALL em pipeline (1 único envio de rede)
	for _, id := range activeIDs {
		key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, id)
		if err := con.Send("HGETALL", key); err != nil {
			return nil, err
		}
	}

	if err := con.Flush(); err != nil {
		return nil, err
	}

	// 3. Lê todas as respostas do buffer
	configs := make([]*spreadsheetConfigDB, 0, len(activeIDs))
	for range activeIDs {
		values, err := redigo.Values(con.Receive())
		if err != nil {
			return nil, err
		}
		// Ignora caso algum ID do índice tenha expirado ou sido removido manualmente
		if len(values) == 0 {
			continue
		}

		var cfg SpreadsheetConfigRedis
		if err := redigo.ScanStruct(values, &cfg); err != nil {
			return nil, err
		}

		s := &spreadsheetConfigDB{}
		s.fromRedis(&cfg)
		configs = append(configs, s)
	}

	return configs, nil
}
```

Use o código com cuidado.

3. Detalhe no `GetSpreadsheetConfigDB` atual

No seu código atual, se a chave não existir (`len(values) == 0`), a função retorna `(nil, nil)`. Caso o chamador espere distinguir "não encontrado" de sucesso vazio, vale retornar `redigo.ErrNil`:

go

```go
	if len(values) == 0 {
		return nil, redigo.ErrNil
	}
```

Use o código com cuidado.

Se quiser ajustar mais algum comportamento nessa camada de repositório, me informe:

- Se existe risco de alguma chave de configuração ser **excluída manualmente** no Redis sem passar pelo `SaveSpreadsheetConfigDB` (para adicionarmos limpeza automática de IDs órfãos no `SREM`)
- Se você precisa **ordenar** essa lista (ex: por `ModifiedTime`) já na leitura do proxy


- leve  em conta que a struct SpreadsheetConfigRedis possui o atributo Loaded        bool   `redis:"loaded"`

**Com a inclusão de `Loaded bool` na `SpreadsheetConfigRedis`, o `redigo.Args{}.AddFlat(cfg)` e o `redigo.ScanStruct()` continuam funcionando automaticamente sem exigir nenhuma mudança na lógica de leitura ou gravação.**

Você também ganha a vantagem de poder consultar ou atualizar apenas o status de carregamento (`HGET` / `HSET` no campo `"loaded"`) no Redis sem tocar nos outros metadados ou na planilha pesada.

1. Struct e Operações Atualizadas (`SpreadSheetsLoaderImpl`)

go

```go
type SpreadsheetConfigRedis struct {
	ID            string `redis:"id"`
	SpreadsheetID string `redis:"spreadsheet_id"`
	MustProcess   string `redis:"must_process"`
	Loaded        bool   `redis:"loaded"`
	Active        bool   `redis:"active"`
	URLFileServer string `redis:"url_file_server"`
	BasePath      string `redis:"base_path"`
	ModifiedTime  string `redis:"modified_time"` // Formato time.RFC3339
}

// SaveSpreadsheetConfigDB grava os metadados e mantém o índice de ativos sincronizado
func (l *SpreadSheetsLoaderImpl) SaveSpreadsheetConfigDB(cfg SpreadsheetConfigRedis) error {
	con := l.redisClient.Get()
	defer con.Close()

	key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, cfg.ID)
	activeIndexKey := fmt.Sprintf("%s:spreadsheets:config:active", l.config.RedisDB.Prefix)

	// AddFlat mapeia automaticamente o campo Loaded para "loaded" ("1" ou "0" no Redis)
	if err := con.Send("HSET", redigo.Args{}.Add(key).AddFlat(cfg)...); err != nil {
		return err
	}

	if cfg.Active {
		if err := con.Send("SADD", activeIndexKey, cfg.ID); err != nil {
			return err
		}
	} else {
		if err := con.Send("SREM", activeIndexKey, cfg.ID); err != nil {
			return err
		}
	}

	if err := con.Flush(); err != nil {
		return err
	}

	// Consome os replies do pipeline antes de devolver a conexão ao pool
	for range 2 {
		if _, err := con.Receive(); err != nil {
			return err
		}
	}

	return nil
}

// ListActiveSpreadsheetConfigsDB busca todas as configs ativas (incluindo o campo Loaded) via pipeline
func (l *SpreadSheetsLoaderImpl) ListActiveSpreadsheetConfigsDB() ([]*spreadsheetConfigDB, error) {
	con := l.redisClient.Get()
	defer con.Close()

	activeIndexKey := fmt.Sprintf("%s:spreadsheets:config:active", l.config.RedisDB.Prefix)

	activeIDs, err := redigo.Strings(con.Do("SMEMBERS", activeIndexKey))
	if err != nil {
		return nil, err
	}
	if len(activeIDs) == 0 {
		return nil, nil
	}

	for _, id := range activeIDs {
		key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, id)
		if err := con.Send("HGETALL", key); err != nil {
			return nil, err
		}
	}

	if err := con.Flush(); err != nil {
		return nil, err
	}

	configs := make([]*spreadsheetConfigDB, 0, len(activeIDs))
	for range activeIDs {
		values, err := redigo.Values(con.Receive())
		if err != nil {
			return nil, err
		}
		if len(values) == 0 {
			continue
		}

		var cfg SpreadsheetConfigRedis
		if err := redigo.ScanStruct(values, &cfg); err != nil {
			return nil, err
		}

		s := &spreadsheetConfigDB{}
		s.fromRedis(&cfg)
		configs = append(configs, s)
	}

	return configs, nil
}
```

Use o código com cuidado.

2. Helper Atômico para Atualizar Apenas `Loaded`

Como você usa `HSET`, se algum worker terminar de salvar o payload comprimido em e quiser apenas marcar `Loaded = true` sem precisar ler e reescrever a struct inteira:

go

```go
func (l *SpreadSheetsLoaderImpl) SetSpreadsheetLoadedDB(idE spreadsheetID, loaded bool) error {
	con := l.redisClient.Get()
	defer con.Close()

	key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, idE.String())
	_, err := con.Do("HSET", key, "loaded", loaded)
	return err
}
```

Use o código com cuidado.

_(Nota: No `SaveSpreadsheetConfigDB` acima, adicionei o loop de `con.Receive()` após o `con.Flush()` — no Redigo, consumir os retornos antes do `defer con.Close()` garante que a conexão volte limpa para o pool sem respostas pendentes no buffer)._

Se quiser ajustar mais algum comportamento nessa camada, me informe:

- Se o proxy deve **filtrar apenas configs onde `Loaded == true`** antes de rotear requisições aos workers
- Se algum processo externo pode **apagar chaves diretamente** no Redis (para adicionarmos limpeza automática de IDs órfãos do índice `active`)

Q:

- Eu gostei da sugestão de usar um indice de ativos em  %s:spreadsheets:config:active, mas gostaria de fazer um modificação importante. Eu gostaria que %s:spreadsheets:config:active contivessão não apenas o sheetId mas que fosse respeitasse a ordenação por um atributo de row que eu informo e é um inteiro. Esse row é o número da linha na planilha do google spreadsheet. Isso vai me permitir ter a opção(flexibilidade) de fazer o roteamento e distribuição precisa para os workers no proxy caso eu queira. Mas acho que não vou precisar mais dessa implementação proxy por enquanto pois o "monolito" atual recebendo os ajustes de ev var pro GC e todas as melhorias que eu iria fazer pros workers já vai ser suficiente pra baixar bem a memória e eu não vou ter que lidar no momento com invalidação de cache async. Mas vamos manter em mento a arquitetura com proxy + traefik + workers que já vinhamos considerando e assuma como verdade, mas saiba que possivelmente as estratégias vão ser aplicadas no monolito mesmo. Ao mesmo tempo, caso decida mover pra arquitetura distribuída com workers mesmo já vai estar tudo muito bem encaminhado.

**Para manter o índice ordenado pelo número da linha (`row`) da planilha do Google Sheets, troque a estrutura do índice de `SET` para `ZSET` (Sorted Set), usando o número da linha como `score` e o `ID` como membro.**

Isso atende perfeitamente aos dois cenários: no monolito atual, você já recebe a lista ordenada exatamente como está na planilha global; e, caso ative a arquitetura distribuída com proxy + Traefik + 20 workers no futuro, você consegue usar a posição ordinal ou a faixa de linhas para distribuir a carga de forma determinística e equilibrada.

1. Como funciona o `ZSET` no seu modelo

- **Chave do índice:** `%s:spreadsheets:config:active` (continua a mesma, mas agora do tipo Sorted Set).
- **Score:** O atributo `Row` (`int`) vindo da planilha de configuração global.
- **Membro:** O `cfg.ID` (`sheetID`).
- **Comandos:**
    - para adicionar ou atualizar a posição na fila.
    - para remover se `Active == false`.
    - para listar todos os IDs já ordenados de forma crescente pelo número da linha.

2. Implementação Atualizada (`SpreadSheetsLoaderImpl`)

Adicionei o campo `Row int` na `SpreadsheetConfigRedis` para persistir o metadado no Hash e alimentar o score do `ZSET`:

go

```go
type SpreadsheetConfigRedis struct {
	ID            string `redis:"id"`
	SpreadsheetID string `redis:"spreadsheet_id"`
	Row           int    `redis:"row"`
	MustProcess   string `redis:"must_process"`
	Loaded        bool   `redis:"loaded"`
	Active        bool   `redis:"active"`
	URLFileServer string `redis:"url_file_server"`
	BasePath      string `redis:"base_path"`
	ModifiedTime  string `redis:"modified_time"` // Formato time.RFC3339
}

// SaveSpreadsheetConfigDB grava os metadados e mantém o ZSET ordenado por Row
func (l *SpreadSheetsLoaderImpl) SaveSpreadsheetConfigDB(cfg SpreadsheetConfigRedis) error {
	con := l.redisClient.Get()
	defer con.Close()

	key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, cfg.ID)
	activeIndexKey := fmt.Sprintf("%s:spreadsheets:config:active", l.config.RedisDB.Prefix)

	if err := con.Send("HSET", redigo.Args{}.Add(key).AddFlat(cfg)...); err != nil {
		return err
	}

	if cfg.Active {
		// Usa cfg.Row como score para manter a ordenação exata da planilha global
		if err := con.Send("ZADD", activeIndexKey, cfg.Row, cfg.ID); err != nil {
			return err
		}
	} else {
		if err := con.Send("ZREM", activeIndexKey, cfg.ID); err != nil {
			return err
		}
	}

	if err := con.Flush(); err != nil {
		return err
	}

	for range 2 {
		if _, err := con.Receive(); err != nil {
			return err
		}
	}

	return nil
}

// ListActiveSpreadsheetConfigsDB retorna as configs ativas já ordenadas pelo atributo Row
func (l *SpreadSheetsLoaderImpl) ListActiveSpreadsheetConfigsDB() ([]*spreadsheetConfigDB, error) {
	con := l.redisClient.Get()
	defer con.Close()

	activeIndexKey := fmt.Sprintf("%s:spreadsheets:config:active", l.config.RedisDB.Prefix)

	// ZRANGE 0 -1 retorna todos os IDs ordenados pelo score (Row) em O(log(N) + M)
	activeIDs, err := redigo.Strings(con.Do("ZRANGE", activeIndexKey, 0, -1))
	if err != nil {
		return nil, err
	}
	if len(activeIDs) == 0 {
		return nil, nil
	}

	// Enfileira os HGETALL seguindo exatamente a ordem retornada pelo ZRANGE
	for _, id := range activeIDs {
		key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, id)
		if err := con.Send("HGETALL", key); err != nil {
			return nil, err
		}
	}

	if err := con.Flush(); err != nil {
		return nil, err
	}

	configs := make([]*spreadsheetConfigDB, 0, len(activeIDs))
	for range activeIDs {
		values, err := redigo.Values(con.Receive())
		if err != nil {
			return nil, err
		}
		if len(values) == 0 {
			continue
		}

		var cfg SpreadsheetConfigRedis
		if err := redigo.ScanStruct(values, &cfg); err != nil {
			return nil, err
		}

		s := &spreadsheetConfigDB{}
		s.fromRedis(&cfg)
		configs = append(configs, s)
	}

	return configs, nil
}
```

Use o código com cuidado.

3. Como isso prepara o terreno para o futuro (e ajuda no monolito hoje)

- **No Monolito (hoje):** Você elimina o problema de invalidação distribuída, reduz a RAM com `GOMEMLIMIT` + `GOGC` + Redis comprimido + LRU local, e já garante que qualquer exibição, processamento em lote ou rotina de sincronização siga a ordem natural da planilha global (`Row`).
- **Nos 20 Workers + Proxy (futuro):** Caso decida escalar horizontalmente depois, o proxy poderá consultar a posição exata do item no índice com (que retorna o índice `0..349` em `O(log N)`) e aplicar `rank % 20` — garantindo distribuição perfeitamente uniforme (**17 ou 18 planilhas exatas por worker**) sem depender de hash estatístico.

Se você quiser migrar dados já existentes antes de rodar essa versão, lembre-se que o Redis não permite converter um `SET` existente em `ZSET` automaticamente (o comando `ZADD` retorna `WRONGTYPE` se a chave antiga ainda existir).

Posso te ajudar a ajustar:

Os **parâmetros do cache LRU** (`maxEntries` e `TTL`) dimensionados especificamente para o **monolito** (já que ele atenderá todas as 350 planilhas em um único pod)Uma rotina de **limpeza/migração segura** da chave `:active`

- Se eu quiser que %s:spreadsheets:config:active guarde além do id da planilha uma outra informação int64 pra representar o size (tamanho em bytes) da planilha de dados enterprise. Essa info seria adicionada em outro momento aleatório depois, quando eu estivesse processando as planilhas de dados enterprise. Teria como salvar uma strict completa em formato json ou teria alguma outra sugestão ?

**Não salve um JSON como membro do `ZSET` se o campo `Size` será atualizado depois.**

No Redis, o membro de um Sorted Set (`ZSET`) faz parte da **identidade** da entrada. Se você salvar `{"id":"abc","size":0}` inicialmente e depois tentar atualizar para `{"id":"abc","size":1048576}`, o Redis não vai atualizar o registro existente — ele vai criar um **membro duplicado** para a mesma planilha (a menos que você faça um `ZREM` do JSON antigo + `ZADD` do novo, o que exige saber o tamanho anterior para conseguir remover).

A melhor abordagem: Mantenha o `ZSET` limpo e salve o `Size` no Hash (`config`)

Como você já faz o pipeline de `HGETALL` para cada item retornado pelo `ZRANGE`, a maneira mais limpa, segura e atômica é:

1. **`%s:spreadsheets:config:active` (ZSET):** Continua guardando **apenas o `ID` (membro) e o `Row` (score)**. Nunca duplica e nunca precisa ser reescrito quando o tamanho muda.
2. **(Hash):** Recebe um novo campo `Size int64` (`redis:"size"`).

Quando o processamento da planilha _enterprise_ terminar (em qualquer momento assíncrono ou aleatório), você atualiza apenas esse campo no Hash com um simples `HSET`:

go

```go
type SpreadsheetConfigRedis struct {
	ID            string `redis:"id"`
	SpreadsheetID string `redis:"spreadsheet_id"`
	Row           int    `redis:"row"`
	Size          int64  `redis:"size"` // Tamanho em bytes da planilha enterprise
	MustProcess   string `redis:"must_process"`
	Loaded        bool   `redis:"loaded"`
	Active        bool   `redis:"active"`
	URLFileServer string `redis:"url_file_server"`
	BasePath      string `redis:"base_path"`
	ModifiedTime  string `redis:"modified_time"` // Formato time.RFC3339
}
```

Use o código com cuidado.

Como atualizar `Size` (e `Loaded`) ao salvar os dados Enterprise

Quando você processar e comprimir o `spreadsheetData`, atualize o status e o tamanho no Hash de configuração em um único round-trip:

go

```go
func (l *SpreadSheetsLoaderImpl) UpdateEnterpriseStatsDB(idE spreadsheetID, sizeBytes int64, loaded bool) error {
	con := l.redisClient.Get()
	defer con.Close()

	key := fmt.Sprintf("%s:spreadsheets:config:%s", l.config.RedisDB.Prefix, idE.String())

	// Atualiza apenas size e loaded no Hash, sem mexer no Row ou no ZSET :active
	_, err := con.Do("HSET", key, "size", sizeBytes, "loaded", loaded)
	return err
}
```

Use o código com cuidado.

E se você quiser consultar apenas `(ID, Row, Size)` sem ler o Hash inteiro?

Se em algum momento do roteamento/balanceamento futuro você quiser listar apenas os IDs ordenados por `Row` com seus respectivos tamanhos (para distribuir planilhas por peso em bytes entre workers, por exemplo), você pode usar **`HMGET`** no lugar de `HGETALL` no mesmo pipeline do `ListActiveSpreadsheetConfigsDB`:

go

```go
// Busca apenas o campo "size" de cada ID retornado pelo ZRANGE
con.Send("HMGET", key, "size")
```

Use o código com cuidado.

Isso evita trafegar strings como `URLFileServer` ou `ModifiedTime` quando você só precisa calcular o peso de memória de cada planilha.

Se quiser ajustar o tipo de dado ou métrica do `Size`, me diga:

- Se você prefere salvar o tamanho **descomprimido** (para estimar exatamente quanto vai ocupar na heap do Go) ou **comprimido** (tamanho real no Redis)
- Se quer que eu ajuste o `ListActiveSpreadsheetConfigsDB` para incluir um método leve focado apenas em **ID + Row + Size** para planejamento de carga