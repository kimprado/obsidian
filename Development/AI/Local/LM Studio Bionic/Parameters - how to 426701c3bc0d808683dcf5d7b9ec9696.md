# Parameters - how to

- Resarch

[https://share.google/aimode/4ld2MJrTECO6sSdFO](https://share.google/aimode/4ld2MJrTECO6sSdFO)

[https://share.google/aimode/9z8wvYrnfSLEra0pK](https://share.google/aimode/9z8wvYrnfSLEra0pK)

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

Para extrair a **velocidade máxima e a maior janela de contexto possível da sua RX 6800 (16 GB VRAM)** sem estourar a memória, ative **GPU Offload no máximo, Flash Attention ativado e KV Cache Quantization em Q8_0**.

Na tela de carregamento do modelo (clique no nome do modelo no topo da tela ou acesse **My Models** > ícone de engrenagem **Load Parameters**), configure os parâmetros abaixo:

---

**1. Configurações Essenciais (Hardware & Memória)**

| **Parâmetro no LM Studio** | **Valor Recomendado** | **Por que usar na RX 6800?** |
| --- | --- | --- |
| **GPU Offload** | **Máximo (todas as camadas)** | Coloca 100% do modelo na VRAM da RX 6800. Se usar CPU, a velocidade cai drasticamente. |
| **Context Length** | **32768** (Gemma E4B)
**16384 a 24576** (Qwen 14B) | Define quantos tokens de código/conversa cabem na memória ativa sem precisar resumir. |
| **Flash Attention** | **Ativado (ON)** | Acelera o processamento de prompts grandes e reduz o uso de VRAM durante o cálculo de atenção. *(Nota: no backend ROCm com `gfx1030`, se ocorrer erro ao carregar, teste desligar apenas esta chave ou use o backend Vulkan).* |
| **K Cache Quantization** | **Q8_0** (ou **Q4_0** para 32k+ no 14B) | Corta pela metade o consumo de VRAM do contexto longo com perda quase nula de precisão em código. |
| **V Cache Quantization** | **Q8_0** | Mantém a simetria com o K Cache e economiza mais ~1–2 GB de VRAM em contextos longos. |

---

**2. Configurações de Desempenho (CPU & Batching)**

- **Evaluation Batch Size (`n_batch`):** Deixe em **512** (padrão) ou aumente para **1024** se quiser que o modelo leia arquivos grandes de código mais rápido antes de começar a responder.
- **CPU Thread Pool Size:** Como o seu **Ryzen 7 5800X tem 8 núcleos físicos**, deixe em **8** (evite colocar 16 threads, pois hiper-threading costuma reduzir a largura de banda de memória em inferência).
- **Keep Model in Memory (`mlock`):** **Desativado (OFF)** no Linux. Como você tem 128 GB de RAM, o kernel do Fedora já faz cache em memória automaticamente; ativar `mlock` pode gerar avisos de limite de memória bloqueada (`ulimit`) no sistema.
- **Offload KV Cache to GPU Memory:** **Ativado (ON)** — essencial para manter a velocidade alta conforme a conversa cresce.

---

**3. Como salvar isso como padrão no LM Studio**

1. Após ajustar essas opções na aba **Load** do modelo, clique no botão **Save as Default** (ou **Remember settings for this model**) no topo/rodapé do painel de configuração.
2. Assim, tanto quando você abrir o modelo na **interface gráfica**, quanto quando o **LM Studio Bionic** ou o comando **`lms load`** carregarem o modelo pelo terminal, essas exatas configurações serão aplicadas automaticamente.

---

**Teste rápido de validação**

Depois de clicar em **Load Model**, envie uma mensagem simples (ex: *"Explique em 3 linhas o que é um symlink no Linux"*) e olhe a barra de estatísticas logo abaixo da resposta:

- Se aparecer algo acima de **40–60 tok/s** no Gemma 4 E4B, sua RX 6800 está rodando 100% acelerada via ROCm/Vulkan.
- Se ficar abaixo de **15 tok/s**, significa que alguma camada caiu para a CPU (verifique se `HSA_OVERRIDE_GFX_VERSION=10.3.0` está ativo na sessão atual ou alterne o Runtime para **Vulkan**).

Você já carregou o **Gemma 4 E4B** com o ROCm e conseguiu ver quantos **tokens por segundo (tok/s)** ele atingiu na sua RX 6800?

**Para testar o Gemma 4 E4B, carregue-o com aceleração 100% na GPU e avalie velocidade, raciocínio e uso de ferramentas, enquanto para codificação pesada você já pode mirar na geração Qwen3-Coder (sucessora do Qwen 2.5 Coder).**

Aqui estão as respostas diretas para os seus três pontos:

---

**1. Como testar o Gemma 4 E4B na prática**

Depois que o download terminar, abra a aba **Chat** (ícone de balão à esquerda), selecione o `google/gemma-4-e4b` no seletor superior e rode três testes rápidos para validar tanto o seu hardware quanto as capacidades do modelo:

1. **Teste de Hardware e Velocidade:** Envie um prompt curto (ex: *"Crie um script Bash que monitora o uso de VRAM de uma GPU AMD no Linux"*). Observe a linha cinza logo abaixo da resposta:
    - **Tokens/sec:** Deve ficar acima de **45–60 tok/s**. Se estiver abaixo de 15 tok/s, ele caiu para a CPU.
    - **Time to first token:** Deve levar menos de **1 segundo**.
2. **Teste de Raciocínio (*Reasoning*):** O Gemma 4 E4B possui modo de pensamento nativo. Peça algo lógico ou de arquitetura (ex: *"Analise este trecho de código e encontre possíveis condições de corrida"*). Você verá um bloco expansível de raciocínio antes da resposta final. [[1](https://translate.google.com/translate?u=https://lmstudio.ai/models/google/gemma-4-e4b&hl=pt&sl=en&tl=pt&client=sge)]
3. **Teste de Visão (Multimodalidade):** Como o Gemma 4 E4B aceita imagens, arraste um *screenshot* de um erro de terminal ou diagrama de arquitetura para o chat e peça para ele diagnosticar. [[1](https://translate.google.com/translate?u=https://lmstudio.ai/models/google/gemma-4-e4b&hl=pt&sl=en&tl=pt&client=sge)]
4. **Teste de Agente (no Bionic):** Abra o **LM Studio Bionic** em uma pasta de projeto de teste e peça para ele criar um arquivo ou refatorar uma função simples, validando o suporte a *tool calling*.

---

**2. Chaves exatas na tela de carregamento ([RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462860433496846,imageDocid:875454072042932608,gpcid:13307861692016940497,headlineOfferDocid:7149458911142837518,catalogid:17393680419518098217,productDocid:8372332785748755549,rds:PC_13307861692016940497%7CPROD_PC_13307861692016940497&q=product&sa=X&ved=2ahUKEwicuciT_qmYAxXkHrkGHTOALa0Qxa4PegYIAggeEAE) 16 GB)**

Antes de clicar em **Load Model** (ou clicando na engrenagem ao lado do nome do modelo na aba **My Models**), ative a opção **Show Advanced Settings** e ajuste estas chaves:

- **Backend / Runtime (Vulkan vs. ROCm):**
    - **Comece com `ROCm`** (que você acabou de baixar) já com `HSA_OVERRIDE_GFX_VERSION=10.3.0` ativo no terminal. Ele entrega a leitura de arquivos grandes (*Prompt Processing*) mais rápida na [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462860433496846,imageDocid:875454072042932608,gpcid:13307861692016940497,headlineOfferDocid:7149458911142837518,catalogid:17393680419518098217,productDocid:8372332785748755549,rds:PC_13307861692016940497%7CPROD_PC_13307861692016940497&q=product&sa=X&ved=2ahUKEwicuciT_qmYAxXkHrkGHTOALa0Qxa4PegYIAgghEAU).
    - **Quando trocar para `Vulkan`:** Se ao ativar o *Flash Attention* no ROCm ocorrer erro ao carregar o modelo (uma limitação ocasional da arquitetura RDNA 2/`gfx1030` no `llama.cpp`), mude o seletor de Runtime para **Vulkan**. O Vulkan suporta *Flash Attention* nativamente na [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462860433496846,imageDocid:875454072042932608,gpcid:13307861692016940497,headlineOfferDocid:7149458911142837518,catalogid:17393680419518098217,productDocid:8372332785748755549,rds:PC_13307861692016940497%7CPROD_PC_13307861692016940497&q=product&sa=X&ved=2ahUKEwicuciT_qmYAxXkHrkGHTOALa0Qxa4PegYIAgghEAc) com velocidade quase idêntica.
- **GPU Offload:** Arraste o controle deslizante até o **máximo** (todas as camadas na GPU).
- **Context Length:**
    - No **Gemma 4 E4B**: Coloque **32768** (32k) ou até **65536** (64k) — ele suporta até 128k nativamente e sobra bastante VRAM nos seus 16 GB.
    - Em modelos maiores (12B a 30B MoE): Use **16384** (16k) a **32768** (32k). [[1](https://shattered.io/pt/gemma-4-local-tutorial-2026/)]
- **Flash Attention (`fa`):** **Ativado (ON)**. Reduz o pico de consumo de VRAM durante a leitura de códigos longos e acelera a inferência.
- **K Cache Quantization & V Cache Quantization:** Ative ambos e selecione **`Q8_0`**. Isso reduz pela metade a memória ocupada pelo contexto sem degradar a sintaxe de código. *(Nota: o V Cache Quantization exige que o Flash Attention esteja ativado).*
- **Offload KV Cache to GPU Memory:** **Ativado (ON)**.

---

**3. Por que o Qwen Coder tem "2.5"? Ele é o modelo certo?**

O **"2.5"** refere-se à geração da família **Qwen 2.5** da Alibaba (lançada anteriormente e amplamente popularizada por ter versões densas de `7B`, `14B` e `32B` que cabiam facilmente em GPUs domésticas).

**Ele ainda funciona muito bem, mas hoje já existe a geração mais nova: Qwen3-Coder.** [[1](https://www.qwen3coder.com/), [2](https://github.com/QwenLM/Qwen3-Coder)]

Veja a diferença prática entre as duas gerações para o seu hardware ([RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462860433496846,imageDocid:875454072042932608,gpcid:13307861692016940497,headlineOfferDocid:7149458911142837518,catalogid:17393680419518098217,productDocid:8372332785748755549,rds:PC_13307861692016940497%7CPROD_PC_13307861692016940497&q=product&sa=X&ved=2ahUKEwicuciT_qmYAxXkHrkGHTOALa0Qxa4PegYIAggsEAE) 16 GB + 128 GB RAM):

| **Modelo** | **Tamanho & Arquitetura** | **Cabe nos 16 GB da [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462860433496846,imageDocid:875454072042932608,gpcid:13307861692016940497,headlineOfferDocid:7149458911142837518,catalogid:17393680419518098217,productDocid:8372332785748755549,rds:PC_13307861692016940497%7CPROD_PC_13307861692016940497&q=product&sa=X&ved=2ahUKEwicuciT_qmYAxXkHrkGHTOALa0Qxa4PegYIAgg1EAM)?** | **Quando escolher?** |
| --- | --- | --- | --- |
| **Qwen 2.5 Coder 14B** (`Q4_K_M`) | 14B denso (~9 GB) | **Sim, 100% na GPU** com 24k–32k de contexto. | Ótimo para respostas ultrarrápidas e código tradicional se você quiser que tudo fique estritamente dentro da VRAM. |
| **Qwen3-Coder-30B-A3B** (`Q4_K_M` ou `IQ4_XS`) | **MoE (Mixture of Experts):** 30.5B totais, mas ativa apenas **3.3B por token** (~17–19 GB total). | **Sim, híbrido (GPU + RAM)** — ~85% na [RX 6800](https://www.google.com/search?ibp=oshop&prds=pvt:hg,pvo:29,mid:576462860433496846,imageDocid:875454072042932608,gpcid:13307861692016940497,headlineOfferDocid:7149458911142837518,catalogid:17393680419518098217,productDocid:8372332785748755549,rds:PC_13307861692016940497%7CPROD_PC_13307861692016940497&q=product&sa=X&ved=2ahUKEwicuciT_qmYAxXkHrkGHTOALa0Qxa4PegYIAgg1EAc) + ~15% nos seus 128 GB DDR4. | **Melhor escolha atual para refactoring e agentes (Bionic).** Tem 256k de contexto nativo, treinamento focado em agentes e, por ativar só 3.3B parâmetros, continua muito rápido mesmo usando um pouco da sua RAM de 3200 MT/s. |

*Nota sobre versões:* Embora a família Qwen 4 já tenha começado a ser lançada na nuvem (como o `Qwen4-Max`), a própria Alibaba confirma que ainda não há um "Qwen 4 Coder" de pesos abertos — a linha aberta oficial mais recente para programação é a **Qwen3-Coder**. [[1](https://www.yottalabs.ai/post/qwen-4-release-date-what-is-known-how-to-prepare-2026)]

Você já carregou o **Gemma 4 E4B** com o ROCm para checar a velocidade (`tok/s`), ou quer o nome exato do repositório para baixar o **Qwen3-Coder-30B-A3B** (ou o **Qwen 2.5 Coder 14B**) no LM Studio?