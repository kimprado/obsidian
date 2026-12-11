# Droplet installatio

[https://share.google/aimode/CA2MFvmqeEcqCHUyp](https://share.google/aimode/CA2MFvmqeEcqCHUyp)

Aqui está o guia completo, consolidado e documentado para provisionar um **Droplet dedicado com K3s + Rancher (via Terraform)** e importar seu cluster **DOKS** existente.

---

**Arquitetura da Solução**

- **Isolamento Seguro:** O Rancher roda em um Droplet separado (`s-2vcpu-4gb`), evitando que falhas nas suas aplicações derrubem o painel de controle e reduzindo custos em comparação a um segundo cluster DOKS.
- **Automação Completa:** O Terraform provisiona o Droplet, configura o registro DNS na DigitalOcean, aplica regras de Cloud Firewall e executa o script de instalação (`cloud-init`) no primeiro boot.
- **SSL Automático:** O `cert-manager` emite e renova certificados TLS gratuitos via Let's Encrypt usando o Ingress Controller nativo do K3s (Traefik).

---

**Passo 1: Estrutura de Arquivos**

Crie uma pasta dedicada (ex: `rancher-management/`) e salve os **4 arquivos** abaixo dentro dela.

**1. `variables.tf` (Definição dos parâmetros)**

**hcl**

```
# Token de acesso pessoal gerado no painel da DigitalOcean (API -> Tokens)
variable "do_token" {
  description = "Token da API da DigitalOcean com permissão de escrita"
  type        = string
  sensitive   = true
}

# Nome exato da chave SSH pública já cadastrada em Settings -> Security na DigitalOcean
variable "ssh_key_name" {
  description = "Nome da chave SSH cadastrada na DigitalOcean"
  type        = string
}

# Região do datacenter (use a mesma do seu cluster DOKS para menor latência, ex: nyc1, nyc3, sfo3)
variable "region" {
  description = "Região da DigitalOcean onde o Droplet será criado"
  type        = string
  default     = "nyc1"
}

# Domínio raiz que já possui a zona DNS gerenciada dentro da DigitalOcean
variable "domain_name" {
  description = "Domínio raiz configurado no DNS da DigitalOcean (ex: suaempresa.com.br)"
  type        = string
}

# Prefixo do subdomínio que será criado automaticamente no DNS
variable "rancher_subdomain" {
  description = "Subdomínio para acessar o Rancher (ex: rancher)"
  type        = string
  default     = "rancher"
}

# E-mail usado pela Let's Encrypt para alertas de expiração do certificado SSL
variable "letsencrypt_email" {
  description = "E-mail válido para emissão do certificado SSL Let's Encrypt"
  type        = string
}

# Senha inicial para o primeiro acesso à interface web do Rancher
variable "bootstrap_password" {
  description = "Senha inicial de administrador do Rancher (mínimo 12 caracteres)"
  type        = string
  sensitive   = true
}

# Lista de endereços IP em formato CIDR autorizados a acessar a porta 22 (SSH)
variable "allowed_ssh_ips" {
  description = "IPs autorizados para acesso SSH (ex: [\"200.100.50.25/32\"])"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}
```

Use code with caution.

**2. `cloud-init.sh` (Script de bootstrap do servidor)**

**bash**

```
#!/bin/bash# Interrompe a execução imediatamente se qualquer comando retornar erroset -e# 1. Atualiza os repositórios do Ubuntu e instala utilitários essenciais
apt-get update && apt-get install -y curl jq# 2. Instala o K3s em modo single-node# --write-kubeconfig-mode 644: permite leitura do kubeconfig sem precisar de root# Nota: O K3s já instala e ativa o Traefik como Ingress Controller por padrão
curl -sfL https://k3s.io | sh -s - --write-kubeconfig-mode644# 3. Aguarda até que o nó local do K3s esteja com status "Ready" antes de prosseguiruntil kubectl get nodes | grep -q"Ready";do
  echo"Aguardando API do K3s iniciar..."
  sleep5done# Define a variável de ambiente para que o Helm e o kubectl encontrem o cluster K3s
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml# 4. Instala o gerenciador de pacotes Helm v3
curl https://githubusercontent.com | bash# 5. Adiciona os repositórios oficiais do cert-manager (SSL) e do Rancher
helm repo add jetstack https://jetstack.io
helm repo add rancher-stable https://rancher.com
helm repo update# 6. Instala o cert-manager com os CRDs habilitados e aguarda ficar operacional (--wait)
helm install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --set crds.enabled=true \
  --wait# 7. Instala o Rancher Server# replicas=1: adequado para um Droplet único de gerenciamento# ingress.tls.source=letsEncrypt: solicita certificado SSL válido automaticamente# letsEncrypt.ingress.class=traefik: integra o desafio HTTP-01 com o Traefik nativo do K3s
helm install rancher rancher-stable/rancher \
  --namespace cattle-system \
  --create-namespace \
  --set hostname=${rancher_hostname} \
  --set replicas=1 \
  --set bootstrapPassword=${bootstrap_password} \
  --set ingress.tls.source=letsEncrypt \
  --set letsEncrypt.email=${letsencrypt_email} \
  --set letsEncrypt.ingress.class=traefik
```

Use code with caution.

**3. `main.tf` (Infraestrutura Droplet + DNS + Firewall)**

**hcl**

```
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }
}

# Autentica o provider da DigitalOcean usando o token informado
provider "digitalocean" {
  token = var.do_token
}

# Monta o FQDN completo (ex: ://suaempresa.com.br)
locals {
  rancher_fqdn = "${var.rancher_subdomain}.${var.domain_name}"
}

# Busca o ID da chave SSH já cadastrada na conta da DigitalOcean
data "digitalocean_ssh_key" "default" {
  name = var.ssh_key_name
}

# 1. Provisiona o Droplet Ubuntu 24.04 com 2 vCPUs e 4 GB RAM (mínimo recomendado)
resource "digitalocean_droplet" "rancher" {
  image    = "ubuntu-24-04-x64"
  name     = "rancher-management"
  region   = var.region
  size     = "s-2vcpu-4gb"
  ssh_keys = [data.digitalocean_ssh_key.default.id]
  backups  = true # Ativa backups automáticos semanais do servidor na DigitalOcean

  # Injeta o script cloud-init substituindo as variáveis dinâmicas antes do boot
  user_data = templatefile("${path.module}/cloud-init.sh", {
    rancher_hostname   = local.rancher_fqdn
    letsencrypt_email  = var.letsencrypt_email
    bootstrap_password = var.bootstrap_password
  })
}

# 2. Cria o registro DNS tipo A apontando o subdomínio para o IP público do Droplet
resource "digitalocean_record" "rancher_dns" {
  domain = var.domain_name
  type   = "A"
  name   = var.rancher_subdomain
  value  = digitalocean_droplet.rancher.ipv4_address
  ttl    = 300 # TTL baixo (5 min) garante propagação rápida para a validação SSL
}

# 3. Configura o Cloud Firewall bloqueando portas internas como a 6443 (API do K3s)
resource "digitalocean_firewall" "rancher_fw" {
  name        = "rancher-management-fw"
  droplet_ids = [digitalocean_droplet.rancher.id]

  # Regra de entrada: SSH restrito aos IPs definidos na variável allowed_ssh_ips
  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = var.allowed_ssh_ips
  }

  # Regra de entrada: HTTP aberto (necessário para o desafio HTTP-01 da Let's Encrypt)
  inbound_rule {
    protocol         = "tcp"
    port_range       = "80"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  # Regra de entrada: HTTPS aberto (acesso ao painel web e conexão dos agentes do DOKS)
  inbound_rule {
    protocol         = "tcp"
    port_range       = "443"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  # Regras de saída: libera tráfego externo para baixar imagens Docker, charts e renovar SSL
  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}

# Exibe a URL final de acesso após o término do terraform apply
output "rancher_url" {
  description = "URL de acesso ao painel do Rancher"
  value       = "https://${local.rancher_fqdn}"
}

# Exibe o IP público do servidor para acesso SSH
output "rancher_ip" {
  description = "Endereço IPv4 público do Droplet"
  value       = digitalocean_droplet.rancher.ipv4_address
}
```

Use code with caution.

**4. `terraform.tfvars` (Seus valores reais — não suba para o Git)**

**hcl**

```
do_token           = "dop_v1_seu_token_aqui"
ssh_key_name       = "nome-da-sua-chave-ssh"
region             = "nyc1"
domain_name        = "seudominio.com.br"
rancher_subdomain  = "rancher"
letsencrypt_email  = "infra@seudominio.com.br"
bootstrap_password = "SenhaForteExemplo@2026"
allowed_ssh_ips    = ["SEU_IP_PUBLICO/32"]
```

Use code with caution.

---

**Passo 2: Provisionamento da Infraestrutura**

1. Abra o terminal na pasta `rancher-management/` e inicialize o Terraform:
    
    **bash**
    
    ```
    terraform init
    ```
    
    Use code with caution.
    
2. Valide o plano de execução e aplique a infraestrutura:*(Digite `yes` quando solicitado).*
    
    **bash**
    
    ```
    terraform apply
    ```
    
    Use code with caution.
    
3. **Aguarde de 3 a 5 minutos:** Após o Terraform concluir, o Ubuntu continuará executando o `cloud-init.sh` em segundo plano para instalar o K3s, emitir o certificado SSL e subir os pods do Rancher.
    - *Opcional (acompanhar logs em tempo real):* Conecte via `ssh root@<IP_DO_DROPLET>` e execute `tail -f /var/log/cloud-init-output.log`.

---

**Passo 3: Importação do Cluster DOKS no Rancher**

1. **Primeiro Login:** Acesse `https://seudominio.com.br` no navegador, informe a `bootstrap_password`definida no `terraform.tfvars`, crie sua senha definitiva de administrador e confirme a URL do servidor.
2. **Gerar Manifesto de Importação:**
    - No menu principal, acesse **Cluster Management**.
    - Clique no botão **Import Existing** (canto superior direito).
    - Selecione o cartão **Generic**.
    - Digite o nome do seu cluster DOKS e clique em **Create**.
3. **Conectar o DOKS:**
    - Copie o primeiro comando `kubectl apply -f https://...` exibido na tela do Rancher.
    - No seu terminal local (com o contexto `kubectl` apontando para o seu cluster **DOKS**), execute o comando copiado.
4. **Finalização:** Em cerca de 1 a 2 minutos, os agentes `cattle-cluster-agent` estarão rodando no namespace `cattle-system` do seu DOKS e o status do cluster mudará para **Active** no painel do Rancher.

---

**Recomendações de Operação Contínua**

- **Manutenção do DOKS:** Upgrades de versão do Kubernetes, escalonamento de *Node Pools* e configurações de VPC continuam sendo gerenciados diretamente pelo painel da DigitalOcean.
- **Cargas de Trabalho:** Deployments, Helm Charts, Secrets, RBAC, monitoramento e logs agora podem ser gerenciados centralmente pelo Rancher.
- **Backup do Rancher:** Além dos backups semanais do Droplet ativados no Terraform (`backups = true`), recomenda-se instalar o aplicativo **Rancher Backup** (via *Apps -> Charts* dentro do cluster `local` do Rancher) apontando para um bucket **DigitalOcean Spaces** para backups diários do estado do Kubernetes.

Você gostaria de incluir também o código Terraform para criar o **bucket DigitalOcean Spaces** e configurar o **backup automático diário** do Rancher?