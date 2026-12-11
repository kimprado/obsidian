# Migration Helm Chart 10.X → 20.x

Traefik 2.11+ and 3

```yaml
# Substitui o antigo service.ports.web / websecure
ports:
  web:
    nodePort: 30080
  websecure:
    nodePort: 30443

# Substitui o antigo service.type
service:
  spec:
    type: NodePort

# Mantém-se idêntico
providers:
  kubernetesIngress:
    publishedService:
      enabled: false

# Mantém-se idêntico
ingressClass:
  enabled: true
  isDefaultClass: true

# Substitui o antigo dashboard.enable: true
api:
  dashboard: true

ingressRoute:
  dashboard:
    enabled: true

```