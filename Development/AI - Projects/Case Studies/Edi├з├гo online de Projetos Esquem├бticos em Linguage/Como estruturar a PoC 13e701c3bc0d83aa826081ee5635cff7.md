# Como estruturar a PoC

- research

[https://share.google/aimode/MCvDUw7uMmJUqruBH](https://share.google/aimode/MCvDUw7uMmJUqruBH)

- Sou dev backend Go(golang) e pretendo usar ai pra fazer reconhecimento de voz e imagem em texto e depois fazer algunns tratamentos (extração de vetores) em arquivos autocad e depois mandar solicitações de ajuste para a nuvem da autocad(Autodesk) aplicar o ajuste e me gerar o dwg/revit atualizado, talvez como um precise pra eu salvar a no planta elétrica ou hidrossanitária.

**Para esse caso de uso específico, a Alura não vai entregar uma trilha pronta que conecte Go, visão computacional e arquivos CAD diretamente, mas os cursos de IA de lá ainda servem para você aprender a arquitetura de agentes e integração de ferramentas.**

O fluxo que você descreveu envolve três frentes muito técnicas que vão além dos cursos tradicionais de IA generativa.

**1. O que você aproveita da Alura (e o que terá que adaptar)**

- **Linguagem (Python vs. Go):** A trilha de IA da Alura é quase toda focada em **Python**. Como você já é dev backend em Go, a lógica de arquitetura de agentes, *Function Calling* (onde a IA decide qual API chamar com base no comando do usuário) e RAG é transferível. Você pode estudar os conceitos lá e implementar no seu backend usando bibliotecas como o [**LangChainGo**](https://github.com/tmc/langchaingo) ou o **SDK oficial da OpenAI para Go**.
- **Áudio e Imagem (Multimodalidade):** Os cursos da Alura ensinam a consumir modelos multimodais (como Whisper para áudio e GPT-4o / Gemini para análise de imagens/plantas) via API para transformar voz e fotos de rascunhos em texto estruturado (JSON).

**2. Extração de Vetores de Arquivos AutoCAD (Fora do escopo da Alura)**

Modelos de linguagem (LLMs) não leem arquivos `.dwg` ou `.rvt` brutos diretamente; você precisa converter a geometria em dados estruturados antes:

- **Extração local:** Você precisará processar os arquivos (preferencialmente convertidos para **DXF** ou **IFC**) no seu backend para extrair coordenadas, *layers* (camadas elétricas/hidráulicas) e blocos. Em Go, existem *parsers* de DXF, mas a biblioteca mais madura e completa do mercado para manipular CAD via código é a [**ezdxf**](https://ezdxf.readthedocs.io/) (em Python), que pode rodar como um microsserviço auxiliar ao seu backend Go.
- **Banco Vetorial (Qdrant / pgvector):** Se você quiser que a IA consulte normas técnicas (como NBR 5410 para elétrica) ou padrões da sua empresa antes de sugerir o ajuste, aí sim entra o banco vetorial que você mencionou inicialmente.

**3. Automação na Nuvem da Autodesk (APS)**

Para aplicar os ajustes automaticamente na nuvem e devolver o arquivo atualizado sem abrir o AutoCAD ou Revit na máquina do usuário:

- Você precisará usar a [**Autodesk Platform Services (APS)**](https://aps.autodesk.com/) (antiga Autodesk Forge).
- Especificamente, a API [**Design Automation**](https://aps.autodesk.com/en/docs/design-automation/v3/developers_guide/overview/) permite que o seu servidor Go envie o arquivo `.dwg`/`.rvt`junto com um script (AutoLISP, .NET ou C#) gerado ou parametrizado pela sua IA. Os servidores da Autodesk processam a planta na nuvem e retornam o arquivo modificado pronto para download.

**Minha recomendação de caminho**

Como você já tem base sólida de backend, **não vale a pena focar nas formações longas de IA da Alura** se o seu objetivo é exclusivamente esse projeto. O caminho mais rápido é:

1. Usar a Alura apenas para módulos pontuais de **Engenharia de Prompt** e **Agentes / Function Calling**(para aprender a fazer a IA gerar parâmetros JSON confiáveis a partir de voz e imagem).
2. Focar sua pesquisa na documentação da **Autodesk Design Automation API** e em bibliotecas de leitura de **DXF/IFC** para construir o motor de extração e modificação das plantas.

Para eu te ajudar a desenhar a arquitetura desse sistema, me diga:

- Os arquivos de entrada serão apenas **AutoCAD (.dwg/.dxf)** ou você já precisa lidar com modelos BIM do **Revit (.rvt)** desde a primeira versão?
- Como será o **input de imagem** (fotos tiradas de plantas impressas com anotações à mão ou prints de tela)?

- 

Excelente dica, é só pra uma poça desse projeto. Não preciso estruturar nada pra produção no primeiro momento.
Pode me dar os links exatos da Alura pra Engenharia de Prompt e Agentes / Function Calling?

AutoCAD E Revit desde o início.

Inicialmente a versão original já é disponibilizada pela construtora. Meu foco são: os ajustes ao longo da obra, feitos no canteiro que precisam ser refletidos no projeto.

Então as instruções de mudança como mover ponto elétrico 15cm para a esquerda virão em voz, texto ou foto de páginas escritas à mão.

Para montar uma PoC rápida focada em transformar comandos de voz, texto e fotos de rascunhos em parâmetros estruturados (JSON), os cursos diretos e mais enxutos da Alura são os seguintes:

**1. Engenharia de Prompt (Saídas Estruturadas)**

- [**Prompt Engineering: projetando e automatizando interações com LLMs**](https://www.alura.com.br/curso-online-prompt-engineering-ai): É a opção mais recente e direta para o seu objetivo. Ele foca especificamente em **definir formatos de saída estruturados**(essencial para extrair coordenadas, direções e valores como `"mover 15cm para a esquerda"` em JSON), uso de *few-shot prompting* (dar exemplos de anotações de obra para a IA acertar o padrão) e *guardrails* para evitar alucinações. [[1](https://www.alura.com.br/curso-online-prompt-engineering-ai)]
- [**Engenharia de Prompt: criando prompts eficazes para IA Generativa**](https://www.alura.com.br/curso-online-engenharia-prompt-criando-prompts-eficazes-ia-generativa): Curso rápido de 6 horas que cobre a base de *Chain-of-Thought* (raciocínio passo a passo), útil para fazer o modelo raciocinar sobre a geometria ou contexto da planta antes de cuspir o comando final. [[1](https://www.alura.com.br/curso-online-engenharia-prompt-criando-prompts-eficazes-ia-generativa)]

**2. Agentes e Function Calling (Tools)**

- **LangChain: desenvolva agentes de inteligência artificial**: Curso de 8 horas focado em criar ferramentas (*Tools* / *Function Calling*) e fazer o LLM decidir qual função acionar com base no input do usuário. Para a sua PoC, a lógica que você aprender aqui (criar uma tool `mover_elemento(id, eixo, distancia)`) é exatamente o padrão que você vai replicar no seu código em Go usando *Structured Outputs* ou *Tool Calling* das APIs da OpenAI ou Gemini. [[1](https://www.alura.com.br/curso-online-langchain-desenvolva-agentes-inteligencia-artificial)]
- [**Flash Skills: RAG e Agentes de IA**](https://www.alura.com.br/curso-online-flash-skills-rag-agentes-ia): Se quiser algo ultra-rápido (apenas 2 horas) só para revisar a mecânica de conectar um LLM a ferramentas externas antes de partir para o código. [[1](https://www.alura.com.br/curso-online-flash-skills-rag-agentes-ia)]

---

**Dica rápida para a arquitetura da sua PoC (AutoCAD + Revit)**

Como o projeto já começa com **AutoCAD e Revit** e o input vem de **fotos de anotações à mão + voz** no canteiro:

1. **Unifique a entrada multimodal via API:** Para a PoC, você não precisa de bibliotecas complexas de visão computacional. Modelos como **Gemini 2.5 Pro / Flash** ou **GPT-4o** aceitam áudio e imagem nativamente na mesma chamada da API. Você pode enviar a foto do caderno anotado + o áudio do engenheiro e pedir para o modelo retornar um JSON estrito seguindo um *Schema* (ex: `{ "acao": "mover", "elemento": "ponto_eletrico", "direcao": "esquerda", "valor_cm": 15 }`).
2. **Atenção ao "As-Built" (Referência espacial):** O maior desafio técnico da sua PoC não será a IA entender "15cm para a esquerda", mas sim **identificar qual ponto elétrico** na planta original corresponde à anotação feita à mão. Na PoC, simplifique exigindo que a foto ou áudio cite o **ID/Tag do elemento** na planta (ex: "Tomada T-04") ou envie um *crop* (recorte) da planta junto com a anotação para o modelo multimodal comparar visualmente.
3. **Autodesk Design Automation:** Como você vai mexer tanto em `.dwg` quanto em `.rvt`, vale notar que na API da Autodesk você precisará de dois *AppBundles* (scripts) distintos rodando na nuvem deles: um motor de AutoCAD (usando AutoLISP ou C#) e um motor de Revit (usando a Revit API em C#).

Se quiser ajuda para desenhar o fluxo da PoC em Go, posso te mostrar:

Um exemplo de **JSON Schema / Tool Calling** em Go para extrair esses comandos de voz e imagemComo estruturar a chamada para a **Design Automation API** da Autodesk

Qual desses dois pontos faz mais sentido atacar primeiro?