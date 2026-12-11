# Bitwarden

[**Bitwarden**](https://bitwarden.com/) 

- Research

[https://share.google/aimode/kSJh0rBkaZA1Nff2l](https://share.google/aimode/kSJh0rBkaZA1Nff2l)

**Não, o Keeper e o 1Password não possuem planos gratuitos para times** (apenas testes grátis de 14 a 30 dias). Entre os três, **apenas o Bitwarden oferece um plano gratuito com compartilhamento**, mas ele é limitado a **no máximo 2 usuários**. [[1](https://bitwarden.com/help/about-organizations/), [2](https://1password.com/pt/compare/bitwarden-vs-1password), [3](https://www.keepersecurity.com/get-keeper.html), [4](https://www.keepersecurity.com/team-password-manager/), [5](https://bitwarden.com/pt-br/pricing/)]

A realidade dos planos gratuitos e opções de entrada para equipes nesses três serviços funciona da seguinte maneira:

**1. Keeper (Onde você já tem familiaridade)**

- **Plano Gratuito.** Existe apenas para uso individual básico (1 dispositivo móvel, limite de 10 senhas salvas) e **não inclui extensão de navegador nem compartilhamento**.
- **Opção para times.** O plano de entrada é o *Business Starter*, que exige um mínimo de 5 usuários com cobrança anual. [[1](https://www.keepersecurity.com/pricing/business-and-enterprise.html), [2](https://help.keeper.io/article/255-whats-included-in-the-free-plan), [3](https://www.keepersecurity.com/team-password-manager/)]

**2. Bitwarden (Melhor opção gratuita e de baixo custo)**

- **Plano Gratuito (Organização Free).** Permite que **2 usuários** criem uma organização gratuita para compartilhar senhas e notas ilimitadas em até **2 coleções** (pastas compartilhadas). Inclui extensões para todos os navegadores sem custo. [[1](https://translate.google.com/translate?u=https://bitwarden.com/help/password-manager-plans/&hl=pt&sl=en&tl=pt&client=sge), [2](https://bitwarden.com/pt-br/pricing/), [3](https://bitwarden.com/help/about-organizations/)]
- **Alternativa barata para até 6 pessoas.** Se o seu time tiver entre 3 e 6 pessoas, muitas equipes pequenas optam pelo plano [**Bitwarden Families**](https://bitwarden.com/pt-br/pricing/) (cerca de US$ 3,99/mês no total, cobrado anualmente), que libera compartilhamento e coleções ilimitadas para até 6 usuários. [[1](https://bitwarden.com/pt-br/pricing/)]

**3. 1Password**

- **Plano Gratuito.** Não existe. Ele oferece apenas um teste gratuito de 14 dias.
- **Opção para times.** O plano *Teams Starter Pack* tem valor fixo (cerca de US$ 24,95/mês no plano anual) e cobre até 10 membros. [[1](https://1password.com/pt/pricing/business), [2](https://www.usecarly.com/blog/1password-pricing/), [3](https://1password.com/pt/compare/bitwarden-vs-1password)]

---

**Resumo comparativo (Foco em planos gratuitos/entrada)**

| **Ferramenta** | **Tem plano grátis para time?** | **Limite do plano grátis** | **Plano pago mais barato para equipe** |
| --- | --- | --- | --- |
| **Bitwarden** | **Sim (parcial)** | Até **2 usuários** e 2 pastas compartilhadas | ~US$ 3,99/mês (até 6 usuários no plano *Families*) |
| **Keeper** | **Não** | Apenas 1 usuário (só celular, sem navegador) | A partir de ~US$ 2/usuário/mês (mínimo de 5 usuários) |
| **1Password** | **Não** | Apenas teste grátis de 14 dias | US$ 24,95/mês (pacote fixo para até 10 usuários) |

Para eu te ajudar a definir o melhor caminho sem gastar à toa, me diga:

- **Quantas pessoas** exatamente precisam acessar as senhas hoje?
- Vocês têm alguém técnico no time caso queiram avaliar uma opção **100% gratuita e auto-hospedada** (como o Vaultwarden, compatível com as extensões do Bitwarden)?

- No Bitwarden posso iniciar com o plano família e depois mudar para o plano team?

**Sim, você pode iniciar no plano Família e fazer o upgrade para o plano Teams a qualquer momento** sem perder suas senhas ou configurações. [[1](https://bitwarden.com/help/about-organizations/)]

Como ambos funcionam sob a estrutura de "Organização" no [**Bitwarden**](https://bitwarden.com/pt-br/help/about-organizations/), a transição é feita diretamente pelo painel administrativo.

**Como funciona a mudança**

- **Caminho no painel.** Basta acessar o cofre pela web, entrar no **Console de Administração** da sua organização, ir em **Faturamento → Assinatura** e clicar em **Atualizar plano** (*Upgrade plan*). [[1](https://bitwarden.com/help/about-organizations/)]
- **Preservação dos dados.** Todas as coleções (pastas compartilhadas), senhas, notas e membros já cadastrados são mantidos intactos na migração.
- **Cobrança proporcional.** Ao mudar do plano anual Família para o Teams no meio do ciclo, o sistema calcula o crédito restante da sua assinatura atual e abate no valor da nova fatura.

**Pontos de atenção antes de escolher esse caminho**

- **Sem novo período de teste.** Ao fazer o upgrade de uma organização já existente, você não recebe os 14 dias de teste grátis do plano Teams (o teste só vale ao criar uma organização do zero). [[1](https://bitwarden.com/help/about-organizations/)]
- **Apenas subida de nível.** O Bitwarden permite subir de plano (Free → Families → Teams → Enterprise), mas não permite fazer o caminho inverso (downgrade) automaticamente pelo painel sem recriar a organização. [[1](https://bitwarden.com/help/about-organizations/)]
- **Limitações temporárias no Família.** Enquanto estiver no plano Família, você terá o limite de **6 usuários** e não terá recursos corporativos como logs de auditoria (quem acessou qual senha), grupos de usuários ou controle granular de permissões por equipe. [[1](https://bitwarden.com/pt-br/pricing/), [2](https://bitwarden.com/help/password-manager-plans/)]

Se você quiser ajuda para estruturar essa migração ou avaliar se vale a pena começar direto no Teams, me diga:

- Você precisa de **logs de auditoria** (saber quem viu ou alterou cada senha)?
- Qual é a **previsão de crescimento** do time nos próximos meses?