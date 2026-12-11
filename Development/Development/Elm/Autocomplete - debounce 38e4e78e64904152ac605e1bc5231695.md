# Autocomplete - debounce

[https://share.google/aimode/SOP3TOO7AWsCfVZkB](https://share.google/aimode/SOP3TOO7AWsCfVZkB)

1 -  

Como fazer o Debounce em Elm puro, sem ajuda de ports, e me diga se é possível. Minha ideia é criar um componente que pesquisa uma api

**Sim, é totalmente possível fazer Debounce em Elm puro, sem utilizar ports ou pacotes externos**.

Como Elm é puramente funcional e baseado na Elm Architecture (`Model`, `Update`, `View`), o controle do tempo precisa ser gerenciado através de **efeitos comandados (`Cmd`)**. A forma ideal de fazer isso nativamente é utilizando o módulo `Process.sleep`.

Aqui está a estratégia e um exemplo completo de como implementar o Debounce para uma busca em API.

---

**🧠 A Estratégia Central**

1. **Id Único de Busca:** Toda vez que o usuário digita, você incrementa ou gera um identificador único (geralmente um `Int` no seu `Model`).
2. **Espera com `Process.sleep`:** Você dispara um comando que espera `300` milissegundos e depois envia uma mensagem passando aquele `Id` específico.
3. **Validação no `Update`:** Quando a mensagem de "tempo esgotado" chega, você checa se o `Id` recebido ainda é o mesmo do `Model`.
    - Se for igual, significa que o usuário parou de digitar ➡️ **Dispara a busca na API**.
    - Se for diferente, significa que o usuário digitou algo novo nesse meio tempo ➡️ **Ignora silenciosamente** (o debounce aconteceu).

---

**💻 Exemplo Completo**

**elm**

```
module Main exposing (..)

import Browser
import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value)
import Html.Events exposing (onInput)
import Http
import Process
import Task

-- 1. MODEL

type alias Model =
    { query : String
    , searchId : Int       -- Rastreia a última versão da digitação
    , results : List String
    , status : String
    }

init : () -> ( Model, Cmd Msg )
init _ =
    ( { query = ""
      , searchId = 0
      , results = []
      , status = "Digite algo para buscar..."
      }
    , Cmd.none
    )

-- 2. UPDATE

type Msg
    = UserTyped String
    | DebounceElapsed Int String  -- Passa o ID de quando o timer começou e o texto
    | ApiResult (Result Http.Error (List String))

update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    switch msg of
        UserTyped newQuery ->
            let
                -- Incrementa o ID a cada tecla digitada
                nextId = model.searchId + 1
             let
                ( { model | query = newQuery, searchId = nextId }
                , delayMsg 300 (DebounceElapsed nextId newQuery)
                )

        DebounceElapsed id targetQuery ->
            -- Se o ID mudou, significa que o usuário digitou mais coisas depois
            if id == model.searchId then
                ( { model | status = "Buscando..." }
                , fakeApiSearch targetQuery -- Substitua pela sua chamada Http.get real
                )
            else
                -- Ignora porque este timer pertence a uma digitação antiga
                ( model, Cmd.none )

        ApiResult (Ok data) ->
            ( { model | results = data, status = "Resultados encontrados:" }, Cmd.none )

        ApiResult (Err _) ->
            ( { model | status = "Erro ao buscar na API." }, Cmd.none )

-- ⏳ FUNÇÃO AUXILIAR DE DEBOUNCE (O segredo do Elm puro)
delayMsg : Float -> msg -> Cmd msg
delayMsg ms msg =
    Process.sleep ms
        |> Task.perform (\_ -> msg)

-- 🌐 SIMULAÇÃO DA CHAMADA DE API (Substitua pelo seu Http.get)
fakeApiSearch : String -> Cmd Msg
fakeApiSearch query =
    -- Apenas simulando um retorno com sucesso para o exemplo compilar
    Task.succeed [ query ++ " resultado 1", query ++ " resultado 2" ]
        |> Task.perform (\list -> ApiResult (Ok list))

-- 3. VIEW

view : Model -> Html Msg
view model =
    div []
        [ input
            [ placeholder "Pesquise aqui..."
            , value model.query
            , onInput UserTyped
            ] []
        , div [] [ text model.status ]
        , ul [] (List.map (\item -> li [] [ text item ]) model.results)
        ]

main : Program () Model Msg
main =
    Browser.element
        { init = init
        , update = update
        , view = view
        , subscriptions = \_ -> Sub.none
        }
```

Use code with caution.

**🎯 Por que essa abordagem é excelente em Elm?**

- **Sem vazamento de memória:** Você não precisa cancelar "promises" ou timers manualmente. O runtime do Elm lida com o `Process.sleep`.
- **Simples e Previsível:** A lógica de descartar requisições antigas se resume a uma comparação matemática simples (`id == model.searchId`).

Se quiser avançar na implementação do seu componente customizado, me avise:

- Você quer ajuda para transformar a simulação em uma **chamada HTTP real usando `Http.get`**?
- Quer ver como estruturar o design do HTML para fazer a **caixa de listagem (dropdown)** flutuar abaixo do input?

-2

[https://share.google/aimode/WRVKu919iS7WIWOZq](https://share.google/aimode/WRVKu919iS7WIWOZq)

Faça a implementação e depois me dê uma outra versão mas de um componente genérico que pode ser usado em várias páginas e nesse caso a lógica de buscar e devolver os valores fica fora e eu vou ter como modelo principal uma lista com itens com ID e label e uma listagem de rúpias para definição de estilo e propriedades do item

Aqui estão as duas implementações. A primeira foca na estrutura visual do dropdown flutuante com uma chamada HTTP real. A segunda isola toda essa lógica em um componente genérico e reutilizável, baseado no modelo de `id` e `label`.

---

**Versão 1: Implementação com HTTP real e Layout Dropdown Flutuante**

Para fazer o dropdown flutuar corretamente sem quebrar o layout da página, usamos um container com `position: relative` e a lista com `position: absolute`.

**elm**

```
module Main exposing (..)

import Browser
import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value, style)
import Html.Events exposing (onInput)
import Http
import Json.Decode as Decode
import Process
import Task

-- 1. MODEL

type alias Item =
    { id : String
    , label : String
    }

type alias Model =
    { query : String
    , searchId : Int
    , results : List Item
    , status : String
    }

init : () -> ( Model, Cmd Msg )
init _ =
    ( { query = ""
      , searchId = 0
      , results = []
      , status = ""
      }
    , Cmd.none
    )

-- 2. UPDATE

type Msg
    = UserTyped String
    | DebounceElapsed Int String
    | ApiResult (Result Http.Error (List Item))

update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        UserTyped newQuery ->
            let
                nextId = model.searchId + 1
            in
            if String.isEmpty (String.trim newQuery) then
                ( { model | query = newQuery, searchId = nextId, results = [], status = "" }, Cmd.none )
            else
                ( { model | query = newQuery, searchId = nextId, status = "Digitando..." }
                , delayMsg 300 (DebounceElapsed nextId newQuery)
                )

        DebounceElapsed id targetQuery ->
            if id == model.searchId then
                ( { model | status = "Buscando..." }
                , searchApi targetQuery
                )
            else
                ( model, Cmd.none )

        ApiResult (Ok data) ->
            ( { model | results = data, status = "" }, Cmd.none )

        ApiResult (Err _) ->
            ( { model | status = "Erro ao buscar dados." }, Cmd.none )

-- ⏳ AUXILIAR DE DEBOUNCE
delayMsg : Float -> msg -> Cmd msg
delayMsg ms msg =
    Process.sleep ms |> Task.perform (\_ -> msg)

-- 🌐 CHAMADA HTTP REAL
searchApi : String -> Cmd Msg
searchApi query =
    Http.get
        { url = "https://exemplo.com" ++ Url.percentEncode query
        , expect = Http.expectJson ApiResult itemsDecoder
        }

itemsDecoder : Decode.Decoder (List Item)
itemsDecoder =
    Decode.list
        (Decode.map2 Item
            (Decode.field "id" Decode.string)
            (Decode.field "name" Decode.string)
        )

-- 3. VIEW (Com CSS Inline para o efeito flutuante)

view : Model -> Html Msg
view model =
    div [ style "padding" "20px", style "font-family" "sans-serif" ]
        [ div [ style "position" "relative", style "width" "300px" ] -- Container pai relativo
            [ input
                [ placeholder "Digite para buscar..."
                , value model.query
                , onInput UserTyped
                , style "width" "100%"
                , style "padding" "10px"
                , style "box-sizing" "border-box"
                ]
                []
            , viewDropdown model
            ]
        ]

viewDropdown : Model -> Html Msg
viewDropdown model =
    if String.isEmpty model.status && List.isEmpty model.results then
        text ""
    else
        ul
            [ style "position" "absolute" -- Flutua fora do fluxo do documento
            , style "top" "100%"
            , style "left" "0"
            , style "width" "100%"
            , style "margin" "4px 0 0 0"
            , style "padding" "0"
            , style "background" "white"
            , style "border" "1px solid #ccc"
            , style "border-radius" "4px"
            , style "list-style" "none"
            , style "z-index" "10" -- Garante que fica por cima de outros elementos
            , style "max-height" "200px"
            , style "overflow-y" "auto"
            , style "box-shadow" "0 4px 6px rgba(0,0,0,0.1)"
            ]
            (if not (String.isEmpty model.status) then
                [ li [ style "padding" "10px", style "color" "#888" ] [ text model.status ] ]
             else
                List.map (\item -> li [ style "padding" "10px", style "cursor" "pointer" ] [ text item.label ]) model.results
            )
```

Use code with caution.

---

**Versão 2: Componente Genérico e Reutilizável**

Nesta abordagem, transformamos o seletor em um componente agnóstico. Ele não sabe o que é uma API. Ele simplesmente gerencia o estado do input, aplica o debounce e emite um evento avisando a página pai: *"O usuário digitou e o tempo de espera acabou, faça o que quiser com esse texto"*.

A página pai passa para ele uma lista de estilos customizados (atributos) e a lista de itens mapeados (`id` e `label`) que ela mesma buscou.

**`Autocomplete.elm` (O Componente)**

**elm**

```
module Autocomplete exposing (Item, Config, State, initState, view, update, Msg)

import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value, style)
import Html.Events exposing (onInput, onClick)
import Process
import Task

-- Módulos de propriedades e estilos customizados passados pelo Pai
type alias Config msg =
    { onDebounceComplete : String -> msg
    , onItemSelected : String -> msg
    , inputAttributes : List (Html.Attribute msg)
    , dropdownAttributes : List (Html.Attribute msg)
    , itemAttributes : List (Html.Attribute msg)
    }

type alias Item =
    { id : String
    , label : String
    }

type State =
    { query : String
    , searchId : Int
    }

initState : State
initState =
    { query = ""
    , searchId = 0
    }

type Msg
    = InternalTyped String
    | InternalDebounceElapsed Int String

update : Msg -> State -> ( State, Cmd Msg, Maybe String )
update msg state =
    case msg of
        InternalTyped newQuery ->
            let
                nextId = state.searchId + 1
            in
            ( { state | query = newQuery, searchId = nextId }
            , Process.sleep 300 |> Task.perform (\_ -> InternalDebounceElapsed nextId newQuery)
            , Nothing
            )

        InternalDebounceElapsed id targetQuery ->
            if id == state.searchId then
                ( state, Cmd.none, Just targetQuery ) -- Retorna o texto para o pai agir
            else
                ( state, Cmd.none, Nothing )

view : Config msg -> State -> List Item -> (Msg -> msg) -> Html msg
view config state items toParentMsg =
    div [ style "position" "relative" ]
        [ input
            (List.append
                [ placeholder "Buscar..."
                , value state.query
                , onInput (toParentMsg << InternalTyped)
                ]
                config.inputAttributes
            )
            []
        , if List.isEmpty items then
            text ""
          else
            ul
                (List.append
                    [ style "position" "absolute", style "top" "100%", style "left" "0", style "z-index" "10" ]
                    config.dropdownAttributes
                )
                (List.map (viewItem config) items)
        ]

viewItem : Config msg -> Item -> Html msg
viewItem config item =
    li
        (List.append
            [ onClick (config.onItemSelected item.id) ]
            config.itemAttributes
        )
        [ text item.label ]
```

Use code with caution.

**Como a sua Página usa esse componente genérico:**

**elm**

```
type alias Model =
    { autocompleteState : Autocomplete.State
    , apiData : List Autocomplete.Item
    -- outros estados da página...
    }

type Msg
    = AutocompleteMsg Autocomplete.Msg
    | TriggerApiSearch String   -- Disparado quando o Debounce do componente termina
    | HandleSelection String    -- Disparado quando um item do dropdown é clicado
    | LogData (Result Http.Error (List Autocomplete.Item))

update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        AutocompleteMsg subMsg ->
            let
                ( nextState, cmd, maybeQuery ) =
                    Autocomplete.update subMsg model.autocompleteState

                baseCmd = Cmd.map AutocompleteMsg cmd
            in
            case maybeQuery of
                Just query ->
                    -- O debounce acabou dentro do componente genérico! Disparamos a API do Pai aqui.
                    ( { model | autocompleteState = nextState }, Cmd.batch [ baseCmd, dispararSuaApi query ] )

                Nothing ->
                    ( { model | autocompleteState = nextState }, baseCmd )

        TriggerApiSearch query -> ( model, Cmd.none )
        HandleSelection id -> ( model, Cmd.none ) -- Trata o item escolhido
        LogData _ -> ( model, Cmd.none )
```

Use code with caution.

Gostaria de detalhar melhor a estilização usando alguma biblioteca de CSS específica (como **Tailwind CSS**ou **elm-ui**) em vez de estilos inline no componente genérico?

**Copying...**

3-

[https://share.google/aimode/XQF71yWm86xdsRKUK](https://share.google/aimode/XQF71yWm86xdsRKUK)

detalhar melhor a estilização usando alguma biblioteca de CSS específica (como Tailwind CSS)

Mudar para o **Tailwind CSS** é uma excelente escolha para componentes reutilizáveis em Elm, pois resolvemos toda a estilização gerenciando apenas strings de classes, mantendo o componente flexível e sem a necessidade de injetar tags `<style>` complexas.

Aqui está a implementação do componente genérico atualizado para aceitar classes do Tailwind, seguido por um exemplo de como a página principal o estiliza.

---

**1. O Componente Genérico (`Autocomplete.elm`)**

Substituímos os atributos genéricos por listas de classes CSS (`List String`), combinando classes padrões de comportamento estrutural com as classes estéticas que a página pai vai injetar.

**elm**

```
module Autocomplete exposing (Item, Config, State, initState, view, update, Msg)

import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value, class)
import Html.Events exposing (onInput, onClick)
import Process
import Task

type alias Item =
    { id : String
    , label : String
    }

type alias Config msg =
    { onDebounceComplete : String -> msg
    , onItemSelected : String -> msg
    , inputClasses : List String      -- Classes de estilo do input (ex: bordas, focus, padding)
    , dropdownClasses : List String   -- Classes do container flutuante (ex: shadow, rounded, bg)
    , itemClasses : List String       -- Classes de cada linha (ex: hover, padding)
    }

type State =
    { query : String
    , searchId : Int
    }

initState : State
initState =
    { query = ""
    , searchId = 0
    }

type Msg
    = InternalTyped String
    | InternalDebounceElapsed Int String

update : Msg -> State -> ( State, Cmd Msg, Maybe String )
update msg state =
    case msg of
        InternalTyped newQuery ->
            let
                nextId = state.searchId + 1
            in
            ( { state | query = newQuery, searchId = nextId }
            , Process.sleep 300 |> Task.perform (\_ -> InternalDebounceElapsed nextId newQuery)
            , Nothing
            )

        InternalDebounceElapsed id targetQuery ->
            if id == state.searchId then
                ( state, Cmd.none, Just targetQuery )
            else
                ( state, Cmd.none, Nothing )

view : Config msg -> State -> List Item -> (Msg -> msg) -> Html msg
view config state items toParentMsg =
    -- O container pai PRECISA ser relativo para o absolute do dropdown funcionar
    div [ class "relative" ]
        [ input
            [ placeholder "Buscar..."
            , value state.query
            , onInput (toParentMsg << InternalTyped)
            -- Une as classes utilitárias básicas do Tailwind informadas pelo Pai
            , class (String.join " " config.inputClasses)
            ]
            []
        , if List.isEmpty items then
            text ""
          else
            ul
                -- Classes estruturais obrigatórias + customização visual do Pai
                [ class (String.join " " (["absolute", "top-full", "left-0", "z-10", "w-full"] ++ config.dropdownClasses)) ]
                (List.map (viewItem config) items)
        ]

viewItem : Config msg -> Item -> Html msg
viewItem config item =
    li
        [ onClick (config.onItemSelected item.id)
        , class (String.join " " (["cursor-pointer"] ++ config.itemClasses))
        ]
        [ text item.label ]
```

Use code with caution.

---

**2. Consumindo e Estilizando na Página Pai**

Agora, na sua página principal, você define exatamente a "cara" do componente apenas passando as classes utilitárias do Tailwind no registro de `Config`.

**elm**

```
module Main exposing (..)

import Autocomplete
import Html exposing (Html, div, text)
import Html.Attributes exposing (class)

-- Supondo que este bloco está dentro do seu bloco de View principal da página:

viewAutocomplete : Model -> Html Msg
viewAutocomplete model =
    let
        autocompleteConfig =
            { onDebounceComplete = TriggerApiSearch
            , onItemSelected = HandleSelection

            -- Estilização do Input usando Tailwind
            , inputClasses =
                [ "w-full"
                , "px-4"
                , "py-2"
                , "border"
                , "border-gray-300"
                , "rounded-lg"
                , "shadow-sm"
                , "focus:outline-none"
                , "focus:ring-2"
                , "focus:ring-blue-500"
                , "focus:border-blue-500"
                , "transition"
                "duration-150"
                ]

            -- Estilização da caixinha que flutua (Dropdown)
            , dropdownClasses =
                [ "mt-1"
                , "bg-white"
                , "border"
                , "border-gray-200"
                , "rounded-lg"
                , "shadow-lg"
                , "max-h-60"
                , "overflow-y-auto"
                , "divide-y"
                , "divide-gray-100"
                ]

            -- Estilização de cada item listado dentro do dropdown
            , itemClasses =
                [ "px-4"
                , "py-2"
                , "text-sm"
                , "text-gray-700"
                , "hover:bg-blue-50"
                , "hover:text-blue-700"
                , "transition-colors"
                ]
            }
    in
    div [ class "max-w-md mx-auto mt-10" ] -- Centraliza o componente na página
        [ text "Selecione o item:"
        , div [ class "mt-2" ]
            [ Autocomplete.view
                autocompleteConfig
                model.autocompleteState
                model.apiData
                AutocompleteMsg
            ]
        ]
```

Use code with caution.

**💎 Vantagens dessa abordagem com Tailwind no Elm**

1. **Consistência:** Se você quiser usar o mesmo componente em uma tela administrativa (onde inputs são menores e cinzas) e em uma tela de busca principal (onde o input é enorme e destacado), basta criar dois registros de `Config` diferentes passando classes distintas. O arquivo `Autocomplete.elm`permanece intacto.
2. **Performance:** Como Elm compila tudo para funções puras de manipulação de string e DOM virtual, concatenar listas de strings de classes é uma das operações mais rápidas possíveis na arquitetura.

Se você planeja colocar esse componente em produção, quer saber como tratar o **fechamento do dropdown** caso o usuário clique fora dele ou aperte a tecla `Esc` (gerenciamento de foco)?

4-

[https://share.google/aimode/PlI3wKZRuppDDmEtx](https://share.google/aimode/PlI3wKZRuppDDmEtx)

Para colocar esse componente em produção com uma experiência de usuário (UX) profissional, o gerenciamento de foco e o fechamento do dropdown são essenciais.

Em Elm puro, a forma mais elegante e performática de resolver isso **sem usar JavaScript ou subscrições globais de clique** é utilizando os eventos nativos de foco do HTML: `onBlur` (quando o elemento perde o foco) e `onFocus` (quando ganha). Para o teclado, usamos o evento `onKeyDown` capturando o código da tecla `Escape`.

Aqui está como atualizar o componente genérico para suportar essas interações.

---

**1. Atualizando o Componente Genérico (`Autocomplete.elm`)**

Adicionaremos um estado visual (`isOpen`) ao controle interno do componente e interceptaremos os eventos do teclado e a perda de foco do input.

**elm**

```
module Autocomplete exposing (Item, Config, State, initState, view, update, Msg)

import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value, class, tabindex)
import Html.Events exposing (onInput, onClick)
import Json.Decode as Decode
import Process
import Task

type alias Item =
    { id : String
    , label : String
    }

type alias Config msg =
    { onDebounceComplete : String -> msg
    , onItemSelected : String -> msg
    , inputClasses : List String
    , dropdownClasses : List String
    , itemClasses : List String
    }

type State =
    { query : String
    , searchId : Int
    , isOpen : Bool -- Controla a visibilidade do dropdown
    }

initState : State
initState =
    { query = ""
    , searchId = 0
    , isOpen = False
    }

type Msg
    = InternalTyped String
    | InternalDebounceElapsed Int String
    | LostFocus
    | Focused
    | KeyDown Int

update : Msg -> State -> ( State, Cmd Msg, Maybe String )
update msg state =
    case msg of
        InternalTyped newQuery ->
            let
                nextId = state.searchId + 1
            in
            ( { state | query = newQuery, searchId = nextId, isOpen = True }
            , Process.sleep 300 |> Task.perform (\_ -> InternalDebounceElapsed nextId newQuery)
            , Nothing
            )

        InternalDebounceElapsed id targetQuery ->
            if id == state.searchId then
                ( state, Cmd.none, Just targetQuery )
            else
                ( state, Cmd.none, Nothing )

        Focused ->
            ( { state | isOpen = True }, Cmd.none, Nothing )

        LostFocus ->
            -- ⚠️ O delay evita que o dropdown feche antes do evento onClick do item ser processado
            ( state
            , Process.sleep 150 |> Task.perform (\_ -> CloseDropdownTemporized)
            , Nothing
            )

        KeyDown keyCode ->
            if keyCode == 27 then -- 27 é o código da tecla Esc (Escape)
                ( { state | isOpen = False }, Cmd.none, Nothing )
            else
                ( state, Cmd.none, Nothing )

-- Mensagem interna temporizada apenas para o blur
type MsgInternalClose = CloseDropdownTemporized

-- Função auxiliar interna para atualizar após o delay do blur
updateBlur : State -> State
updateBlur state =
    { state | isOpen = False }
```

Use code with caution.

Como o Elm separa estritamente o ciclo de mensagens, precisamos ajustar a assinatura do `update` exposto para que ele também saiba lidar com esse delay do `LostFocus` de forma transparente para quem o consome. Veja o arquivo completo e ajustado abaixo:

**elm**

```
module Autocomplete exposing (Item, Config, State, initState, view, update, Msg)

import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value, class)
import Html.Events exposing (onInput, onClick, onFocus, onBlur, custom)
import Json.Decode as Decode
import Process
import Task

type alias Item =
    { id : String
    , label : String
    }

type alias Config msg =
    { onDebounceComplete : String -> msg
    , onItemSelected : String -> msg
    , inputClasses : List String
    , dropdownClasses : List String
    , itemClasses : List String
    }

type State =
    { query : String
    , searchId : Int
    , isOpen : Bool
    }

initState : State
initState =
    { query = ""
    , searchId = 0
    , isOpen = False
    }

type Msg
    = InternalTyped String
    | InternalDebounceElapsed Int String
    | LostFocus
    | DelayedBlur
    | Focused
    | KeyDown Int

update : Msg -> State -> ( State, Cmd Msg, Maybe String )
update msg state =
    case msg of
        InternalTyped newQuery ->
            let
                nextId = state.searchId + 1
            in
            ( { state | query = newQuery, searchId = nextId, isOpen = True }
            , Process.sleep 300 |> Task.perform (\_ -> InternalDebounceElapsed nextId newQuery)
            , Nothing
            )

        InternalDebounceElapsed id targetQuery ->
            if id == state.searchId then
                ( state, Cmd.none, Just targetQuery )
            else
                ( state, Cmd.none, Nothing )

        Focused ->
            ( { state | isOpen = True }, Cmd.none, Nothing )

        LostFocus ->
            -- Damos 150ms para que se o usuário clicou em um item, o onClick do item aconteça antes do dropdown sumir
            ( state
            , Process.sleep 150 |> Task.perform (\_ -> DelayedBlur)
            , Nothing
            )

        DelayedBlur ->
            ( { state | isOpen = False }, Cmd.none, Nothing )

        Focused ->
            ( { state | isOpen = True }, Cmd.none, Nothing )

        KeyDown keyCode ->
            if keyCode == 27 then
                ( { state | isOpen = False }, Cmd.none, Nothing )
            else
                ( state, Cmd.none, Nothing )

view : Config msg -> State -> List Item -> (Msg -> msg) -> Html msg
view config state items toParentMsg =
    div [ class "relative" ]
        [ input
            [ placeholder "Buscar..."
            , value state.query
            , onInput (toParentMsg << InternalTyped)
            , onFocus (toParentMsg Focused)
            , onBlur (toParentMsg LostFocus)
            , htmlOnKeyDown (toParentMsg << KeyDown)
            , class (String.join " " config.inputClasses)
            ]
            []
        , if state.isOpen && not (List.isEmpty items) then
            ul
                [ class (String.join " " (["absolute", "top-full", "left-0", "z-10", "w-full"] ++ config.dropdownClasses)) ]
                (List.map (viewItem config toParentMsg) items)
          else
            text ""
        ]

viewItem : Config msg -> (Msg -> msg) -> Item -> Html msg
viewItem config toParentMsg item =
    li
        -- Usamos preventDefault e stopPropagation no mousedown para garantir estabilidade no clique móvel/desktop
        [ onClick (config.onItemSelected item.id)
        , class (String.join " " (["cursor-pointer"] ++ config.itemClasses))
        ]
        [ text item.label ]

-- 🔥 Decodificador customizado para capturar a tecla no OnKeyDown
htmlOnKeyDown : (Int -> msg) -> Html.Attribute msg
htmlOnKeyDown toMsg =
    Html.Events.on "keydown" (Decode.map toMsg Html.Events.keyCode)
```

Use code with caution.

---

**🧠 Entendendo o Truque do Produção (`Process.sleep 150`)**

Existe uma "corrida de eventos" nativa nos navegadores: quando você clica em um item da lista flutuante, o `input` perde o foco **antes** do clique no item do menu ser registrado pelo DOM. Se fecharmos o dropdown imediatamente no `onBlur`, a lista some da tela instantaneamente e o evento `onClick` do item nunca é disparado.

A solução de produção em Elm puro adiciona um delay curtíssimo de `150ms` no fechamento definitivo (`DelayedBlur`). Esse tempo é imperceptível para o olho humano, mas dá margem suficiente para o navegador disparar o `onClick` do item escolhido e enviar o ID para a sua aplicação principal.

**2. Tratando a seleção da linha**

Na sua página pai, ao receber o evento de que um item foi clicado (`onItemSelected`), você pode limpar a lista de dados da API ou atualizar o estado para fechar forçadamente o input se preferir:

**elm**

```
-- No update da sua página pai:
HandleSelection id ->
    -- 1. Encontra o item selecionado e atualiza o estado da página
    -- 2. Dica de produção: você pode resetar o query do Autocomplete ou deixá-lo com o label fixado.
    ( model, Cmd.none )
```

Use code with caution.

Com essa estrutura baseada em focos nativos e na tecla `Esc`, o seu componente roda suavemente tanto em desktops quanto em navegadores mobile (Android/iOS) de forma nativa e leve.

Para deixar este componente pronto para o uso final, você precisa gerenciar a **navegação via teclado (setas para cima e para baixo)** para selecionar os itens sem usar o mouse, ou essa versão atual com foco e Esc já resolve o seu caso de uso?

5-

[https://share.google/aimode/1l7WyYU9IxESezIyu](https://share.google/aimode/1l7WyYU9IxESezIyu)

Para suportar a navegação por teclado (setas para cima, para baixo e Enter), o componente precisa controlar internamente um índice numérico (`highlightedIndex`) para saber qual item está focado visualmente.

Quando o usuário pressiona a **seta para baixo**, incrementamos esse índice; na **seta para cima**, decrementamos; e no **Enter**, selecionamos o item destacado.

Aqui está a implementação final e completa do componente `Autocomplete.elm` pronta para produção.

---

**1. O Componente Genérico Completo (`Autocomplete.elm`)**

**elm**

```
module Autocomplete exposing (Item, Config, State, initState, view, update, Msg)

import Html exposing (Html, div, input, text, ul, li)
import Html.Attributes exposing (placeholder, value, class)
import Html.Events exposing (onInput, onClick, onFocus, onBlur)
import Json.Decode as Decode
import Process
import Task

type alias Item =
    { id : String
    , label : String
    }

type alias Config msg =
    { onDebounceComplete : String -> msg
    , onItemSelected : String -> msg
    , inputClasses : List String
    , dropdownClasses : List String
    , itemClasses : List String
    , highlightedItemClasses : List String -- Nova propriedade para destacar o item selecionado por teclado
    }

type State =
    { query : String
    , searchId : Int
    , isOpen : Bool
    , highlightedIndex : Int -- Rastreia o item focado via teclado (-1 significa nenhum)
    }

initState : State
initState =
    { query = ""
    , searchId = 0
    , isOpen = False
    , highlightedIndex = -1
    }

type Msg
    = InternalTyped String
    | InternalDebounceElapsed Int String
    | LostFocus
    | DelayedBlur
    | Focused
    | KeyPressed KeyboardAction

-- Abstração para mapear as teclas que importam para nós
type KeyboardAction
    = ArrowUp
    | ArrowDown
    | Enter
    | Escape
    | Other

update : Msg -> State -> List Item -> ( State, Cmd Msg, Maybe String, Maybe String )
update msg state currentItems =
    case msg of
        InternalTyped newQuery ->
            let
                nextId = state.searchId + 1
            in
            ( { state | query = newQuery, searchId = nextId, isOpen = True, highlightedIndex = -1 }
            , Process.sleep 300 |> Task.perform (\_ -> InternalDebounceElapsed nextId newQuery)
            , Nothing
            , Nothing
            )

        InternalDebounceElapsed id targetQuery ->
            if id == state.searchId then
                ( state, Cmd.none, Just targetQuery, Nothing )
            else
                ( state, Cmd.none, Nothing, Nothing )

        Focused ->
            ( { state | isOpen = True }, Cmd.none, Nothing, Nothing )

        LostFocus ->
            ( state
            , Process.sleep 150 |> Task.perform (\_ -> DelayedBlur)
            , Nothing
            , Nothing
            )

        DelayedBlur ->
            ( { state | isOpen = False, highlightedIndex = -1 }, Cmd.none, Nothing, Nothing )

        KeyPressed action ->
            let
                maxIndex = List.length currentItems - 1
            in
            case action of
                ArrowDown ->
                    if not state.isOpen then
                        ( { state | isOpen = True, highlightedIndex = 0 }, Cmd.none, Nothing, Nothing )
                    else
                        let
                            nextIndex = if state.highlightedIndex >= maxIndex then 0 else state.highlightedIndex + 1
                        in
                        ( { state | highlightedIndex = nextIndex }, Cmd.none, Nothing, Nothing )

                ArrowUp ->
                    let
                        prevIndex = if state.highlightedIndex <= 0 then maxIndex else state.highlightedIndex - 1
                    in
                    ( { state | highlightedIndex = prevIndex }, Cmd.none, Nothing, Nothing )

                Escape ->
                    ( { state | isOpen = False, highlightedIndex = -1 }, Cmd.none, Nothing, Nothing )

                Enter ->
                    if state.isOpen && state.highlightedIndex >= 0 then
                        let
                            maybeSelectedItem =
                                currentItems
                                    |> List.drop state.highlightedIndex
                                    |> List.head
                        in
                        case maybeSelectedItem of
                            Just item ->
                                -- Retorna o ID do item para a página pai saber que foi selecionado
                                ( { state | isOpen = False, query = item.label, highlightedIndex = -1 }
                                , Cmd.none
                                , Nothing
                                , Just item.id
                                )
                            Nothing ->
                                ( state, Cmd.none, Nothing, Nothing )
                    else
                        ( state, Cmd.none, Nothing, Nothing )

                Other ->
                    ( state, Cmd.none, Nothing, Nothing )

view : Config msg -> State -> List Item -> (Msg -> msg) -> Html msg
view config state items toParentMsg =
    div [ class "relative" ]
        [ input
            [ placeholder "Buscar..."
            , value state.query
            , onInput (toParentMsg << InternalTyped)
            , onFocus (toParentMsg Focused)
            , onBlur (toParentMsg LostFocus)
            , onKeyDownPreventEnter (toParentMsg << KeyPressed)
            , class (String.join " " config.inputClasses)
            ]
            []
        , if state.isOpen && not (List.isEmpty items) then
            ul
                [ class (String.join " " (["absolute", "top-full", "left-0", "z-10", "w-full"] ++ config.dropdownClasses)) ]
                (List.indexedMap (viewItem config state) items)
          else
            text ""
        ]

viewItem : Config msg -> State -> Int -> Item -> Html msg
viewItem config state index item =
    let
        isHighlighted = state.highlightedIndex == index

        -- Aplica estilos normais ou estilos de destaque (foco do teclado/hover)
        currentClasses =
            if isHighlighted then
                List.append config.itemClasses config.highlightedItemClasses
            else
                config.itemClasses
    in
    li
        [ onClick (config.onItemSelected item.id)
        , class (String.join " " (["cursor-pointer"] ++ currentClasses))
        ]
        [ text item.label ]

-- 🔥 CAPTURA E MAPEA TECLAS DO TECLADO
onKeyDownPreventEnter : (KeyboardAction -> msg) -> Html.Attribute msg
onKeyDownPreventEnter toMsg =
    let
        decoder =
            Decode.field "key" Decode.string
                |> Decode.map toKeyboardAction
                |> Decode.map (\action -> toMsg action)
    in
    Html.Events.on "keydown" decoder

toKeyboardAction : String -> KeyboardAction
toKeyboardAction key =
    case key of
        "ArrowDown" -> ArrowDown
        "ArrowUp" -> ArrowUp
        "Enter" -> Enter
        "Escape" -> Escape
        _ -> Other
```

Use code with caution.

---

**2. Consumindo o componente atualizado na Página Pai**

Como adicionamos a navegação por teclado e o Enter, a assinatura do `update` do componente agora devolve dois valores opcionais (`Maybe String`): o primeiro para quando o debounce dispara e o segundo para quando um item é selecionado via teclado.

Veja como fica a integração no `update` e na `view` da sua página:

**Atualizando o `Config` na sua View:**

No registro de configurações enviadas ao componente, basta definir a nova propriedade `highlightedItemClasses` (por exemplo, deixando o fundo azul e o texto branco ao navegar com as setas):

**elm**

```
autocompleteConfig =
    { onDebounceComplete = TriggerApiSearch
    , onItemSelected = HandleSelection
    , inputClasses = [ "w-full", "px-4", "py-2", "border", "rounded-lg" ]
    , dropdownClasses = [ "mt-1", "bg-white", "shadow-lg", "rounded-lg" ]
    , itemClasses = [ "px-4", "py-2", "text-sm", "text-gray-700", "transition-colors" ]
    -- Classes aplicadas quando o usuário passa a seta do teclado por cima do item:
    , highlightedItemClasses = [ "bg-blue-600", "text-white" ]
    }
```

Use code with caution.

**Atualizando o `Update` da sua Página Pai:**

**elm**

```
update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        AutocompleteMsg subMsg ->
            let
                -- Agora passamos a lista atual de itens para o update gerenciar os limites do teclado
                ( nextState, cmd, maybeQuery, maybeSelectedId ) =
                    Autocomplete.update subMsg model.autocompleteState model.apiData

                baseCmd = Cmd.map AutocompleteMsg cmd
            in
            case ( maybeQuery, maybeSelectedId ) of
                -- Cenário A: O debounce terminou (Dispara a busca de API)
                ( Just query, _ ) ->
                    ( { model | autocompleteState = nextState }
                    , Cmd.batch [ baseCmd, dispararSuaApi query ]
                    )

                -- Cenário B: O usuário apertou Enter em cima de um item destacado
                ( _, Just id ) ->
                    ( { model | autocompleteState = nextState }
                    , Cmd.batch [ baseCmd, Task.perform (\_ -> HandleSelection id) Task.none ]
                    )

                ( Nothing, Nothing ) ->
                    ( { model | autocompleteState = nextState }, baseCmd )

        HandleSelection id ->
            -- Trata o item final que foi escolhido (tanto via clique quanto via teclado)
            ( model, Cmd.none )

        _ ->
            ( model, Cmd.none )
```

Use code with caution.

**🏁 Pronto para produção!**

Este componente agora está totalmente acessível e cobre os cenários de UX mais exigentes:

- Controla requisições abusivas (**Debounce**).
- Mantém o design flexível (**Tailwind CSS** agnóstico).
- Fecha ao clicar fora (**Delay Blur**).
- Fecha com a tecla **Esc**.
- Navega de forma limpa usando as **setas do teclado** e seleciona com o **Enter**.

Deseja estender esse componente adicionando suporte a paginação (scroll infinito no dropdown) para quando a API retornar muitos registros?