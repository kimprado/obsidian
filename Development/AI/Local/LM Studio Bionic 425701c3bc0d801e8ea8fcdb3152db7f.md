# LM Studio / Bionic

- Research

[https://share.google/aimode/rQkHKudOtMjue0BBq](https://share.google/aimode/rQkHKudOtMjue0BBq)

**O LM Studio Bionic é um aplicativo separado focado em atuar como um agente autônomo para trabalho e programação, enquanto o LM Studio tradicional é um executor e servidor local de modelos.** Embora o site principal dê destaque ao Bionic na página inicial, ele **não substitui** o LM Studio clássico — os dois produtos coexistem e atendem a necessidades diferentes. [[1](https://lmstudio.ai/), [2](https://vdf.ai/blog/lm-studio-bionic-guide/), [3](https://localllmguide.com/news/lm-studio-bionic-local-vs-cloud)]

Abaixo está a comparação direta entre as duas ferramentas:

| **Característica** | **LM Studio (Clássico)** | **LM Studio Bionic** |
| --- | --- | --- |
| **Foco principal** | Baixar, gerenciar, conversar e servir modelos locais (API). | Agente de IA para executar tarefas, editar arquivos e programar. |
| **Controle de sistema** | Apenas chat e servidor; não altera arquivos no seu PC. | Edita código, cria documentos em sandbox, roda comandos de terminal e controla automações. |
| **Modo Servidor / CLI** | Sim — inclui o servidor local (porta `1234`), daemon `llmster` e CLI `lms`. | Não é focado em servir APIs para outros apps (usa o runtime do LM Studio por baixo). |
| **Recursos extras** | Modo Desenvolvedor com ajustes finos de parâmetros (KV cache, GPU offload, etc.). | Projetos organizados, checkpoints/rollback, suporte a MCP/Skills, transcrição de voz offline e acesso opcional a modelos na nuvem (ZDR). |
| **Formato no Fedora 42** | `.AppImage` (na seção *Download LM Studio* da página de downloads). | `.AppImage` próprio (disponível na seção *Download LM Studio Bionic*). |

---

**Qual você deve escolher no Fedora 42?**

- **Escolha o LM Studio (Clássico)** se o seu objetivo principal for **rodar um servidor local (API)** para integrar com seus projetos em Python/Node.js no `asdf`, testar diferentes modelos abertos com controle técnico fino e usar o terminal (`lms` / `llmster`). Para baixá-lo, role a página de downloads do [**LM Studio**](https://lmstudio.ai/download) até a seção **"Download LM Studio"**, logo abaixo do Bionic. [[1](https://ferramentasai.net/ferramentas-ai/lm-studio/), [2](https://www.simplified.guide/lm-studio/install-on-linux), [3](https://vdf.ai/blog/lm-studio-bionic-guide/), [4](https://localllmguide.com/news/lm-studio-bionic-local-vs-cloud)]
- **Escolha o LM Studio Bionic** se você quiser um assistente semelhante ao *Claude Code* ou *Cursor* rodando localmente na sua máquina, capaz de ler pastas inteiras de código, aplicar alterações com revisão de *diff*, transcrever voz offline e automatizar documentos. [[1](https://www.youtube.com/watch?v=3txBLHPG_rg&vl=pt-BR), [2](https://www.youtube.com/watch?v=B8PNTtZNdJQ&t=16), [3](https://vdf.ai/blog/lm-studio-bionic-guide/)]
- **Use ambos juntos.** Nas versões mais recentes, os dois aplicativos podem rodar simultaneamente no mesmo computador e compartilhar os mesmos modelos baixados localmente — o Bionic utiliza o motor do LM Studio para executar a inferência. [[1](https://www.youtube.com/watch?v=_K-uXNpP4Pw), [2](https://vdf.ai/blog/lm-studio-bionic-guide/)]

Você pretende usar a IA mais como **servidor/API para seus próprios scripts** ou quer testar os **recursos de agente e edição de código** do Bionic no Fedora 42?

- 

eu pretendo usar a IA mais como servidor/API para seus próprios scripts ou quer testar os recursos de agente e edição de código do Bionic no Fedora 42.

Inclusive ja baixei os 2.

Excelente! Como você já baixou os dois `.AppImage` e pretende usar ambos os fluxos no Fedora 42, **o cenário ideal é organizar os dois executáveis juntos e fazê-los compartilhar o mesmo motor e modelos**.

Siga este passo a passo prático para deixar os dois prontos no seu Fedora 42 sem duplicar modelos no disco:

---

**1. Instalar a dependência do AppImage no Fedora 42**

Certifique-se de que o `fuse-libs` está instalado para que ambos os `.AppImage` abram sem erro:

**bash**

```
sudo dnf install -y fuse-libs
```

Use o código com cuidado.

---

**2. Organizar os dois arquivos e criar atalhos**

Mova os dois arquivos da pasta `Downloads` para `~/.local/bin` e dê permissão de execução (ajuste os nomes exatos dos arquivos se necessário):

**bash**

```
mkdir -p ~/.local/bin
mv ~/Downloads/LM-Studio-*.AppImage ~/.local/bin/lm-studio.AppImage
mv ~/Downloads/*Bionic*.AppImage ~/.local/bin/lm-studio-bionic.AppImage
chmod +x ~/.local/bin/lm-studio*.AppImage
```

Use o código com cuidado.

---

**3. Ordem recomendada de inicialização (para compartilhar modelos)**

1. **Abra primeiro o LM Studio Clássico** (`~/.local/bin/lm-studio.AppImage`):
    - Ele vai criar o diretório base `~/.lmstudio` e extrair a ferramenta de linha de comando `lms`.
    - Baixe um modelo por ele (ou pelo terminal depois) e deixe-o pronto.
2. **Ative o terminal (`lms`)** para seus scripts e modo servidor:*(Feche e abra o terminal para ativar o comando `lms`).*
    
    **bash**
    
    ```
    ~/.lmstudio/bin/lms bootstrap
    ```
    
    Use o código com cuidado.
    
3. **Abra o LM Studio Bionic** (`~/.local/bin/lm-studio-bionic.AppImage`):
    - Ele vai detectar automaticamente o runtime do LM Studio e os modelos já baixados em `~/.lmstudio/models`, evitando que você precise baixar tudo duas vezes.

---

**4. Como alternar entre os dois usos no dia a dia**

- **Para seus scripts e projetos no `asdf` (Modo Servidor/API):**Você nem precisa abrir a interface gráfica. No terminal, suba o servidor em segundo plano:Aponte seus scripts Python/Node.js (gerenciados pelo `asdf`) para `http://localhost:1234/v1` usando a biblioteca `openai` ou os SDKs oficiais (`lmstudio` / `@lmstudio/sdk`).
    
    **bash**
    
    ```
    lms daemon up
    lms server start
    ```
    
    Use o código com cuidado.
    
- **Para programar e editar arquivos (Modo Agente):**Abra o **LM Studio Bionic**, selecione a pasta do seu projeto e peça para ele criar arquivos, refatorar código ou rodar comandos. Se o servidor/daemon já estiver ativo em segundo plano, ele aproveita o mesmo motor local.

Você já tem algum **modelo específico em mente** para baixar (como Qwen Coder, DeepSeek ou Llama), ou quer ajuda para configurar a **aceleração por GPU** (NVIDIA/AMD) no Fedora 42 para que ambos rodem com desempenho máximo?

- 

2 dúvidas.

1 - Eu já executei a primeira vez o Studio direto da pasta ~/Downloads/lmstudio/LM-Studio-0.4.29-2-x64.AppImage. Depois que eu mudar o arquivo para ~/bin/LM-Studio-0.4.29-2-x64.AppImage, terei algum problema?

2- O Studio classico na primeira execução abriu um wizar onde está me recomendando baixar o seguinte (gemma) como o primeiro modelo, e eu como estou com limitação de transferencia do meu ISP 420GB/mês u gostaria antes de saber se esse modelo vai rodar bem no meu mabiente com aceleração por GPU AMD. Para você saber eu já rodei o ollama com container docker ROCm e funcionou muito bem, ficou excelente pra exeutar qwen. Segue meu setup:

# AMD Ryzen 7 5800X 8-Core
Radeon RX 6800
RAM 128GB (4x 32 GB DDR4 3200 MT/s)
cmd: sudo lshw -short -C memory
H/W path Device Class Description

/0/0                                    memory         64KiB BIOS
/0/2c                                   memory         128GiB System Memory
/0/2c/0                                 memory         32GiB DIMM DDR4 Synchronous Unbuffered (Unregistered) 3200 MHz (0.3 ns)
/0/2c/1                                 memory         32GiB DIMM DDR4 Synchronous Unbuffered (Unregistered) 3200 MHz (0.3 ns)
/0/2c/2                                 memory         32GiB DIMM DDR4 Synchronous Unbuffered (Unregistered) 3200 MHz (0.3 ns)
/0/2c/3                                 memory         32GiB DIMM DDR4 Synchronous Unbuffered (Unregistered) 3200 MHz (0.3 ns)
/0/2f                                   memory         512KiB L1 cache
/0/30                                   memory         4MiB L2 cache
/0/31                                   memory         32MiB L3 cache

Modelo:
google /gemma-4-e4b
gemma4 7.9B
Gemma4, effective 4B version. Supports image input, reasoning, and tool calling.

**1. Mover o AppImage para `~/bin/` vai causar algum problema?**

**Não, você não terá nenhum problema ao mover o arquivo para `~/bin/`**, pois o formato `.AppImage` é autocontido e guarda todas as configurações, runtimes e modelos baixados na pasta global `~/.lmstudio` (e em `~/.config/LM Studio`).

- **O único detalhe de atenção:** Se você chegou a rodar o comando `lms bootstrap` anteriormente ou criou algum atalho manual apontando para `~/Downloads/lmstudio/...`, apenas atualize esse caminho (ou rode `~/.lmstudio/bin/lms bootstrap` novamente após mover o arquivo).
- **Lembre-se de dar permissão de execução** caso ainda não tenha feito (`chmod +x ~/bin/LM-Studio-0.4.29-2-x64.AppImage`).

---

**2. O `google/gemma-4-e4b` vai rodar bem na sua [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggYEAE) (e vale a pena gastar sua franquia nele)?**

**Sim, o `gemma-4-e4b` vai rodar com folga e velocidade muito alta na sua [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggZEAE) (16 GB de VRAM), mas considerando seu limite de 420 GB/mês e seu foco em programação, talvez valha a pena pular esse download inicial e ir direto para um modelo maior e mais capaz.** [[1](https://huggingface.co/bartowski/google_gemma-4-E4B-it-GGUF), [2](https://huggingface.co/lmstudio-community/gemma-4-E4B-it-GGUF)]

Aqui estão os números exatos para ajudar você a economizar sua franquia:

- **Tamanho do download (Gemma 4 E4B):** O arquivo quantizado padrão recomendado pelo LM Studio (`Q4_K_M`) tem cerca de **5,0 GB a 5,3 GB** (ou ~8 GB na versão `Q8_0`). [[1](https://huggingface.co/lmstudio-community/gemma-4-E4B-it-GGUF), [2](https://modelfit.io/quant-compare/gemma4-e4b/)]
- **Desempenho no seu hardware:** Como o `gemma-4-e4b` tem ~8B parâmetros totais (e apenas ~4.5B ativos por token), ele caberá 100% dentro dos 16 GB de VRAM da sua [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggfEAg), sobrando bastante espaço para contexto longo. Você deve atingir facilmente entre **45 e 60+ tokens/segundo**. [[1](https://huggingface.co/unsloth/gemma-4-E4B-it-GGUF), [2](https://www.youtube.com/watch?v=JFgBGrVh49A), [3](https://huggingface.co/lmstudio-community/gemma-4-E4B-it-GGUF), [4](https://www.reddit.com/r/ROCm/comments/1x5lr19/best_way_to_start_llm_with_a_rx_6000_series/)]
- **Você pode pular o wizard:** Esse modelo é apenas uma sugestão de "boas-vindas" do LM Studio para quem tem hardware básico. Você pode fechar ou pular essa tela inicial sem baixar nada.

**Dica importante para o seu setup ([RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggkEAE) + Fedora 42 + 420 GB/mês):**

1. **Aproveite seus 16 GB de VRAM + 128 GB de RAM:** O `gemma-4-e4b` é um modelo leve pensado para notebooks e dispositivos móveis. Com uma [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggmEAI) de 16 GB, você consegue rodar 100% na GPU modelos de **12B a 14B** (como `gemma-4-12b` ou `qwen-coder` de 14B em Q4/Q5, ~8–10 GB de download), que entregam uma qualidade muito superior para o **LM Studio Bionic** e geração de código sem gastar muito mais da sua franquia. [[1](https://deepmind.google/models/gemma/gemma-4/)]
2. **Aceleração AMD no LM Studio (ROCm vs. Vulkan):** No Linux, a [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggmEAg) (`gfx1030`) às vezes exige que o LM Studio use o backend **Vulkan** (que já vem embutido e funciona direto sem precisar instalar pacotes pesados do ROCm no sistema) ou que a variável `HSA_OVERRIDE_GFX_VERSION=10.3.0` esteja definida caso você selecione o runtime ROCm dentro do LM Studio. O backend Vulkan na [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462892687650898,imageDocid:6273843534347312978,gpcid:6173485019554350075,headlineOfferDocid:17759948107169034046,catalogid:10085402638679103756,productDocid:13483374299609140985,rds:PC_6173485019554350075%7CPROD_PC_6173485019554350075&q=product&sa=X&ved=2ahUKEwjh8Py4_KiYAxU0A7kGHXVeKsIQxa4PegYIAggmEAk) entrega praticamente a mesma velocidade do ROCm para inferência sem exigir downloads gigantes de drivers extras. [[1](https://www.mindstudio.ai/blog/run-local-ai-amd-rocm-lm-studio-ollama-comfyui), [2](https://www.reddit.com/r/ROCm/comments/1dsa1kl/forcing_lmstudio_to_use_rx_6800xt_as_gfx1030_w/?tl=pt-br), [3](https://github.com/lmstudio-ai/lms/issues/625), [4](https://www.reddit.com/r/ROCm/comments/1x5lr19/best_way_to_start_llm_with_a_rx_6000_series/)]

Você gostaria de verificar qual **backend de GPU** (Vulkan ou ROCm) já está ativo no seu LM Studio antes de baixar seu primeiro modelo, ou prefere uma sugestão de **modelo focado em código/agente** que caiba nos 16 GB da sua RX 6800 gastando menos de 10 GB de franquia?

- 

EU tenho 420gb + 70gb (do móvel) E não vou me refrear de fazer downloads até pra conseguir testar. eu vou baixar o gemma-4-e4b para ver o tipo de resposta. Mas me diga, por favor mais 2 coisas, quais são os diretórios que ficam mais "pesados" usados pelo LM-Studio com os downloads dos modelos para que eu mova esses diretórios como o ~/.lmstudio/models para uma outra unidade de armazenamento no meu root (/). Por exemplo o models iria para /var/user-files/lmstudio/models. Como eu faço essa configuração antes de começar a baixar imagens (lembra na nossa interação anterior com podman para mover o grapthpath para /var/user-files/podman/storage?).

outro ponto é que eu gostaria de um pouco de explicação e teoria pois  não sei como identificar, se um modelo cabe ou não e quanto de contexto eu posso colocar junto do modelo sem estourar a gpu, por exemplo nesses casos: como gemma-4-12b ou qwen-coder de 14B em Q4/Q5. Outra coisa para codificação e refactoring qual cabe mais contexto pra projetos maiores ou tarefas mais pesadas em relação ao gemma-4-12b ou qwen-coder. Como eu faço para baixa-los? Sei que a doc do ollama tem a listagem das opições e pesos.

**1. Como mover os diretórios pesados do LM Studio para `/var/user-files/lmstudio`**

Os dois únicos diretórios do LM Studio que realmente consomem espaço em disco são:

1. **`~/.lmstudio/models`** (os pesos dos modelos `.gguf` — dezenas de GB).
2. **`~/.lmstudio/extensions` / `~/.lmstudio/backends`** (os motores/runtimes como `llama.cpp`, `Vulkan` e `ROCm` — cerca de 1 GB a 4 GB).

O restante dentro de `~/.lmstudio` (logs, configurações e histórico de chat) ocupa apenas alguns megabytes.

Para seguir o mesmo padrão organizado que você usou no Podman, você pode configurar o caminho dos modelos diretamente na interface **e/ou** usar um *symlink* (link simbólico) para redirecionar os downloads e runtimes antes mesmo de baixar o Gemma.

**Passo a passo (antes de baixar qualquer modelo):**

1. **Feche o LM Studio** (se estiver aberto).
2. **Crie a estrutura no seu diretório de destino** e garanta que seu usuário seja o dono da pasta (evitando problemas de permissão no `/var`):
    
    **bash**
    
    ```
    sudo mkdir -p /var/user-files/lmstudio/models
    sudo chown -R $USER:$USER /var/user-files/lmstudio
    ```
    
    Use o código com cuidado.
    
3. **Mova o conteúdo atual (se houver) e crie o symlink:***(Opcional)* Se quiser que os motores de inferência (`Vulkan`/`ROCm`) também fiquem lá:
    
    **bash**
    
    ```
    # Caso a pasta models já exista vazia em ~/.lmstudio, mova ou remova-a
    rm -rf ~/.lmstudio/models
    ln -s /var/user-files/lmstudio/models ~/.lmstudio/models
    ```
    
    Use o código com cuidado.
    
    **bash**
    
    ```
    mv ~/.lmstudio/extensions /var/user-files/lmstudio/2>/dev/null || mkdir -p /var/user-files/lmstudio/extensions
    ln -s /var/user-files/lmstudio/extensions ~/.lmstudio/extensions
    ```
    
    Use o código com cuidado.
    
4. **Confirme na interface do LM Studio:** Ao abrir o app, vá na aba **My Models** (ícone de pasta à esquerda) e verifique se o *Models Directory* aparece apontando corretamente (você também pode clicar no botão de alterar diretório lá dentro e selecionar `/var/user-files/lmstudio/models` diretamente). Tanto o **LM Studio Clássico** quanto o **Bionic** e a CLI `lms` vão respeitar esse caminho automaticamente.

---

**2. Teoria Prática: Como calcular se um modelo + contexto cabem na sua RX 6800 (16 GB VRAM)**

Para saber se um modelo vai rodar 100% na GPU sem cair na memória RAM do sistema (o que derruba a velocidade de ~45 tokens/s para ~5 tokens/s), a conta da VRAM usada é a soma de **3 componentes**:

\(\text{VRAM\ Total}=\text{Peso\ do\ Modelo}+\text{KV\ Cache\ (Contexto)}+\text{Overhead\ (Buffer)}\)

**A. Peso do Modelo (Parâmetros × Quantização)**

Um modelo armazena cada parâmetro como um número. A quantização comprime esses números para caberem na GPU:

- **Q4_K_M (4 bits):** Ocupa ~**0,55 a 0,60 GB por bilhão de parâmetros**. É o ponto ideal (*sweet spot*) entre qualidade e velocidade.
- **Q5_K_M (5 bits):** Ocupa ~**0,70 GB por bilhão de parâmetros**. Quase idêntico ao original, mas gasta mais VRAM.
- **Q8_0 (8 bits):** Ocupa ~**1,05 GB por bilhão de parâmetros**.

**B. KV Cache (A memória do Contexto)**

Quanto maior a janela de contexto (`Context Length`, ex: 8k, 32k, 64k tokens) que você configura antes de carregar o modelo, mais memória a GPU precisa reservar para "lembrar" os arquivos de código da conversa.

- O tamanho do KV Cache depende da arquitetura do modelo (especialmente o número de camadas e cabeças de atenção *GQA/MLA*).
- **Truque de ouro no LM Studio (KV Cache Quantization):** Nas configurações avançadas de carregamento do modelo, você pode ativar **KV Cache Quantization (`Q8_0` ou `Q4_0`)**. Isso reduz o consumo de memória do contexto pela metade (ou até 75%) com perda praticamente imperceptível de qualidade em código!

**C. Overhead (~1,0 a 1,5 GB)**

Espaço reservado para o contexto gráfico do Fedora/Wayland, buffers do Vulkan/ROCm e operações temporárias.

---

**3. Comparativo na sua RX 6800 (16 GB): Gemma 4 vs. Qwen Coder (14B)**

Veja como esses modelos se comportam na prática dentro dos seus **16 GB de VRAM** (considerando ~1,5 GB de overhead do sistema):

| **Modelo & Quantização** | **Tamanho do Arquivo (VRAM Base)** | **Sobra de VRAM para Contexto** | **Contexto Máximo Recomendado (100% GPU)** |
| --- | --- | --- | --- |
| **Gemma 4 E4B** (`Q4_K_M`) | ~5,2 GB | ~9,3 GB | **32k a 64k+ tokens** (folga total) |
| **Gemma 4 12B** (`Q4_K_M`) | ~7,5 – 8,0 GB | ~6,5 GB | **16k a 32k tokens** (com KV Cache Q8) |
| **Qwen Coder 14B** (`Q4_K_M`) | ~8,8 – 9,0 GB | ~5,5 GB | **24k a 32k tokens** (com KV Cache Q8) |
| **Qwen Coder 14B** (`Q5_K_M`) | ~10,5 GB | ~4,0 GB | **12k a 16k tokens** (com KV Cache Q8) |

**Qual escolher para Codificação, Refactoring e Projetos Maiores?**

- **Vencedor em Contexto + Qualidade de Código: `Qwen Coder 14B` em `Q4_K_M` (com KV Cache `Q8_0`).**
    - **Por que cabe mais contexto nele?** A família **Qwen** usa *Grouped Query Attention (GQA)* muito agressiva (poucas cabeças KV), o que torna o custo por token de contexto bem menor que o do Gemma. Enquanto o **Gemma 4 12B** possui atenção híbrida e vocabulário enorme (256k tokens) que consomem mais memória conforme o contexto cresce, o **Qwen Coder 14B** consegue segurar janelas de **32k tokens** dentro da RX 6800 com folga, além de ser treinado especificamente para edição de múltiplos arquivos, *diffs* e uso de ferramentas (*tool calling*) no **LM Studio Bionic**.
- **E se um projeto ultrapassar 32k ou 64k tokens?** Como você tem **128 GB de RAM DDR4**, se precisar carregar um repositório gigantesco (ex: 64k–128k tokens), você pode ativar o *CPU Offload* parcial no LM Studio (colocando ~85% das camadas na RX 6800 e o restante nos 128 GB de RAM). Vai ficar mais lento (~12–18 tokens/s), mas não trava nem dá erro de falta de memória.

---

**4. Como pesquisar e baixar esses modelos no LM Studio**

Diferente do Ollama (que usa tags próprias simplificadas como `qwen2.5-coder:14b`), o **LM Studio baixa modelos GGUF diretamente do Hugging Face**, dando a você controle total sobre o nível de quantização (`Q4_K_M`, `Q5_K_M`, etc.) e mostrando um **indicador visual** se o arquivo cabe na sua GPU antes do download.

Você pode baixar de duas formas:

1. **Pela Interface Gráfica (Mais visual):**
    - Clique no ícone de **Lupa (Discover)** na barra lateral esquerda.
    - Digite na busca: `qwen coder 14b` ou `gemma 4 12b` (dê preferência aos repositórios verificados do **LM Studio Community**, **bartowski** ou **unsloth**).
    - Ao clicar no modelo, o painel à direita mostra a lista de arquivos (`Q4_K_M`, `Q5_K_M`, `Q8_0`), o **tamanho exato em GB** e um selo verde indicando **"Full GPU Offload"** caso caiba nos seus 16 GB.
2. **Pelo Terminal (`lms`):**
    
    **bash**
    
    ```
    # Buscar modelos disponíveis no catálogo
    lms get qwen-coder-14b# Ou baixar diretamente via CLI
    lms get lmstudio-community/Qwen2.5-Coder-14B-Instruct-GGUF
    ```
    
    Use o código com cuidado.
    

Depois que você testar o Gemma 4 E4B, quer que eu te mostre exatamente quais **chaves ativar na tela de carregamento do modelo** (como *Flash Attention*, *KV Cache Quantization* e escolha entre *Vulkan/ROCm*) para extrair o máximo de contexto e velocidade da sua RX 6800?

[Parameters - how to](LM%20Studio%20Bionic/Parameters%20-%20how%20to%20426701c3bc0d808683dcf5d7b9ec9696.md)