
https://share.google/aimode/WDxMYfzU7DbKcvGKh



script de sincronização rápida


Para criar o **script de sincronização rápida** no iSH, ele já verifica se a pasta do iOS está montada (e abre o seletor automaticamente caso o app tenha sido reiniciado pelo sistema), garante as configurações de `fileMode`, faz o `pull --rebase` e envia suas alterações com timestamp.

1. Criar o script `sync-obsidian`

No terminal do iSH, rode o bloco abaixo (ajustando o nome da pasta do seu repositório na variável `REPO_DIR`):

sh

```bash
cat << 'EOF' > /usr/local/bin/sync-obsidian
#!/bin/sh
set -e

MOUNT_POINT="/mnt/obsidian"
REPO_DIR="$MOUNT_POINT/SEU_REPOSITORIO"

# 1. Verifica se o volume do iOS está montado; se não estiver, abre o seletor
if ! mount | grep -q "on $MOUNT_POINT "; then
    echo "Pasta do iOS não montada. Selecione a pasta 'Obsidian'..."
    mkdir -p "$MOUNT_POINT"
    mount -t ios . "$MOUNT_POINT"
fi

if [ ! -d "$REPO_DIR/.git" ]; then
    echo "Erro: Repositório Git não encontrado em $REPO_DIR"
    exit 1
fi

cd "$REPO_DIR"

# Garante que diferenças de permissão do bridge iOS não sujem o diff
git config core.fileMode false

echo ">>> Baixando alterações remotas (pull --rebase)..."
git pull --rebase --autostash

echo ">>> Verificando alterações locais..."
if [ -n "$(git status --porcelain)" ]; then
    git add -A
    TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")
    git commit -m "vault backup (iOS): $TIMESTAMP"
    echo ">>> Enviando para o GitHub (push)..."
    git push
    echo ">>> Sincronização concluída com sucesso!"
else
    echo ">>> Nenhuma alteração local para enviar."
fi
EOF

chmod +x /usr/local/bin/sync-obsidian
```

Use code with caution.

2. Como usar

Agora, de qualquer diretório no iSH, basta digitar:

sh

```
sync-obsidian
```

Use code with caution.

O que o script previne no iOS

- **Volume desmontado em segundo plano:** O `mount | grep` detecta se o iOS encerrou o processo do iSH e chama `mount -t ios` automaticamente antes de mexer no Git.
- **Conflitos simples de edição:** O `--rebase --autostash` no `git pull` guarda alterações locais pendentes, puxa commits que você fez no Fedora e reaplica suas notas do celular por cima sem criar _merge commits_ desnecessários.
- **Arquivos internos do Obsidian (`.obsidian/workspace.json`):** O Obsidian altera arquivos de estado de janela toda vez que você abre o app. Se isso gerar conflitos frequentes entre o Fedora e o iOS, vale adicionar `.obsidian/workspace*.json` ao seu `.gitignore`.

Se você quiser deixar o fluxo ainda mais prático, posso mostrar como:

Configurar o **app Atalhos (Shortcuts) do iOS** para disparar o `sync-obsidian` com um toque ou ao fechar o ObsidianDefinir quais arquivos da pasta **`.obsidian/`** ignorar no `.gitignore` para evitar conflitos entre o iOS e o desktop