
https://share.google/aimode/kFy9vKKXxVwTMFRvG


- how to install ish iphone oh my zsh

==Para instalar o [iSH](https://github.com/ish-app/ish) no iPhone e configurar o **Oh My Zsh** dentro do ambiente Alpine Linux dele, siga estes passos:== [[1](https://jonathansblog.co.uk/linux-shell-iphone-ish), [2](https://www.wpjeos.no/zsh-and-oh-my-zsh-on-ios-ipad-and-iphone-with-alpine-linus-and-ish/), [3](https://www.youtube.com/watch?v=J7noYTfKfvU&vl=pt-BR&t=27)]

1. Instale o iSH no iPhone

2. Abra a App Store no iPhone e pesquise por **iSH Shell**.
3. Baixe e abra o aplicativo para iniciar o terminal Alpine Linux. [[1](https://jonathansblog.co.uk/linux-shell-iphone-ish), [2](https://www.youtube.com/watch?v=J7noYTfKfvU&vl=pt-BR&t=27)]

4. Instale o Zsh e as dependências no iSH

Como o iSH usa o Alpine Linux (com `apk`), instale o `zsh`, `git`, `curl` e `wget`: [[1](https://www.wpjeos.no/zsh-and-oh-my-zsh-on-ios-ipad-and-iphone-with-alpine-linus-and-ish/)]

sh

```
apk update
apk add zsh git curl wget
```

Use code with caution.

3. Instale o Oh My Zsh

Execute o instalador oficial via `curl`: [[1](https://ohmyz.sh/)]

sh

```
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
```

Use code with caution.

Quando perguntar se você quer mudar o shell padrão para `zsh`, confirme.

4. Garanta que o Zsh abra por padrão no iSH

Em alguns ambientes do iSH, alterar apenas o shell padrão pode não abrir o `zsh` automaticamente no próximo login. Para garantir: [[1](https://www.reddit.com/r/ish/comments/k0uel2/replace_your_ish_shellash_with_oh_my_zsh_shell_by/)]

- Você pode editar `/etc/passwd` trocando `/bin/ash` por `/bin/zsh` na linha do seu usuário (`root`), **ou**adicionar `exec zsh` no seu `~/.profile`.
- Reinicie o shell (`exit` e abra o app novamente) e confirme com `echo $SHELL` e `zsh --version`. [[1](https://github.com/ohmyzsh/ohmyzsh/wiki/Installing-ZSH), [2](https://www.reddit.com/r/ish/comments/k0uel2/replace_your_ish_shellash_with_oh_my_zsh_shell_by/), [3](https://www.wpjeos.no/zsh-and-oh-my-zsh-on-ios-ipad-and-iphone-with-alpine-linus-and-ish/)]

Se você usa temas que exigem ícones ou glifos especiais no prompt, lembre-se de que temas muito pesados ou fontes ausentes podem causar detalhes visuais no iSH. [[1](https://github.com/ish-app/ish/issues/1361), [2](https://www.wpjeos.no/zsh-and-oh-my-zsh-on-ios-ipad-and-iphone-with-alpine-linus-and-ish/)]

Veja como instalar e personalizar o Oh My Zsh no terminal:

Se quiser ajustar o ambiente, me diga:

- **Temas ou plugins** específicos que você pretende usar (ex.: `git`, `zsh-autosuggestions`, `powerlevel10k`)
- Se você vai usar o iSH principalmente para **SSH** em servidores ou para **scripts locais**

Assim eu posso te indicar configurações mais leves para o desempenho do iSH.