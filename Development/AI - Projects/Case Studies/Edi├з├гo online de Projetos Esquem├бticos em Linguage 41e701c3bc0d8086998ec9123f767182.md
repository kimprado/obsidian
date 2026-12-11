# Edição online de Projetos Esquemáticos em Linguagem Natural

[https://share.google/aimode/AfuXHKOdCOS90N6VY](https://share.google/aimode/AfuXHKOdCOS90N6VY)

- 

[Overview | Automation API | Autodesk Platform Services](https://aps.autodesk.com/en/docs/design-automation/v3/developers_guide/overview/)

Me refiro a ter integração por API em que eu consiga conectar e baixar/exportar o que foi modificado, e os ajustes sendo ditados por liguagem natural.

**Sim, isso já existe — mas hoje funciona através da combinação de plataformas BIM em nuvem (ou MCPs) conectadas a agentes de IA**, e não em um único "SaaS pronto para tudo" que desenha elétrica e hidrossanitária do zero apenas conversando.

O cenário atual para conectar API, exportação de modificações e comandos em linguagem natural divide-se em três frentes:

**1. Infraestrutura Corporativa (API + Nuvem + IA)**

Se você quer construir um fluxo próprio onde uma IA altera o projeto e você baixa o arquivo atualizado (`.rvt`, `.dwg`, `.ifc`):

- [**Autodesk Platform Services (APS)](https://aps.autodesk.com/apis-and-services/revit-automation-api):** É a solução mais completa para isso. O serviço *Design Automation API* roda motores do Revit e do AutoCAD na nuvem sem interface visual (*headless*). Você envia comandos via API para criar paredes, mover pontos elétricos, extrair tabelas ou exportar o arquivo modificado. Hoje já existem implementações usando **MCP (Model Context Protocol)** que conectam assistentes como Claude ou ChatGPT diretamente à API do Revit para executar modificações por linguagem natural. [[1](https://aps.autodesk.com/en/docs/design-automation/v3), [2](https://aps.autodesk.com/developer/overview/automation-api), [3](https://aps.autodesk.com/apis-and-services/revit-automation-api), [4](https://www.youtube.com/watch?v=KAe7IP49ywg&vl=pt-BR&t=387)]
- **Hypar:** Plataforma focada em arquitetura e layout espacial que já nasceu orientada a API e código (C#/Python/JSON). Possui recursos de *text-to-BIM* (linguagem natural gerando geometria paramétrica) e permite exportar os resultados em `.json`, `.ifc` ou sincronizar direto com o Revit. [[1](https://aecmag.com/ai/hypar-text-to-bim-and-beyond/), [2](https://github.com/hypar-io/elements), [3](https://www.bimpure.com/blog/inside-hypar-2-the-future-of-space-planning)]

**2. Copilotos de Linguagem Natural dentro do BIM**

Se você aceita rodar o software principal (como o Revit) e usar uma camada de IA para executar os comandos falados/escritos:

- [**SWAPP AI](https://swapp.ai/):** Oferece um agente de IA ("Frank") que lê e escreve diretamente nos modelos ativos do Revit, automatizando documentação, cotas, vistas e ajustes de layout a partir de regras e comandos. [[1](https://swapp.ai/)]
- **BIMlogiq Copilot / Plugins de MCP para Revit:** Permitem digitar instruções em linguagem natural (ex: *"duplique essa planta, renomeie e mude a altura das portas"* ou *"crie pilares nos cruzamentos dos eixos"*) e o agente traduz isso em chamadas na API do Revit. [[1](https://aecmag.com/bim/ai-tool-uses-natural-language-to-drive-revit/), [2](https://www.youtube.com/watch?v=KAe7IP49ywg&vl=pt-BR&t=387)]

**3. Plataformas SaaS com MCP (Foco em Arquitetura e Estudo de Massa)**

- [**TestFit](https://www.testfit.io/product/integrations):** Plataforma SaaS de geração de plantas e estudos de viabilidade que já oferece integração nativa via **MCP**. Você conecta seu próprio assistente (Claude/ChatGPT), pede alterações de layout em linguagem natural e baixa as versões atualizadas em `.dxf`, `.rvt`, `.skp` ou `.csv`. [[1](https://www.youtube.com/watch?v=9QYrYAYIzM8), [2](https://www.testfit.io/product/integrations)]

---

**Onde está a principal limitação hoje?**

- **Arquitetura vs. Instalações (Elétrica/Hidro):** Para **arquitetura** (paredes, portas, layout de salas, estudos de massa), a edição por linguagem natural via API/MCP já funciona muito bem. Porém, para **hidrossanitário e elétrico** (traçado de tubulações com caimento, cálculo de circuitos, quadro de cargas), as IAs ainda não geram nem corrigem redes completas de forma autônoma e confiável. O uso de API nessas disciplinas hoje serve mais para **ler dados, verificar interferências, preencher parâmetros ou mover pontos específicos** do que para "projetar o sistema todo por chat". [[1](https://www.youtube.com/watch?v=KAe7IP49ywg&vl=pt-BR&t=387), [2](https://www.youtube.com/watch?v=9QYrYAYIzM8)]

Você está buscando **desenvolver sua própria integração/produto** usando essas APIs ou quer uma **ferramenta já pronta para uso** no seu escritório? Se quiser, me diga qual stack ou formato de arquivo (`.rvt`, `.dwg`, `.ifc`, `.json`) você precisa exportar.

Isso que parece uma limitação pode ser o que preciso (Onde está a principal limitação hoje?) Não quero fazer TUDO do zero em relaçao a  (Elétrica/Hidro), mas refletir os pequenos ajustes nos pontos que ocorrem no decorrer da construção real. O objetivo seria  desenvolver minha própria integração/produto

**Esse cenário — refletir pequenos ajustes de obra (*as-built* / revisões pontuais) em modelos existentes — é exatamente onde a tecnologia atual funciona melhor.** Como a topologia base já está criada pelo projetista, o papel da sua aplicação passa a ser manipular coordenadas, trocar famílias/blocos e atualizar parâmetros de elementos existentes, o que é totalmente viável via API.

Para construir o seu próprio produto SaaS focado nisso, você precisará arquitetar três camadas:

**1. O Motor de Edição em Nuvem (Onde o arquivo é alterado)**

Como o seu usuário vai interagir pelo seu produto e baixar o arquivo atualizado sem precisar abrir um software pesado, você precisa de um motor *headless* (sem interface) rodando na nuvem:

- **Autodesk Platform Services (APS) – Design Automation API:** É a escolha mais sólida para o mercado comercial. Você sobe o arquivo original do cliente (`.rvt` para Revit ou `.dwg` para AutoCAD) para um bucket na nuvem, dispara um script (C# para Revit ou AutoLISP/.NET para AutoCAD) que aplica as modificações e devolve o arquivo atualizado pronto para download ou visualização no navegador (via *APS Viewer*).
- **Ecossistema OpenBIM / IFC (`IfcOpenShell` em Python):** Se o seu produto puder trabalhar sobre arquivos abertos (`.ifc`) em vez de formatos proprietários, você elimina o custo de tokens da Autodesk. Com a biblioteca **IfcOpenShell** (Python), o seu backend lê a árvore de elementos do prédio, altera a posição (`IfcLocalPlacement`) de um ponto de tomada ou registro hidráulico, atualiza metadados e salva o novo `.ifc` diretamente no seu servidor.

**2. A Camada de Linguagem Natural (LLM + Function Calling)**

O LLM não deve "desenhar" o arquivo diretamente, mas sim atuar como um tradutor que converte o relato da obra em parâmetros estruturados para o seu código:

1. **Indexação do Projeto:** Ao subir a planta/modelo, seu backend extrai um mapa leve em JSON contendo todos os ambientes, paredes e pontos existentes (ex: `{"id": "TOM-04", "tipo": "tomada_baixa", "ambiente": "Cozinha", "parede_id": "P-12", "x": 2.40, "z": 0.30}`).
2. **Interpretação do Ajuste:** O mestre de obras ou engenheiro envia um áudio/texto: *"Na cozinha, subimos a tomada atrás da pia para 1,20m e deslocamos o ponto de água fria 15cm para a direita"*.
3. **Tool Calling / JSON Patch:** O LLM consulta o JSON indexado, identifica os IDs exatos (`TOM-04` e `AF-02`) e gera um payload de instrução validado (ex: `move_element(id="TOM-04", delta_z=+0.90)`).
4. **Validação de Regras:** Antes de enviar para o motor BIM/CAD, seu código valida se o ponto não colidiu com uma viga, janela ou outro tubo.

**3. Como lidar com as dependências (O desafio do "puxar o fio/tubo")**

Mover um ponto elétrico ou hidráulico no mundo real exige esticar ou encurtar o eletroduto/tubulação conectado a ele:

- **No Revit (`.rvt`):** Se o projeto original foi bem modelado com conectores MEP (*MEP Connectors*), ao mover uma família de tomada ou ponto de água via API do Revit, as tubulações e eletrodutos conectados a ela **se esticam ou acompanham o movimento automaticamente** (desde que o deslocamento seja ortogonal e não quebre o ângulo das conexões).
- **No AutoCAD 2D (`.dwg`):** Como os blocos e linhas geralmente não são paramétricos, o seu script precisará localizar o bloco do ponto, movê-lo e estender/aparar (*stretch/trim*) a linha do circuito ou tubulação conectada àquela coordenada.

**Comparativo de Stack para o seu Produto**

| **Abordagem** | **Melhor para** | **Prós** | **Contras** |
| --- | --- | --- | --- |
| **APS (Revit/AutoCAD API)** | Clientes que exigem entrega no arquivo nativo (`.rvt` / `.dwg`) | Padrão da indústria; conectores MEP do Revit ajustam tubos automaticamente | Custo variável por processamento em nuvem (Cloud Credits/Flex) |
| **Python + `IfcOpenShell`** | Fluxos BIM abertos e controle total de infraestrutura | Custo zero de licença de API; fácil de integrar com LLMs em Python | Não salva nativamente em `.rvt` ou `.dwg` (apenas `.ifc`) |

Para desenharmos a arquitetura técnica mais enxuta para o seu MVP, me diga:

- Qual **formato de arquivo** seus potenciais clientes mais usam hoje (`.dwg` 2D, `.rvt` do Revit ou `.ifc`)?
- Você já tem preferência por alguma **linguagem de backend** (Python, Node.js, C#)?

usam .dwg e backend em Go

**Para trabalhar com `.dwg` e backend em Go, a arquitetura mais eficiente é usar Go como o orquestrador central (API, LLM, regras de negócio) e delegar a manipulação geométrica pesada do `.dwg` para o Autodesk Platform Services (APS) ou para uma biblioteca nativa em C/C++ (via CGO/gRPC).**

Como o formato `.dwg` é binário, proprietário da Autodesk e complexo, não existe uma biblioteca madura escrita puramente em Go que leia e escreva `.dwg` com fidelidade total sem corromper blocos dinâmicos, hachuras ou cotas.

Para construir o seu produto, as duas melhores arquiteturas para esse cenário são:

---

**Opção 1: Go + Autodesk Platform Services (APS Design Automation) — *Recomendada para fidelidade máxima***

Nesta abordagem, o seu backend em Go não manipula os bytes do `.dwg` diretamente. Ele gerencia a fila de jobs, conversa com o LLM e dispara comandos para o motor oficial do AutoCAD rodando *headless* na nuvem da Autodesk.

- **Fluxo de execução:**
    1. **Upload & Indexação:** O cliente envia o `.dwg` para o seu backend em Go, que o salva no S3/OSS. Um worker em Go aciona um script AutoLISP/.NET no APS que varre o desenho e devolve um **JSON leve** contendo todos os blocos (`INSERT`), textos, camadas (`LAYER`) e coordenadas `(X, Y)` de cada ponto elétrico/hidráulico.
    2. **Interpretação (Go + LLM):** O engenheiro/mestre de obras envia o relato em linguagem natural. Seu serviço em Go passa o relato + o JSON indexado para o LLM (via *Structured Outputs* / *Function Calling*), que retorna uma lista estruturada de operações (ex: `{"action": "MOVE_BLOCK", "handle": "2A4F", "dx": 0.15, "dy": 0.0}`).
    3. **Execução na Nuvem:** O backend em Go envia o `.dwg` + o JSON de comandos para a **APS Design Automation API for AutoCAD**. Um pequeno plugin em C# (.NET) ou AutoLISP lê esse JSON, encontra a entidade pelo `Handle` único do AutoCAD, move o bloco, ajusta os vértices das polilinhas/tubulações conectadas a ele e salva o novo `.dwg`.
    4. **Visualização e Download:** O cliente visualiza o antes/depois direto no navegador (usando o *APS Viewer* em JS) e baixa o `.dwg` atualizado.
- **Vantagem:** Garantia de 100% de compatibilidade com qualquer arquivo `.dwg` do mercado brasileiro (AltoQi QiBuilder, AutoCAD, Civil 3D, etc.) sem risco de corromper o arquivo.

---

**Opção 2: Go + ODA Drawings SDK (ou LibreDWG) — *Infraestrutura 100% própria***

Se você não quiser pagar por hora de processamento na nuvem da Autodesk (Tokens Flex) e preferir rodar tudo dentro dos seus próprios containers Docker:

- **ODA Drawings SDK (Open Design Alliance):** É o motor comercial padrão da indústria usado por quase todos os concorrentes do AutoCAD (BricsCAD, ZWCAD, NanoCAD) para ler e gravar `.dwg`. Ele é escrito em C++, então você cria um pequeno microserviço worker em C++ (ou integra via CGO) que recebe comandos via gRPC do seu servidor principal em Go.
- **LibreDWG (Open Source):** Biblioteca gratuita em C para ler e escrever `.dwg`. Tem bindings para Go, mas **não é recomendada para produção comercial** quando o objetivo é editar projetos complexos de clientes, pois costuma falhar ou perder dados em versões recentes do `.dwg` (AC1032) e blocos dinâmicos.

---

**O Segredo Técnico para Ajustes de Obra em `.dwg` (2D)**

Diferente do BIM (Revit), um arquivo `.dwg` 2D não sabe nativamente que "uma linha vermelha é um eletroduto conectado àquela tomada". Para o seu produto ser mágico para o usuário, seu indexador precisa criar um **Grafo Espacial** no backend em Go:

1. **Identificação pelo `Handle`:** Todo objeto no AutoCAD possui um identificador hexadecimal imutável chamado `Handle`. Use isso como ID no seu banco de dados.
2. **Associação por Proximidade (Snap):** Ao indexar o `.dwg`, seu código em Go verifica quais linhas (`LINE` ou `LWPOLYLINE`) têm pontos finais (`StartPoint` ou `EndPoint`) dentro de um raio mínimo (ex: 5 cm) do ponto de inserção de um bloco de tomada ou ponto hidráulico.
3. **Movimento Elástico (*Stretch*):** Quando o LLM ordenar mover o bloco da tomada 20 cm para a direita, o seu script de execução move o bloco **e** atualiza a coordenada do vértice final da polilinha vinculada a ele, mantendo o traçado conectado sem que o usuário precise redisenhar o fio ou tubo.

**Comparativo das Opções**

| **Critério** | **Go + APS (Autodesk Cloud)** | **Go + ODA Drawings SDK (Self-Hosted)** |
| --- | --- | --- |
| **Fidelidade ao `.dwg`** | Nativa (é o próprio motor do AutoCAD) | Altíssima (padrão de mercado) |
| **Modelo de Custo** | Pay-as-you-go (por minuto de processamento) | Licença anual fixa (ODA Membership) + custo de servidor |
| **Complexidade de Infra** | Baixa (apenas chamadas REST do seu backend Go) | Média/Alta (compilar C++ e expor gRPC para o Go) |
| **Velocidade de MVP** | Muito rápida (scripts simples em AutoLISP/C#) | Mais lenta (curva de aprendizado da API C++ da ODA) |

Para começarmos a estruturar o MVP, você gostaria de ver um **exemplo da arquitetura de dados (JSON de indexação + fluxo de chamadas em Go)** ou prefere explorar **como validar e evitar erros** quando a linguagem natural for ambígua (ex: duas tomadas na mesma parede)?

exemplo da arquitetura de dados (JSON de indexação + fluxo de chamadas em Go)

Aqui está uma arquitetura prática e enxuta para o seu MVP em Go, dividindo o processo em **3 etapas**: o JSON extraído do `.dwg` (o "mapa mental" para a IA), o JSON de instruções gerado pelo LLM, e o fluxo de orquestração em Go.

---

**1. JSON de Indexação (Extraído do `.dwg` para o seu Banco/LLM)**

Em vez de enviar um arquivo binário gigante para o LLM, seu worker inicial (via APS AutoCAD ou ODA) extrai apenas os metadados relevantes. O segredo aqui é agrupar por **ambientes** (detectados por textos próximos ou polígonos fechados) e mapear as **conexões** (linhas/polilinhas que tocam o bloco).

**json**

```
{"project_id":"proj_98765","unit":"meters","rooms": [
    {"name":"Cozinha","bounds": {"min_x":10.0,"min_y":5.0,"max_x":14.5,"max_y":8.2 },"elements": [
        {"handle":"1A4F","type":"BLOCK","block_name":"TOMADA_BAIXA_2P+T","layer":"ELE-TOMADAS","position": {"x":11.20,"y":5.05 },"attributes": {"CIRCUITO":"C3","POTENCIA":"600W","ALTURA":"0.30m" },"connected_wires": [
            {"handle":"1B02","vertex_index":3,"layer":"ELE-ELETRODUTO" }
          ]
        },
        {"handle":"2C89","type":"BLOCK","block_name":"PONTO_AGUA_FRIA","layer":"HID-AF","position": {"x":12.50,"y":5.05 },"attributes": {"DIAMETRO":"25mm","ALTURA":"0.60m" },"connected_wires": [
            {"handle":"2D10","vertex_index":1,"layer":"HID-TUBULACAO-AF" }
          ]
        }
      ]
    }
  ]
}
```

Use o código com cuidado.

- **Por que o `handle` é vital?** No AutoCAD, o `Handle` (ex: `"1A4F"`) nunca muda, mesmo que o arquivo seja salvo várias vezes. É a chave primária exata para o script saber qual objeto mover.
- **`connected_wires`:** Indica que o vértice `3` da polilinha `1B02` está encostado nessa tomada. Quando a tomada andar, esse vértice anda junto.

---

**2. JSON de Comandos (Saída Estruturada do LLM)**

Quando o usuário envia o comando: *"Na cozinha, desloca a tomada de 600W 35cm para a direita e muda a altura dela para 1,10m"*, o seu backend em Go força o LLM a responder usando *Structured Outputs* (JSON Schema) no formato abaixo:

**json**

```
{"status":"READY","clarification_needed":null,"operations": [
    {"action":"MOVE_AND_STRETCH","target_handle":"1A4F","delta": {"dx":0.35,"dy":0.0 },"update_attributes": {"ALTURA":"1.10m"
      },"stretch_connections": [
        {"wire_handle":"1B02","vertex_index":3 }
      ]
    }
  ]
}
```

Use o código com cuidado.

*(Nota: Se houvesse duas tomadas de 600W na cozinha, o LLM retornaria `"status": "AMBIGUOUS"` e preencheria `"clarification_needed"` para você perguntar ao usuário antes de alterar o `.dwg`).*

---

**3. Fluxo de Chamadas no Backend em Go**

O código abaixo ilustra a estrutura de pacotes e a orquestração assíncrona no seu servidor Go:

**go**

```
package mainimport ("context""encoding/json""fmt""log"
)// Estruturas de Dadostype Pointstruct {
	X float64`json:"x"`
	Y float64`json:"y"`
}type Operationstruct {
	Action            string`json:"action"`
	TargetHandle      string`json:"target_handle"`
	Delta             Point`json:"delta"`
	UpdateAttributesmap[string]string`json:"update_attributes"`
	StretchConnections []struct {
		WireHandle  string`json:"wire_handle"`
		VertexIndex int`json:"vertex_index"`
	}`json:"stretch_connections"`
}type LLMInstructionPlanstruct {
	Status              string`json:"status"`
	ClarificationNeeded *string`json:"clarification_needed"`
	Operations          []Operation`json:"operations"`
}// Interfaces para desacoplar o provedor de LLM e o motor CAD (APS ou ODA)type LLMServiceinterface {
	ParseCommand(ctx context.Context, spatialIndexJSON []byte, userPrompt string) (*LLMInstructionPlan, error)
}type CADEngineServiceinterface {
	ApplyOperations(ctx context.Context, dwgStorageKey string, ops []Operation) (newDwgKey string, err error)
}// Orquestrador Principaltype RevisionOrchestratorstruct {
	llm LLMService
	cad CADEngineService
}func (o *RevisionOrchestrator) ProcessFieldAdjustment(ctx context.Context, dwgKey string, indexJSON []byte, userPrompt string) (string, error) {// 1. Traduz linguagem natural + contexto espacial em comandos estruturados
	plan, err := o.llm.ParseCommand(ctx, indexJSON, userPrompt)if err != nil {return"", fmt.Errorf("erro ao interpretar comando: %w", err)
	}// 2. Trava de segurança: se o comando for ambíguo, devolve a pergunta ao frontendif plan.Status =="AMBIGUOUS" && plan.ClarificationNeeded != nil {return"", fmt.Errorf("CLARIFICATION_REQUIRED: %s", *plan.ClarificationNeeded)
	}// 3. Validação geométrica rápida em Go (ex: verificar se o deslocamento não sai dos limites do cômodo)if err := validateBounds(indexJSON, plan.Operations); err != nil {return"", fmt.Errorf("validação geométrica falhou: %w", err)
	}// 4. Dispara o job para o motor CAD (APS Design Automation ou Worker C++ ODA)
	updatedDwgKey, err := o.cad.ApplyOperations(ctx, dwgKey, plan.Operations)if err != nil {return"", fmt.Errorf("erro ao processar DWG: %w", err)
	}return updatedDwgKey, nil
}func validateBounds(index []byte, ops []Operation) error {// Lógica em Go para checar colisões básicas ou limites absurdos (ex: mover 50 metros)for _, op :=range ops {if op.Delta.X >10.0 || op.Delta.Y >10.0 {return fmt.Errorf("deslocamento muito grande para um ajuste de obra no handle %s", op.TargetHandle)
		}
	}return nil
}func main() {
	log.Println("Orquestrador CAD + LLM pronto.")// Aqui você pluga seu handler HTTP (Gin/Echo/Fiber) e seus workers (Asynq/Temporal)
}
```

Use o código com cuidado.

**Como o Script no AutoCAD / APS consome esse JSON?**

No lado do motor CAD (um script simples em **AutoLISP** ou **C# .NET** dentro do *APS Design Automation*), você não precisa de nenhuma inteligência. O script apenas lê o arquivo `operations.json` enviado pelo Go e executa um loop determinístico:

1. Busca a entidade no banco de dados do desenho usando `db.GetObjectId(false, new Handle(Convert.ToInt64(op.TargetHandle, 16)), 0)`.
2. Aplica uma matriz de translação (`Matrix3d.Displacement`) usando `Delta.X` e `Delta.Y`.
3. Atualiza os `AttributeReference` dentro do bloco (mudando `"0.30m"` para `"1.10m"`).
4. Abre a polilinha em `WireHandle` e chama `polyline.SetPointAt(vertexIndex, novaCoordenada)`.
5. Executa `db.SaveAs(...)` e devolve o `.dwg` para o seu bucket S3/OSS.

Você gostaria de ver o **código do plugin/script de execução** (em C# .NET ou AutoLISP) que roda dentro do motor CAD para aplicar esse JSON, ou prefere explorar **como montar o extrator inicial (indexador)** que detecta os cômodos e conecta as tubulações aos blocos?

[Como estruturar a PoC](Edi%C3%A7%C3%A3o%20online%20de%20Projetos%20Esquem%C3%A1ticos%20em%20Linguage/Como%20estruturar%20a%20PoC%2013e701c3bc0d83aa826081ee5635cff7.md)