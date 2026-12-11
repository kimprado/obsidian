# Implementação Elm - WebComponents

[https://share.google/aimode/38AbUeezfdwTtVhvJ](https://share.google/aimode/38AbUeezfdwTtVhvJ)

[https://share.google/aimode/kOxCvl3mtXpHQqkWP](https://share.google/aimode/kOxCvl3mtXpHQqkWP)

[https://share.google/aimode/U3PzanXBl5N43RWQF](https://share.google/aimode/U3PzanXBl5N43RWQF)

Me dê o exemplo completo do reador e do carregamento No roteador ou no ponto de entrada do seu Shell (seja ele feito em JS puro

**Aqui está o exemplo prático e completo do ponto de entrada e do sistema de roteamento do seu Shell escrito em JavaScript Puro (Vanilla JS)**.

Este exemplo usa a API nativa do navegador para criar URLs limpas (HTML5 History API), faz o **Lazy Load** assíncrono dos microfrontends Elm hospedados no Traefik (através do Module Federation) e gerencia o *fallback* caso o componente demore para carregar ou dê erro.

**1. O Roteador do Shell (`src/router/index.js`)**

Este arquivo gerencia a tabela de rotas. O segredo aqui é que para as rotas administrativas e do app do cliente, ele dispara o `import()` dinâmico mapeado no Module Federation do Vite.

**javascript**

```
// Configuração das rotas do Shellconstroutes = {'/': {title:'Home - Shell',render: () =>`
      <div class="hero">
        <h1>Bem-vindo à Plataforma Principal</h1>
        <p>Este conteúdo é renderizado nativamente pelo Shell.</p>
      </div>
    `
  },'/admin': {title:'Painel Admin',// Função assíncrona que faz o download do MFE sob demandarender:async () => {try {// Exibe um feedback visual de carregamento
        showLoading(true);// Importa o componente do MFE Admin via Module Federation através do proxy do Traefik// Isso executa o JavaScript remoto e registra o Custom Element <elm-microfrontend-admin>awaitimport('adminRemote/Component');

        showLoading(false);// Retorna a tag do Custom Element Elm populada com os dados/flags necessáriosreturn`<elm-microfrontend-admin user-name="Administrador Global"></elm-microfrontend-admin>`;
      }catch (error) {
        console.error('Erro ao carregar o microfrontend Admin:', error);
        showLoading(false);return`<div class="error-box">Não foi possível carregar o módulo de Administração. Tente novamente mais tarde.</div>`;
      }
    }
  },'/app': {title:'Minha Área',render:async () => {try {
        showLoading(true);// Importa o MFE do App do Clienteawaitimport('appRemote/Component');

        showLoading(false);return`<elm-microfrontend-app user-name="Cliente VIP"></elm-microfrontend-app>`;
      }catch (error) {
        console.error('Erro ao carregar o microfrontend App:', error);
        showLoading(false);return`<div class="error-box">Ocorreu um erro ao carregar o aplicativo.</div>`;
      }
    }
  }
};// Elementos auxiliares de UI globais controlados pelo ShellfunctionshowLoading(visible) {constloader = document.getElementById('global-loader');if (loader) loader.style.display = visible ?'block' :'none';
}// Função principal do Roteadorexportasyncfunctionrouter() {constpath = window.location.pathname;// Fallback para rota não encontrada (404)constroute = routes[path] || {title:'404 - Não Encontrado',render: () =>`<h1>Página não encontrada</h1><a href="/" data-link>Voltar para a Home</a>`
  };

  document.title = route.title;// Resolve o HTML (espera o import assíncrono terminar se for um MFE)constviewContent =await route.render();// Injeta o conteúdo na área principal do ShellconstcontentArea = document.getElementById('content-area');if (contentArea) {
    contentArea.innerHTML = viewContent;
  }
}
```

Use o código com cuidado.

**2. O Ponto de Entrada do Shell (`src/main.js`)**

Este arquivo inicializa a aplicação, intercepta os cliques em links normais para evitar o recarregamento total da página (reforçando o comportamento de Single Page Application) e escuta eventos enviados pelos microfrontends Elm.

**javascript**

```
import {router }from'./router/index.js';// Inicialização quando o DOM estiver pronto
document.addEventListener('DOMContentLoaded', () => {// 1. Captura cliques globais para navegação via History API (URLs Limpas)
  document.body.addEventListener('click', (e) => {// Intercepta apenas elementos com o atributo 'data-link'if (e.target.matches('[data-link]')) {
      e.preventDefault();consthref = e.target.getAttribute('href');// Atualiza a URL no navegador sem recarregar a página
      window.history.pushState(null,null, href);// Executa o roteador para atualizar a tela
      router();
    }
  });// 2. Trata o botão de "Voltar" / "Avançar" do navegador
  window.addEventListener('popstate', router);// 3. Captura Custom Events vindos dos Microfrontends Elm// Graças ao Event Bubbling, o Shell consegue ouvir eventos disparados lá de dentro
  document.body.addEventListener('elm-message', (event) => {
    console.log('--- Evento interceptado pelo Shell ---');
    console.log('Origem do Microfrontend:', event.target.tagName);
    console.log('Dados enviados pelo Elm:', event.detail);// Exemplo de ação global: você pode atualizar um estado do Shell, redirecionar, etc.if (event.detail.action ==='LOGOUT') {
      window.location.href ='/login';
    }
  });// Executa o roteador pela primeira vez no carregamento da página
  router();
});
```

Use o código com cuidado.

**3. A Estrutura do Layout Principal (`index.html`)**

O HTML do seu Shell serve de moldura. Ele provê a estrutura de navegação global e define onde os microfrontends serão encaixados e o feedback visual de carregamento.

**html**

```
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Shell Enterprise</title>
  <style>
    /* Estilos estruturais mínimos */
    body { font-family: sans-serif; margin:0; display: flex; }
    #sidebar { width:250px; background: #2c3e50; color: white; height:100vh; padding:20px; }
    #sidebar a { color: #ecf0f1; display: block; margin:15px0; text-decoration: none; }
    #main-layout { flex:1; display: flex; flex-direction: column; }
    #content-area { padding:40px; flex:1; }
    #global-loader { display: none; background: #f39c12; color: white; padding:10px; text-align: center; }
    .error-box { padding:20px; background: #f8d7da; color: #721c24; border:1px solid #f5c6cb; }
  </style>
</head>
<body><!-- Menu de Navegação Global (Shell) -->
  <nav id="sidebar">
    <h2>Shell App</h2>
    <a href="/" data-link>Início</a>
    <a href="/admin" data-link>Painel Admin (Elm)</a>
    <a href="/app" data-link>Minha Área (Elm)</a>
  </nav>

  <div id="main-layout"><!-- Indicador de Carregamento Assíncrono -->
    <div id="global-loader">Carregando módulo remoto...</div><!-- Container onde os Microfrontends em Elm serão injetados pelo roteador -->
    <main id="content-area"></main>
  </div><!-- Ponto de Entrada JavaScript do Shell -->
  <script type="module" src="/src/main.js"></script>
</body>
</html>
```

Use o código com cuidado.

**🎯 Como o Elm conversa com esse Roteador?**

Lembre-se que no arquivo `elm-microfrontend.js` do seu MFE (visto nos passos anteriores), o seu Custom Element foi registrado no navegador e configurado para repassar as mensagens do Elm usando `this.dispatchEvent(new CustomEvent('elm-message', ...))`.

Ao navegar para `/admin`, o roteador baixa esse arquivo, monta a tag `<elm-microfrontend-admin>` na tela, e qualquer clique em botões dentro do app Elm que acione um `Port` de saída será escutado perfeitamente pelo `document.body.addEventListener('elm-message')` configurado no seu `main.js`.

Como você está usando rotas limpas do HTML5 (ex: `/admin`), se o usuário atualizar a página (`F5`) nessa rota, o navegador vai pedir o arquivo diretamente ao **Traefik**. Para evitar erros de 404, os servidores web (Nginx) internos dos seus containers precisam estar configurados para redirecionar essas requisições.

Se quiser, posso fornecer:

- A **configuração do arquivo `nginx.conf`** para o Shell e para os Microfrontends realizarem esse fallback com sucesso.
- Detalhes de como **passar tokens de autenticação JWT** do Shell para as `flags` do Elm no momento do roteamento.

Qual desses tópicos seria mais útil para avançarmos na sua infraestrutura?

- A configuração do arquivo nginx.conf para o Shell e para os Microfrontends realizarem esse fallback com sucesso.
• Detalhes de como passar tokens de autenticação JWT do Shell para as flags do Elm no momento do roteamento.

Aqui está a solução completa para blindar a infraestrutura dos seus servidores web internos e gerenciar a autenticação e passagem de tokens JWT do Shell para o ecossistema Elm.

---

**1. Configurações do Nginx (`nginx.conf`)**

Como o Traefik apenas encaminha as requisições baseando-se no `PathPrefix`, o **Nginx dentro de cada container** precisa saber lidar com rotas de Single Page Application (SPA). Se um usuário der `F5` em `://meuapp.com`, o Nginx do MFE Admin precisa interceptar isso e responder com o `index.html` correto.

**A) Nginx do Shell (`shell/nginx.conf`)**

O Shell atua na raiz do site. Qualquer rota que não seja um arquivo estático real (como uma imagem ou um arquivo JS) deve reverter para o `index.html` do Shell.

**nginx**

```
server {
    listen 80;
    server_name localhost;

    location / {
        root   /usr/share/nginx/html;
        index  index.html index.htm;
        # Tenta servir a URL como arquivo, depois como pasta.
        # Se falhar, entrega o index.html para o roteador JS do Shell resolver no client-side
        try_files $uri $uri/ /index.html;
    }

    # Cache agressivo para assets compilados do Vite
    location /assets/ {
        root /usr/share/nginx/html;
        expires 1y;
        add_header Cache-Control "public, no-transform";
    }
}
```

Use o código com cuidado.

**B) Nginx do Microfrontend Admin (`mfe-admin/nginx.conf`)**

Como esse microfrontend está hospedado sob a subpasta `/admin/` (definida na propriedade `base` do Vite), os arquivos estarão fisicamente na pasta `/usr/share/nginx/html/admin/`.

**nginx**

```
server {
    listen 80;
    server_name localhost;

    # O bloco precisa bater com o PathPrefix do Traefik
    location /admin {
        root   /usr/share/nginx/html;
        index  index.html index.htm;
        # Se o usuário der F5 em /admin/usuarios, reverte para o index do sub-app admin
        try_files $uri $uri/ /admin/index.html;

        # Garante cabeçalhos de CORS caso o Shell precise ler manifestos de outra origem
        add_header 'Access-Control-Allow-Origin' '*' always;
    }
}
```

Use o código com cuidado.

*(Para o `mfe-app`, use exatamente a mesma lógica, apenas substituindo `/admin` por `/app`).*

---

**2. Passando o Token JWT do Shell para as Flags do Elm**

O Shell é o proprietário do estado de autenticação (geralmente armazenado no `localStorage` ou `sessionStorage`). No momento em que o roteador do Shell instancia a tag do Custom Element, ele deve injetar esse token de duas maneiras complementares: **via atributo HTML** (para inicialização/flags) e **via propriedades reativas** (caso o token mude enquanto o app está aberto).

**Passo A: O Roteador do Shell injetando o Token**

Modifique o arquivo de rotas do seu Shell (`src/router/index.js`) para capturar o token e passá-lo dinamicamente na string do HTML ou como atributo do nó:

**javascript**

```
// Exemplo extraído do router do Shell'/admin': {
  title:'Painel Admin',
  render:async () => {try {
      showLoading(true);awaitimport('adminRemote/Component');
      showLoading(false);// 1. Recupera o JWT armazenado de forma segura pelo Shellconst token = localStorage.getItem('auth_token') ||'';// 2. Injeta o token como um atributo customizado (ex: auth-token)return`<elm-microfrontend-admin user-name="Admin" auth-token="${token}"></elm-microfrontend-admin>`;
    }catch (error) {
      showLoading(false);return`<div class="error-box">Erro ao carregar o módulo.</div>`;
    }
  }
}
```

Use o código com cuidado.

**Passo B: O Custom Element lendo e convertendo para Flags (`elm-microfrontend.js`)**

No Web Component do Microfrontend, você lê o atributo recebido e o repassa ao objeto `flags` exigido pelo Elm.

**javascript**

```
import {Elm }from'./src/Main.elm';classElmMicrofrontendAdminextends HTMLElement {connectedCallback() {constmountPoint = document.createElement('div');this.appendChild(mountPoint);// 1. Coleta os atributos passados pelo ShellconstnameAttr =this.getAttribute('user-name') ||'Visitante';consttokenAttr =this.getAttribute('auth-token') ||'';// 2. Injeta o JWT diretamente na inicialização do Elmthis.app = Elm.Main.init({node: mountPoint,flags: {name: nameAttr,token: tokenAttr// O Elm receberá isso no Init do Model
      }
    });// Mapeamento de ports omitido por brevidade...
  }
}

customElements.define('elm-microfrontend-admin', ElmMicrofrontendAdmin);
```

Use o código com cuidado.

**Passo C: Recebendo o Token no Elm (`Main.elm`)**

No Elm, mapeie o registro de entrada adicionando o campo `token` no seu tipo `Flags`. A partir deste momento, o Elm terá o token salvo no `Model` para realizar requisições HTTP autenticadas utilizando o cabeçalho `Authorization: Bearer <token>`.

**elm**

```
type alias Flags =
    { name : String
    , token : String -- O JWT entra por aqui de forma tipada
    }

type alias Model =
    { name : String
    , token : String
    }

init : Flags -> ( Model, Cmd Msg )
init flags =
    ( { name = flags.name, token = flags.token }
    , Cmd.none
    )
```

Use o código com cuidado.

---

**Resumo do Fluxo de Autenticação**

1. O usuário faz login no **Shell**. O Shell guarda o JWT no `localStorage`.
2. O usuário clica em `/admin`. O roteador do Shell faz o download do MFE.
3. O Shell cria a tag `<elm-microfrontend-admin auth-token="XYZ...">`.
4. O JavaScript do MFE captura o atributo e inicializa o runtime do Elm passando o token via `flags`.
5. O Elm armazena o token no seu `Model` interno e o anexa a todas as requisições de API geradas por ele.

Se quiser dar o próximo passo na robustez dessa arquitetura, me avise se você precisa de:

- O exemplo de **como atualizar o token dentro do Elm** caso ele expire, sem precisar recarregar o Custom Element (via Ports de entrada).
- O arquivo **Dockerfile multi-stage** otimizado para buildar o Vite + Elm e expor o Nginx configurado.

Me conte quais dessas pendências são mais prioritárias para o seu projeto.

O arquivo Dockerfile multi-stage otimizado para buildar o Vite + Elm e expor o Nginx configurado.

Aqui está **o modelo completo e otimizado de um Dockerfile multi-stage para o seu Microfrontend Elm**.

Ele é dividido em duas etapas: a primeira utiliza o Node.js para instalar as dependências necessárias (incluindo o binário do Elm) e compilar o bundle via Vite; a segunda utiliza uma imagem leve do Nginx para servir os arquivos estáticos na subpasta correta, consumindo o arquivo `nginx.conf` customizado que criamos anteriormente.

**1. O Dockerfile (`mfe-admin/Dockerfile`)**

Este arquivo deve ser colocado na raiz do repositório do seu microfrontend (ex: no diretório `mfe-admin`).

**dockerfile**

```
# ==========================================# Etapa 1: Build (Ambiente de Compilação)# ==========================================FROM node:20-alpine AS build-stageWORKDIR /app# Instala ferramentas necessárias do sistema para o binário do Elm (se necessário em plataformas Alpine)RUN apkadd --no-cache curl# Copia os manifestos de dependências do Node e do ElmCOPY package*.json ./COPY elm.json ./# Instala as dependências do ecossistema Node (Vite, Plugins, etc.)# Nota: O pacote 'elm' nas dependências do package.json baixará o binário do Elm automaticamenteRUN npm ci# Copia o restante do código-fonte do projetoCOPY . .# Executa o build do Vite (que compilará o Elm internamente usando o vite-plugin-elm)RUN npmrun build# ==========================================# Etapa 2: Runtime (Servidor Web Nginx)# ==========================================FROM nginx:1.25-alpine AS production-stage# Remove a configuração padrão do Nginx para evitar conflitosRUN rm /etc/nginx/conf.d/default.conf# Copia a nossa configuração customizada do Nginx para o suporte a SPA e subrotasCOPY nginx.conf /etc/nginx/conf.d/mfe-admin.conf# CRUCIAL: Limpa o diretório padrão e cria a estrutura de subpasta esperada pelo Traefik (/admin)RUN rm -rf /usr/share/nginx/html/* && mkdir -p /usr/share/nginx/html/admin# Copia os arquivos gerados no build para dentro da subpasta /admin# O Vite, configurado com `base: '/admin/'`, joga os assets na pasta 'dist' por padrãoCOPY --from=build-stage /app/dist /usr/share/nginx/html/admin# Expõe a porta interna do containerEXPOSE80# Inicializa o Nginx em modo de primeiro plano (foreground) para o Docker monitorarCMD ["nginx","-g","daemon off;"]
```

Use o código com cuidado.

---

**2. Lembrete das configurações de apoio**

Para que esse Dockerfile funcione perfeitamente de primeira, certifique-se de que no seu `package.json` o comando de build esteja mapeado corretamente para o Vite:

**json**

```
{"scripts": {"dev":"vite","build":"vite build"
  },"dependencies": {"elm":"^0.19.1-6"
  },"devDependencies": {"@originjs/vite-plugin-federation":"^1.3.5","vite":"^5.0.0","vite-plugin-elm":"^3.0.0"
  }
}
```

Use o código com cuidado.

E garanta que o arquivo `nginx.conf` (conforme estruturado no passo anterior) esteja na mesma pasta que este `Dockerfile`, permitindo que o comando `COPY nginx.conf ...` seja executado com sucesso.

---

**Benefícios dessa abordagem de Build:**

- **Imagens de produção ultra-leves:** O container final conterá apenas o binário do Nginx e os arquivos compilados (JS puro, HTML e CSS). O runtime do Node, o compilador do Elm e os arquivos `.elm` originais ficam para trás na primeira etapa, reduzindo drasticamente o tamanho da imagem e a superfície de vulnerabilidades de segurança.
- **Isolamento de Infraestrutura:** O `mfe-app` seguirá exatamente essa mesma receita de Dockerfile, mudando apenas os caminhos de `/admin` para `/app` no arquivo de configuração do Nginx e na linha do `mkdir/COPY` do Dockerfile.

Com a infraestrutura de deploy, roteamento e autenticação inicial desenhada, o fluxo básico está coberto. Gostaria de ver o exemplo de **como renovar o token JWT via Ports** (comunicação contínua do Shell para o Elm em tempo de execução) ou prefere focar em alguma **estratégia de compartilhamento de estilos (CSS/Tailwind)** entre o Shell e esses microfrontends?

alguma estratégia de compartilhamento de estilos (CSS/Tailwind) entre o Shell e esses microfrontends?

Compartilhar estilos em microfrontends, especialmente misturando o ecossistema moderno do JavaScript (onde impera o Tailwind) com o runtime isolado do Elm, **exige cuidado para evitar vazamento de escopo (um MFE quebrar o layout do outro) e overhead de performance (carregar o Tailwind três vezes na página)**.

As três principais estratégias para o seu cenário são:

---

**1. Tailwind Dinâmico com Camada de Resiliência (A mais recomendada)**

Se você utiliza Tailwind tanto no Shell quanto nos microfrontends, a melhor estratégia é **gerar os arquivos CSS de forma independente no build de cada projeto**, mas compartilhar um **Design System comum via NPM/Git**.

- **Como funciona:** Você cria um repositório centralizado ou pasta compartilhada contendo apenas o arquivo `tailwind.config.js` (com as cores da marca, fontes, espaçamentos e tokens). O Shell, o `/admin` e o `/app` importam esse arquivo de configuração no momento do build.
- **O Isolamento:** Para evitar conflitos de classes globais ou heranças indesejadas, você configura o Tailwind dos microfrontends para usar um **prefixo exclusivo**.
    - No `tailwind.config.js` do MFE Admin:
        
        **javascript**
        
        ```
        module.exports = {prefix:'tw-admin-',// Todas as classes viram: tw-admin-bg-blue-500, tw-admin-flex// ...
        }
        ```
        
        Use o código com cuidado.
        
- **Vantagem:** O Elm compila apenas classes puras no seu HTML gerado. Usar o prefixo garante que, mesmo que o MFE utilize uma versão ligeiramente diferente do Tailwind, ele nunca afetará os botões do Shell.

---

**2. Encapsulamento Nativo com Shadow DOM**

O Elm se integra perfeitamente com o Shadow DOM dentro de Custom Elements. Esta é a abordagem ideal se você deseja **isolamento matemático total**, onde nenhum CSS externo encosta no Elm e nenhum CSS do Elm vaza para o Shell.

- **Como funciona:** No seu arquivo JavaScript do Custom Element (`elm-microfrontend.js`), você inicializa o componente anexando um `shadowRoot`.
- **Injeção do CSS:** O Vite precisa ser configurado para entregar o CSS compilado como uma string, que você injeta diretamente dentro do Shadow DOM.

Veja o exemplo prático de adaptação do seu Custom Element:

**javascript**

```
import {Elm }from'./src/Main.elm';// O sufixo '?inline' diz ao Vite para carregar o CSS compilado como string, em vez de injetar na tag <head> globalimportstylesfrom'./src/style.css?inline';classElmMicrofrontendAdminextends HTMLElement {connectedCallback() {// 1. Cria o Shadow DOM no modo abertoconstshadow =this.attachShadow({mode:'open' });// 2. Cria uma tag <style> com o Tailwind gerado para este MFEconststyleTag = document.createElement('style');
    styleTag.textContent = styles;// 3. Cria o ponto de ancoragem para o ElmconstmountPoint = document.createElement('div');// 4. Injeta ambos DENTRO do isolamento do Shadow DOM
    shadow.appendChild(styleTag);
    shadow.appendChild(mountPoint);// 5. Inicializa o Elmthis.app = Elm.Main.init({node: mountPoint,flags: {name:this.getAttribute('user-name') ||'Visitante' }
    });
  }
}

customElements.define('elm-microfrontend-admin', ElmMicrofrontendAdmin);
```

Use o código com cuidado.

- **Vantagem:** Isolamento absoluto de CSS nível navegador.
- **Desvantagem:** O Shadow DOM bloqueia fontes globais e estilos herdados (como o reset padrão `box-sizing: border-box`). Tudo que o MFE precisar usar deve ser empacotado explicitamente no arquivo `style.css` dele.

---

**3. Utility-First Global (Shared Stylesheet)**

Se você tem controle total sobre o ecossistema e quer o **menor bundle size possível**, pode optar por carregar o Tailwind apenas uma vez.

- **Como funciona:** O Shell carrega uma versão massiva do Tailwind contendo todas as classes utilitárias possíveis (ou um kit de utilitários corporativo pré-compilado). Os microfrontends Elm não compilam nenhum CSS; eles simplesmente usam as strings de classe padrão do Tailwind (ex: `div [ class "flex items-center p-4 bg-white" ] []`) assumindo que o ambiente global vai renderizá-las.
- **Vantagem:** Os microfrontends Elm ficam incrivelmente leves, pois carregam apenas o JS lógico.
- **Desvantagem:** Risco de o Elm usar uma classe utilitária que o script de *Purge* do Shell removeu por não saber que o MFE precisava dela. Para mitigar isso, você precisa apontar o caminho dos arquivos `.elm` dos MFEs dentro do arquivo `tailwind.config.js` do Shell para que ele escaneie as classes antes de limpar o CSS.

---

**Resumo da Decisão**

| **Abordagem** | **Quando Escolher?** | **Complexidade** | **Impacto no Bundle** |
| --- | --- | --- | --- |
| **1. Prefixo Tailwind** | Padrão de mercado para ecossistemas Vite. Seguro e fácil de configurar. | Baixa | Médio (Cada MFE tem seu mini-bundle de CSS). |
| **2. Shadow DOM** | Segurança estrita de design. Ideal se os times forem 100% agnósticos. | Média | Médio-Alto (Duplica o core do Tailwind no Shadow Root). |
| **3. CSS Global** | Foco extremo em performance e aplicações mobile/baixo consumo de dados. | Alta (Exige sincronia de builds). | Mínimo (Zero overhead nos MFEs). |

Para ajustar o design dos seus microfrontends, você prefere focar em **isolar completamente o CSS atual** usando a estratégia de **Shadow DOM**, ou prefere criar um **repositório compartilhado de tokens** para unificar as cores e fontes via **Tailwind com Prefixo**? Me avise para estruturarmos a configuração exata do Vite para o modelo escolhido.

Tailwind com Prefixo

A estratégia de **Tailwind com Prefixo** **é a mais equilibrada para o ecossistema Vite + Elm**. Ela garante que cada microfrontend gere apenas o CSS que realmente utiliza, sem o risco de sobrescrever estilos do Shell ou de outros componentes (como reset de botões, inputs ou fontes).

Aqui está o passo a passo prático de como configurar o Tailwind com prefixo nos seus repositórios, integrando o build com o Vite e aplicando as classes no Elm.

---

**1. Configurando o Microfrontend (`mfe-admin`)**

No repositório do seu microfrontend, instale o Tailwind CSS e seus componentes complementares:

**bash**

```
npm install tailwindcss postcss autoprefixer --save-dev
npx tailwindcss init -p
```

Use o código com cuidado.

Isso gerará os arquivos `tailwind.config.js` e `postcss.config.js`.

**A) O arquivo `tailwind.config.js` (O pulo do gato está no `prefix`)**

Edite o arquivo de configuração para adicionar o prefixo exclusivo deste módulo e ensinar o Tailwind a **escanear os arquivos `.elm`** em busca de classes:

**javascript**

```
/** @type {import('tailwindcss').Config} */exportdefault {// 1. ADICIONE O PREFIXO: Todas as classes geradas precisarão desse inícioprefix:'tw-admin-',// 2. ESCANEAMENTO: Diz ao Tailwind para ler a sintaxe do Elmcontent: ["./index.html","./elm-microfrontend.js","./src/**/*.elm",// Captura todas as strings dentro dos arquivos Elm
  ],theme: {extend: {// Aqui você pode importar ou estender o tema padrão da sua empresa (ex: cores, fontes)
    },
  },plugins: [],
}
```

Use o código com cuidado.

**B) O arquivo de CSS de Entrada (`src/style.css`)**

Crie ou edite o arquivo CSS principal do seu microfrontend injetando as diretivas do Tailwind:

**css**

```
@tailwind base;@tailwind components;@tailwind utilities;/* Se precisar de estilos CSS puros específicos do Admin, coloque-os aqui */
```

Use o código com cuidado.

**C) O arquivo `postcss.config.js`**

Certifique-se de que o PostCSS (usado pelo Vite por baixo dos panos) está configurado para rodar o Tailwind:

**javascript**

```
exportdefault {plugins: {tailwindcss: {},autoprefixer: {},
  },
}
```

Use o código com cuidado.

---

**2. Consumindo no Código Elm (`Main.elm`)**

Como o Tailwind foi configurado com o prefixo `tw-admin-`, você deve utilizá-lo **diretamente nas strings de atributos de classe** dentro do Elm.

**elm**

```
module Main exposing (main)

import Html exposing (Html, button, div, h3, text)
import Html.Attributes exposing (class)
import Html.Events exposing (onClick)

-- Exemplo da View usando as classes utilitárias prefixadas
view : Model -> Html Msg
view model =
    -- O container usa 'tw-admin-' na frente de cada classe do Tailwind
    div [ class "tw-admin-p-6 tw-admin-bg-white tw-admin-rounded-lg tw-admin-shadow-md tw-admin-border tw-admin-border-gray-200" ]
        [ h3 [ class "tw-admin-text-xl tw-admin-font-bold tw-admin-text-gray-900 tw-admin-mb-4" ]
            [ text ("Painel Admin: " ++ model.name) ]
        , button
            -- Estilização do botão totalmente isolada do Shell
            [ class "tw-admin-px-4 tw-admin-py-2 tw-admin-bg-blue-600 tw-admin-text-white tw-admin-font-semibold tw-admin-rounded hover:tw-admin-bg-blue-700 tw-admin-transition-colors"
            , onClick SendAlert
            ]
            [ text "Executar Ação" ]
        ]
```

Use o código com cuidado.

---

**3. Como o Vite junta tudo no build do Microfrontend**

Para que o Module Federation exporte o CSS compilado junto com o componente JavaScript, você só precisa importar o arquivo de estilo no ponto de entrada do seu Custom Element (`elm-microfrontend.js`):

**javascript**

```
import'./src/style.css';// O Vite vai processar o Tailwind via PostCSS automaticamenteimport {Elm }from'./src/Main.elm';classElmMicrofrontendAdminextends HTMLElement {connectedCallback() {constmountPoint = document.createElement('div');this.appendChild(mountPoint);this.app = Elm.Main.init({node: mountPoint,flags: {name:this.getAttribute('user-name') ||'Visitante' }
    });
  }
}if (!customElements.get('elm-microfrontend-admin')) {
  customElements.define('elm-microfrontend-admin', ElmMicrofrontendAdmin);
}
```

Use o código com cuidado.

**💡 O comportamento em Produção (Module Federation)**

Quando o **Shell** fizer o `import('adminRemote/Component')`, o plugin de Module Federation do Vite (`@originjs/vite-plugin-federation`) identificará de forma transparente que o componente importado possui um arquivo CSS atrelado a ele.

O próprio plugin se encarrega de criar uma tag `<link rel="stylesheet">` no `<head>` do Shell apontando para o arquivo gerado (ex: `/admin/assets/Component-[hash].css`) gerenciado pelo seu proxy no Traefik.

Como todas as regras desse CSS estão envelopadas sob o seletor `.tw-admin-...`, o layout do seu Shell permanecerá 100% intacto, alcançando o isolamento visual sem a complexidade do Shadow DOM.