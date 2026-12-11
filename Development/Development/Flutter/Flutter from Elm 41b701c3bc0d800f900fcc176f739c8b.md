# Flutter from Elm

[https://share.google/aimode/7fa9FPqk2ePowWosK](https://share.google/aimode/7fa9FPqk2ePowWosK)

**A diferença mais visível entre um código mínimo de Elm e um de Flutter está na estrutura: o Elm exige um ciclo explícito de dados desde a primeira linha, enquanto o Flutter permite começar com uma árvore de objetos visuais simples.**

Abaixo estão dois exemplos funcionais de um contador básico (com botão de incremento) para você comparar a sintaxe lado a lado.

---

**1. Código Mínimo em Elm (Arquitetura TEA)**

No Elm, mesmo para um simples contador, você define o estado (`Model`), as intenções (`Msg`), a regra de mudança (`update`) e o desenho (`view`) como funções puras separadas:

**elm**

```elm
module Main exposing (main)

import Browser
import Html exposing (Html, button, div, text)
import Html.Events exposing (onClick)

-- 1. MODEL (Estado)
type alias Model = Int

init : Model
init = 0

-- 2. UPDATE (Mensagens e Transição de Estado)
type Msg = Incrementar

update : Msg -> Model -> Model
update msg model =
    case msg of
        Incrementar ->
            model + 1

-- 3. VIEW (Interface)
view : Model -> Html Msg
view model =
    div []
        [ text (String.fromInt model)
        , button [ onClick Incrementar ] [ text "+" ]
        ]

main : Program () Model Msg
main =
    Browser.sandbox { init = init, update = update, view = view }
```

Use o código com cuidado.

---

**2. Código Mínimo em Flutter (Dart)**

No Flutter, o código usa classes orientadas a objetos (muito parecido com Java) e agrupa o estado e a interface dentro de um `StatefulWidget`:

**dart**

```dart
import'package:flutter/material.dart';void main() => runApp(const MaterialApp(home: ContadorPage()));// 1. WIDGET (Definição do Componente)class ContadorPageextends StatefulWidget {const ContadorPage({super.key});

  @override
  State<ContadorPage> createState() => _ContadorPageState();
}// 2. STATE + VIEW (Estado e Interface juntos)class _ContadorPageStateextends State<ContadorPage> {
  int _contador =0;// Equivalente ao Modelvoid _incrementar() {// Equivalente ao Update
    setState(() {
      _contador++;
    });
  }

  @override
  Widget build(BuildContext context) {// Equivalente à Viewreturn Scaffold(
      body: Column(
        children: [
          Text('$_contador'),
          ElevatedButton(
            onPressed: _incrementar,
            child:const Text('+'),
          ),
        ],
      ),
    );
  }
}
```

Use o código com cuidado.

---

**Principais Diferenças na Tradução Mental**

Se você já lê o código em Elm, basta mapear os seguintes pontos para ler qualquer tela em Flutter:

- **Listas de Filhos (`[]`):** No Elm, todo elemento HTML recebe uma lista de atributos e uma lista de filhos (`div [] [ ... ]`). No Flutter, widgets de layout como `Column` ou `Row` recebem uma lista explícita chamada `children: [ ... ]`.
- **Disparo de Atualização (`Msg` vs `setState`):** No Elm, o clique envia uma `Msg` que o runtime passa pela função `update` para gerar um novo estado imutável. No Flutter nativo, você altera a variável diretamente dentro de `setState(() { ... })`, que avisa o motor gráfico para rodar o método `build` novamente.
- **Tipagem e Construtores:** Como você vem de Java, repare que em Dart não é necessário usar a palavra `new` antes de `Scaffold()`, `Column()` ou `Text()`. Além disso, o `const` antes de widgets estáticos avisa o compilador que aquele pedaço da tela nunca muda, otimizando a memória.
- **Composição sem CSS:** No Elm você usa classes CSS ou estilos inline nos atributos. No Flutter, estilo e alinhamento são outros widgets envolvidos ao redor do elemento (por exemplo, envolver o `Column` com um widget `Center` para centralizar na tela).

*(Nota: Quando um app Flutter cresce, a comunidade substitui o `setState` pelo padrão **BLoC**, que separa exatamente o `Model`, a `Msg` (chamada de `Event`) e o `update` em uma classe separada — ficando idêntico ao código Elm acima).*

Se você quiser ver como esse mesmo exemplo ficaria usando **BLoC** (para comparar diretamente com a arquitetura do Elm) ou quiser ver como funciona um **fluxo de login com chamada HTTP** no Flutter, posso montar o código para você. Qual prefere?