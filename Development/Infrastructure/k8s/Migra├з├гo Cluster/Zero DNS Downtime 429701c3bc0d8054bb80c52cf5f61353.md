# Zero DNS Downtime

- Research

[https://share.google/aimode/e2aVcPIWjl41KnJvQ](https://share.google/aimode/e2aVcPIWjl41KnJvQ)

Como você confirmou que o seu `ClusterIssuer` usa **HTTP-01** (`http01.ingress.class: traefik`), **copiar o Secret TLS existente (Opção A) é obrigatório para garantir zero downtime.**

Com **HTTP-01**, o Let's Encrypt valida o domínio fazendo uma requisição HTTP diretamente para o IP público para onde o DNS aponta no momento. Enquanto o DNS estiver apontando para `sfo3`, o novo cluster em `nyc3` **não conseguirá emitir um certificado novo** porque o Let's Encrypt baterá no cluster antigo (`sfo3`) e falhará no desafio `/.well-known/acme-challenge/`.

---

**Ordem Exata de Execução no Novo Cluster (`nyc3`)**

Para evitar que o Cert-Manager tente disparar um desafio HTTP-01 antes da hora e fique em estado de erro, siga esta sequência exata:

1. **Crie o Namespace** da aplicação no cluster `nyc3` (se não for `default`).
2. **Copie o Secret TLS** de `sfo3` para `nyc3` **antes** de aplicar o manifesto do `Ingress` / `Certificate`:
    
    **bash**
    
    ```bash
    kubectl --context=<contexto-sfo3> get secret <NOME_DO_SECRET> -n <NAMESPACE> -o json \
      | jq 'del(.metadata.uid, .metadata.resourceVersion, .metadata.creationTimestamp, .metadata.annotations, .metadata.ownerReferences)' \
      | kubectl --context=<contexto-nyc3> apply -f -
    
    ```
    
    Use o código com cuidado.
    
3. **Aplique o `ClusterIssuer`** (`letsencrypt-production`) em `nyc3`.*(Dica extra: se quiser evitar registrar uma nova conta ACME na Let's Encrypt, você também pode copiar o secret `letsencrypt-production` do namespace `cert-manager` de `sfo3` para `nyc3` usando o mesmo comando acima).*
4. **Aplique o `Ingress` / `Certificate` e os Pods da App** em `nyc3`.Como o `Secret` com `tls.crt` e `tls.key` já estará lá e ainda dentro da validade, o Cert-Manager **não tentará rodar o desafio HTTP-01 agora**. Ele apenas adotará o certificado existente (`READY = True`).
5. **Teste com `curl --resolve`** no seu Fedora 42 e **vire o DNS** para o Load Balancer de `nyc3`.
    1. curl
    
    ```hcl
    curl -I --resolve seu-dominio.com:443:<IP-DO-LB-NYC3> https://seu-dominio.com
    
    ```
    
    ```hcl
    curl -I --resolve api.owner.ability-app.com.br:443:164.90.245.181 https://api.owner.ability-app.com.br
    ```
    
6. Quando chegar a janela normal de renovação automática (faltando 30 dias para expirar), o DNS já estará apontando para `nyc3` há semanas, então o desafio **HTTP-01** renovará o certificado perfeitamente sem nenhuma intervenção manual.

Você gerencia o **DNS via Terraform/OpenTofu** (dentro desse mesmo projeto Terragrunt) ou altera os registros diretamente no **painel do provedor de DNS**?

Como você usa o **DigitalOcean DNS** ([**DigitalOcean Networking Domains**](https://cloud.digitalocean.com/networking/domains)), a virada será bem direta e você ganha uma vantagem extra no painel.

---

**O que observar no Painel da DigitalOcean**

1. **Verifique o TTL atual:**
    - Na tela do seu domínio em **Networking -> Domains**, olhe a coluna **TTL (seconds)** dos registros `A` que apontam para o Load Balancer de `sfo3`.
    - O padrão da DigitalOcean costuma ser **1800 segundos (30 minutos)** ou **3600 segundos (1 hora)**.
    - Edite esses registros agora e mude o TTL para **60** (ou **30**, que é o mínimo aceito pela DO).
2. **Recurso nativo de seleção de Load Balancer:**
    - Ao editar o registro `A` no painel da DigitalOcean, o campo **"Will direct to"** (Hostname/IP) lista automaticamente seus **Load Balancers** ativos na conta (mostrando a região ao lado do nome).
    - Isso evita erro de digitação de IP: basta selecionar o novo Load Balancer criado em **`nyc3`**.
3. **Atenção aos subdomínios (`CNAME` vs `A`):**
    - Se você tem subdomínios (como `://seudominio.com` ou `://seudominio.com`) configurados como **`CNAME`** apontando para `@` (o domínio raiz), você só precisa alterar o registro `A` raiz (`@`), e todos os `CNAME`s acompanham automaticamente.
    - Se forem registros **`A`** separados, lembre-se de baixar o TTL e atualizar o IP de cada um deles.
4. **Validação rápida pelo terminal (Fedora 42):**
    - Como a DigitalOcean usa servidores autoritativos próprios (`ns1.digitalocean.com`, `ns2.digitalocean.com`, `ns3.digitalocean.com`), você pode confirmar instantaneamente se o painel aplicou a mudança perguntando direto para o servidor deles antes mesmo da propagação global:
        
        **bash**
        
        ```
        dig @ns1.digitalocean.com seu-dominio.com +short
        ```
        
        Use o código com cuidado.
        

Você já tem o **código Terragrunt da infraestrutura atual de `sfo3`** mapeado para replicar em `nyc3`, ou parte dessa infra em `sfo3` foi criada manualmente pelo painel antes do Terragrunt?