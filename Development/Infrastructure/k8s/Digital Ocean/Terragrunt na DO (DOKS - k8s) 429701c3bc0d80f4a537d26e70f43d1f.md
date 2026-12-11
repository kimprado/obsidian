# Terragrunt na DO (DOKS - k8s)

- Resarch

[https://share.google/aimode/bSpgKFSvzz5hyLdm9](https://share.google/aimode/bSpgKFSvzz5hyLdm9)

[https://share.google/aimode/Fj6tIuhGlyhlvw89f](https://share.google/aimode/Fj6tIuhGlyhlvw89f)

Aqui está o **shell script único** pronto para gerar toda a hierarquia de pastas e arquivos HCL do **Terragrunt**.

Parametrizei o nome do business (`BUSINESS_NAME`), o domínio (`DOMAIN_NAME`) e o bucket do Spaces (`STATE_BUCKET`) logo no topo do script para você ajustar antes de rodar. Também corrigi um pequeno detalhe de sintaxe de lista (`[0]`) nos blocos de saída do `kube_config` e do `load_balancer.ingress` do Terraform para evitar qualquer erro de *index* na primeira execução.

**Script Gerador (`setup-terragrunt-do.sh`)**

**bash**

```bash
#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# PARÂMETROS CONFIGURÁVEIS (Edite antes de executar)
# ==============================================================================
BUSINESS_NAME="my-business"          # Nome real da sua empresa/projeto
REGION="sfo3"                        # Região da DigitalOcean
ENV="staging"                        # Ambiente
PREFIX="ability-staging"             # Prefixo para Cluster, VPC e Volumes
K8S_NS_DEV="ability-dev"             # Nome do namespace de dev
K8S_VERSION="1.31.1-do.0"            # Versão do Kubernetes (ajuste conforme prod)
DOMAIN_NAME="seudominio.com"         # Seu domínio raiz na DO
STATE_BUCKET="ability-tfstate-sfo3"  # Nome do Space na DO para o tfstate

BASE_DIR="digitalocean"
REGION_DIR="${BASE_DIR}/${BUSINESS_NAME}/${ENV}/regions/${REGION}"

echo "🚀 Criando estrutura Terragrunt em: ${REGION_DIR}..."

# 1. Criação da árvore de diretórios
mkdir -p "${REGION_DIR}/vpc"
mkdir -p "${REGION_DIR}/storage"
mkdir -p "${REGION_DIR}/eks-doks"

# 2. Root terragrunt.hcl (Backend DO Spaces + Providers)
cat <<EOF > "${BASE_DIR}/terragrunt.hcl"
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket                      = "${STATE_BUCKET}"
    key                         = "\${path_relative_to_include()}/terraform.tfstate"
    region                      = "us-east-1" # Dummy exigido pelo provider S3
    endpoint                    = "https://${REGION}.digitaloceanspaces.com"
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    force_path_style            = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<PROVIDER_EOF
terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.40"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.13"
    }
  }
}

provider "digitalocean" {}
PROVIDER_EOF
}
EOF

# 3. env.hcl (Variáveis do Ambiente)
cat <<EOF > "${BASE_DIR}/${BUSINESS_NAME}/${ENV}/env.hcl"
locals {
  environment = "${ENV}"
  prefix      = "${PREFIX}"
  k8s_ns_dev  = "${K8S_NS_DEV}"
  k8s_version = "${K8S_VERSION}"
  domain_name = "${DOMAIN_NAME}"
}
EOF

# 4. region.hcl (Variáveis da Região)
cat <<EOF > "${REGION_DIR}/region.hcl"
locals {
  region = "${REGION}"
}
EOF

# 5. Camada 1: VPC (Custo $0 - Permanente)
cat <<'EOF' > "${REGION_DIR}/vpc/terragrunt.hcl"
include "root" {
  path = find_in_parent_folders()
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
  reg = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

generate "vpc_resource" {
  path      = "main.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<TF_EOF
resource "digitalocean_vpc" "staging_vpc" {
  name     = "${local.env.prefix}-vpc"
  region   = "${local.reg.region}"
  ip_range = "10.20.0.0/16"
}

output "vpc_id" {
  value = digitalocean_vpc.staging_vpc.id
}
TF_EOF
}
EOF

# 6. Camada 2: Storage (Volumes Persistentes)
cat <<'EOF' > "${REGION_DIR}/storage/terragrunt.hcl"
include "root" {
  path = find_in_parent_folders()
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
  reg = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

generate "storage_resource" {
  path      = "main.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<TF_EOF
resource "digitalocean_volume" "traefik_acme" {
  region                  = "${local.reg.region}"
  name                    = "${local.env.prefix}-traefik-vol"
  size                    = 1
  initial_filesystem_type = "ext4"
  description             = "Volume persistente para acme.json do Traefik"
}

output "traefik_volume_id" {
  value = digitalocean_volume.traefik_acme.id
}
TF_EOF
}
EOF

# 7. Camada 3: Cluster DOKS + Namespaces + Traefik + DNS (Liga/Desliga)
cat <<'EOF' > "${REGION_DIR}/eks-doks/terragrunt.hcl"
include "root" {
  path = find_in_parent_folders()
}

dependency "vpc" {
  config_path = "../vpc"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
  reg = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

generate "cluster_resources" {
  path      = "main.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<TF_EOF
resource "digitalocean_kubernetes_cluster" "staging" {
  name                             = "${local.env.prefix}-cluster"
  region                           = "${local.reg.region}"
  version                          = "${local.env.k8s_version}"
  vpc_uuid                         = "${dependency.vpc.outputs.vpc_id}"
  auto_upgrade                     = false
  ha                               = false
  destroy_all_associated_resources = true

  node_pool {
    name       = "${local.env.prefix}-pool"
    size       = "s-2vcpu-4gb"
    auto_scale = true
    min_nodes  = 2
    max_nodes  = 3
  }
}

provider "kubernetes" {
  host                   = digitalocean_kubernetes_cluster.staging.endpoint
  token                  = digitalocean_kubernetes_cluster.staging.kube_config[0].token
  cluster_ca_certificate = base64decode(digitalocean_kubernetes_cluster.staging.kube_config[0].cluster_ca_certificate)
}

provider "helm" {
  kubernetes {
    host                   = digitalocean_kubernetes_cluster.staging.endpoint
    token                  = digitalocean_kubernetes_cluster.staging.kube_config[0].token
    cluster_ca_certificate = base64decode(digitalocean_kubernetes_cluster.staging.kube_config[0].cluster_ca_certificate)
  }
}

resource "kubernetes_namespace" "dev" {
  metadata {
    name = "${local.env.k8s_ns_dev}"
  }
}

resource "kubernetes_namespace" "staging" {
  metadata {
    name = "staging"
  }
}

resource "kubernetes_namespace" "traefik" {
  metadata {
    name = "traefik"
  }
}

resource "kubernetes_resource_quota" "dev_quota" {
  metadata {
    name      = "dev-quota"
    namespace = kubernetes_namespace.dev.metadata.name
  }
  spec {
    hard = {
      "requests.cpu"    = "1500m"
      "requests.memory" = "3Gi"
      "limits.cpu"      = "2"
      "limits.memory"   = "4Gi"
    }
  }
}

resource "helm_release" "traefik" {
  name       = "traefik"
  repository = "https://github.io"
  chart      = "traefik"
  namespace  = kubernetes_namespace.traefik.metadata.name
  wait       = true

  values = [
    yamlencode({
      service = {
        annotations = {
          "service.beta.kubernetes.io/do-loadbalancer-name" = "${local.env.prefix}-lb"
        }
      }
    })
  ]
}

data "kubernetes_service" "traefik_lb" {
  metadata {
    name      = "traefik"
    namespace = kubernetes_namespace.traefik.metadata.name
  }
  depends_on = [helm_release.traefik]
}

resource "digitalocean_record" "dev_wildcard" {
  domain = "${local.env.domain_name}"
  type   = "A"
  name   = "*.dev"
  value  = data.kubernetes_service.traefik_lb.status[0].load_balancer[0].ingress[0].ip
  ttl    = 60
}

resource "digitalocean_record" "staging_wildcard" {
  domain = "${local.env.domain_name}"
  type   = "A"
  name   = "*.staging"
  value  = data.kubernetes_service.traefik_lb.status[0].load_balancer[0].ingress[0].ip
  ttl    = 60
}

output "load_balancer_ip" {
  value = data.kubernetes_service.traefik_lb.status[0].load_balancer[0].ingress[0].ip
}
TF_EOF
}
EOF

echo "✅ Estrutura criada com sucesso!"
echo ""
echo "Próximos passos:"
echo "1. Exporte suas credenciais: DIGITALOCEAN_TOKEN, AWS_ACCESS_KEY_ID e AWS_SECRET_ACCESS_KEY"
echo "2. Acesse: cd ${REGION_DIR}"
echo "3. Execute: terragrunt run-all apply"

```

Use o código com cuidado.

**Como executar**

1. Salve o conteúdo acima em um arquivo `setup-terragrunt-do.sh` na raiz do seu repositório de infra.
2. Edite as variáveis no início do arquivo (`BUSINESS_NAME`, `DOMAIN_NAME`, `STATE_BUCKET` e `K8S_VERSION`).
3. Dê permissão e execute:
    
    **bash**
    
    ```
    chmod +x setup-terragrunt-do.sh
    ./setup-terragrunt-do.sh
    ```
    
    Use o código com cuidado.
    

Se quiser deixar esse fluxo ainda mais prático para o time, me avise se deseja:

- Adicionar um **Makefile** na raiz para ligar/desligar o cluster (`make up` / `make down`) sem precisar navegar entre as pastas do Terragrunt.
- Injetar os **values customizados do seu Traefik de produção** (como `certResolvers` e `entryPoints`) diretamente no bloco `helm_release.traefik` do script.

- Makefile / Traefik Helm Values

Aqui estão apenas as duas partes que ficaram faltando para você complementar o seu script manualmente: o **Makefile** e o bloco atualizado do **`helm_release.traefik`** (apontando para um arquivo externo `traefik-values.yaml`).

---

**1. Arquivo `Makefile` (na raiz do repositório)**

Crie o arquivo `Makefile` na raiz e ajuste a variável `BUSINESS_NAME` na primeira linha:

**makefile**

```makefile
BUSINESS_NAME := my-business
REGION_PATH   := digitalocean/$(BUSINESS_NAME)/staging/regions/sfo3
CLUSTER_PATH  := $(REGION_PATH)/eks-doks
CLUSTER_NAME  := ability-staging-cluster

.PHONY: help init-all up down kubeconfig status

help:
	@echo "Comandos disponíveis para gerenciar o ambiente staging (sfo3):"
	@echo "  make init-all    -> Cria toda a infra pela 1ª vez (VPC + Storage + Cluster + Traefik)"
	@echo "  make up          -> Liga o Cluster DOKS, Traefik, Load Balancer e atualiza DNS"
	@echo "  make down        -> Destrói Cluster, Traefik e Load Balancer (mantém VPC e Volumes)"
	@echo "  make kubeconfig  -> Baixa/atualiza as credenciais do cluster no ~/.kube/config"
	@echo "  make status      -> Mostra o IP atual do Load Balancer"

init-all:
	cd $(REGION_PATH) && terragrunt run-all apply --terragrunt-non-interactive

up:
	cd $(CLUSTER_PATH) && terragrunt apply -auto-approve
	@$(MAKE) kubeconfig

down:
	cd $(CLUSTER_PATH) && terragrunt destroy -auto-approve

kubeconfig:
	doctl kubernetes cluster kubeconfig save $(CLUSTER_NAME)

status:
	cd $(CLUSTER_PATH) && terragrunt output load_balancer_ip

```

Use o código com cuidado.

---

**2. Arquivo `traefik-values.yaml`**

Salve este arquivo dentro da pasta do cluster: `digitalocean/<BUSINESS_NAME>/staging/regions/sfo3/eks-doks/traefik-values.yaml`.

Assim você pode colar exatamente o seu `values.yaml` de produção e editar livremente sem poluir o HCL:

**yaml**

```yaml
service:
  annotations:
    service.beta.kubernetes.io/do-loadbalancer-name: "ability-staging-lb"

ports:
  web:
    redirectTo:
      port: websecure
  websecure:
    tls:
      enabled: true
      certResolver: letsencrypt

certResolvers:
  letsencrypt:
    email: "infra@seudominio.com" # Substitua pelo seu e-mail
    storage: "/data/acme.json"
    tlsChallenge: true
    # Se usar HTTP-01 em vez de TLS-01, comente a linha acima e descomente abaixo:
    # httpChallenge:
    #   entryPoint: web

persistence:
  enabled: true
  storageClass: "do-block-storage"
  size: "1Gi"
  path: "/data"

deployment:
  initContainers:
    - name: volume-permissions
      image: busybox:1.36
      command: ["sh", "-c", "touch /data/acme.json && chmod -v 600 /data/acme.json"]
      volumeMounts:
        - name: data
          mountPath: /data

```

Use o código com cuidado.

---

**3. Ajuste no `resource "helm_release" "traefik"` (no `eks-doks/terragrunt.hcl`)**

No seu `eks-doks/terragrunt.hcl`, substitua apenas o bloco `resource "helm_release" "traefik"` por este, que lê o arquivo `traefik-values.yaml` que você criou acima:

**hcl**

```hcl
resource "helm_release" "traefik" {
  name       = "traefik"
  repository = "https://github.io"
  chart      = "traefik"
  namespace  = kubernetes_namespace.traefik.metadata.name
  wait       = true

  values = [
    file("${path.module}/traefik-values.yaml")
  ]
}

```

Use o código com cuidado.

*(Nota: Como o Terragrunt gera o `main.tf` dentro do cache `.terragrunt-cache`, adicione `copy_terraform_lock_file = false` ou coloque o `traefik-values.yaml` via bloco `generate` no `terragrunt.hcl` caso o Terraform reclame de caminho relativo no cache. Se preferir evitar erro de path no cache do Terragrunt, use `file("${get_terragrunt_dir()}/traefik-values.yaml")` dentro do `terragrunt.hcl`).*

Se você usa **DNS-01 Challenge** na DigitalOcean (para certificados wildcard `*.dev.seudominio.com` usando `DO_AUTH_TOKEN`), me avise que eu te passo o snippet exato de variáveis de ambiente para adicionar no `traefik-values.yaml`.