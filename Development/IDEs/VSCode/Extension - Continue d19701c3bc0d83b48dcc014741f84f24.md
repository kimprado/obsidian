# Extension - Continue

- Research

[https://share.google/aimode/K4mbV0mpkUlNhCqKB](https://share.google/aimode/K4mbV0mpkUlNhCqKB)

Aqui está o **`~/.continue/config.yaml` completo** com os três modelos configurados para rodar **100% dentro dos 16 GB de VRAM** da sua RX 6800 (somando cerca de **12,8 GB a 13,8 GB** no total).

**`~/.continue/config.yaml` Completo**

**yaml**

```yaml
name: Local RX 6800 Complete Stack
version: 1.0.0
schema: v1

models:
  - name: Ornith 1.5 9B (Agent & Chat)
    provider: lmstudio
    model: ornith-1.5-9b # Confira o ID exato na aba Developer do LM Studio
    apiBase: http://localhost:1234/v1
    roles:
      - chat
      - edit
      - apply
    defaultCompletionOptions:
      contextLength: 32768
      temperature: 0.2

  - name: Qwen 2.5 Coder 1.5B (Autocomplete)
    provider: lmstudio
    model: qwen2.5-coder-1.5b-instruct # Confira o ID exato na aba Developer do LM Studio
    apiBase: http://localhost:1234/v1
    roles:
      - autocomplete
    defaultCompletionOptions:
      maxTokens: 128
      temperature: 0.1

  - name: Nomic Embed Text v1.5 (Codebase Index)
    provider: lmstudio
    model: text-embedding-nomic-embed-text-v1.5 # Confira o ID exato na aba Developer do LM Studio
    apiBase: http://localhost:1234/v1
    roles:
      - embed

```

Use code with caution.

**Ordem de Carregamento no LM Studio**

Para garantir que os três fiquem ativos ao mesmo tempo sem que um descarregue o outro:

1. Na aba **Developer** (ou configurações do servidor), deixe **Auto-evict previously loaded modelsdesativado**.
2. Carregue primeiro os dois modelos menores com **100% GPU Offload**:
    - **`nomic-embed-text-v1.5`** (`Q8_0` ou `F16`) — ocupa **~275 MB** de VRAM.
    - **`Qwen2.5-Coder-1.5B-Instruct`** (`Q8_0`, contexto `4096`) — ocupa **~1,8 GB** de VRAM.
3. Carregue por último o **`Ornith-1.5-9B`** (`Q8_0` ou `Q6_K`, contexto `32768`, **Flash Attention ativado** e **KV Cache em `Q8_0`**) com **100% GPU Offload** — ocupa **~9,5 GB a 11,5 GB** de VRAM.
4. No VS Code, abra o chat do Continue e digite **`@Codebase`** para testar se a indexação automática já está puxando os arquivos do seu projeto.

Se der algum erro de **ID de modelo não encontrado** ou se quiser ajustar o **tamanho de contexto** para projetos muito grandes, me avise qual modelo você baixou no LM Studio que eu ajusto os nomes exatos para você.

**Copying...**