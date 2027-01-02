
- Research

https://share.google/aimode/ufQ4HqLYLkIZjH2v9


Para saber se uma data/hora já passou de um limite (como 20 minutos) em Go, ==**use `time.Since(criadoEm) > 20*time.Minute` ou `time.Now().After(criadoEm.Add(20 * time.Minute))`**==.
As duas formas lidam bem com fuso horário e usam o relógio monotônico do Go quando o `time.Time` foi gerado no mesmo processo (evitando problemas se o relógio do sistema sofrer ajuste de NTP).

1. Checagem direta em memória (`time.Since`)
É a forma mais limpa e idiomática para validar expiração (sessão, cache, token, OTP):

go

```go
package main

import (
	"fmt"
	"time"
)

const ttl = 20 * time.Minute

func estaExpirada(criadoEm time.Time) bool {
	return time.Since(criadoEm) > ttl
}

func main() {
	agora := time.Now()
	fmt.Println(estaExpirada(agora.Add(-19 * time.Minute))) // false
	fmt.Println(estaExpirada(agora.Add(-21 * time.Minute))) // true
}
```

Use o código com cuidado.

Se quiser considerar inválida **exatamente** ao completar 20 minutos, troque `>` por `>=`.

2. Quando a data vem de banco, JSON ou API
Ao fazer _parse_ (ex: `time.Parse(time.RFC3339, valor)`) ou ler do banco, o `time.Time` não traz relógio monotônico — ele compara apenas o instante absoluto (equivalente em UTC). Mesmo assim, `time.Since` e `After` funcionam normalmente, desde que a string ou coluna tenha fuso horário definido:

go

```go
criadoEm, err := time.Parse(time.RFC3339, "2027-01-01T14:20:00-03:00")
if err != nil {
	return err
}

expiraEm := criadoEm.Add(20 * time.Minute)
invalida := !time.Now().Before(expiraEm) // true se agora >= expiraEm
```

Use o código com cuidado.

- **Atenção a datas sem fuso:** se o texto vier sem offset (ex: `"2027-01-01 14:20:00"`), `time.Parse` assume **UTC**. Se a origem estiver no horário de Brasília (`America/Sao_Paulo`), use `time.ParseInLocation("2006-01-02 15:04:05", valor, loc)` para não gerar uma diferença de 3 horas na conta.

3. Dica para testes determinísticos
Em vez de chamar `time.Now()` ou `time.Since()` direto dentro da regra de negócio, receba `agora time.Time` (ou injete `now func() time.Time`):

go

```go
func estaExpiradaEm(criadoEm, agora time.Time, limite time.Duration) bool {
	return agora.Sub(criadoEm) >= limite
}
```

Use o código com cuidado.

Assim você testa `19m59s` vs `20m00s` instantaneamente, sem `time.Sleep`. Para mais detalhes sobre comparação e relógio monotônico, veja a [documentação oficial do pacote time no pkg.go.dev](https://pkg.go.dev/time).

Se quiser ajustar para o seu cenário, me diga:

- O **formato de origem** da data (JSON RFC3339, banco SQL, timestamp Unix)
- Se há **fuso horário específico** envolvido

Posso montar a função de validação e os testes unitários prontos.