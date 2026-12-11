# Pluto

- Research

[https://share.google/aimode/f3wuX7yIggIZ8CroR](https://share.google/aimode/f3wuX7yIggIZ8CroR)

**Sim, o [Pluto](https://github.com/FairwindsOps/pluto) segue em manutenção ativa e com suporte contínuo.** O projeto é mantido pela FairwindsOps, recebe commits frequentes e é atualizado regularmente com correções de vulnerabilidades e listas de APIs depreciadas do Kubernetes. [[1](https://github.com/FairwindsOps/pluto/releases), [2](https://checkops.com/tools/pluto)]

**O que comprova o status ativo**

- **Releases recentes:** O repositório conta com lançamentos constantes ao longo de 2026 (como a série `v5.24.x`, chegando à `v5.24.5`), incluindo atualizações de dependências, correções de CVEs e suporte às versões mais novas do Kubernetes (como 1.33 a 1.35+). [[1](https://circleci.com/developer/orbs/orb/fairwinds/pluto), [2](https://github.com/FairwindsOps/pluto/releases)]
- **Mudanças de infraestrutura recentes:** A partir da versão `v5.24.0`, os mantenedores migraram o registro oficial das imagens Docker para o Google Artifact Registry (`us-docker.pkg.dev/fairwinds-ops/oss/pluto`), descontinuando o `quay.io/fairwinds/pluto`, além de adotarem imagens assinadas com `cosign` e tags imutáveis. [[1](https://github.com/FairwindsOps/pluto), [2](https://pluto.docs.fairwinds.com/)]

**Pontos de atenção se você for adotá-lo**

- **Tags de imagem:** Como as tags flutuantes (`latest`, `v5`) foram removidas a partir da `v5.24.0`, você deve fixar a versão completa (ex.: `v5.24.5`) ou usar o `sha256` digest nos seus pipelines. [[1](https://github.com/FairwindsOps/pluto/releases), [2](https://github.com/FairwindsOps/pluto)]
- **Escopo de análise:** O Pluto é excelente para escanear arquivos estáticos (`detect-files`), charts/releases do Helm (`detect-helm`) e recursos ativos (`detect-api-resources`), sendo hoje o substituto ideal para o `kubent` em esteiras de CI/CD. [[1](https://medium.com/@rameshavutu/kubernetes-upgrade-deprecated-apis-kubent-pluto-30c917c77835), [2](https://checkops.com/tools/pluto)]

Se você já está usando ou pretende implementar o **Pluto**, me conte:

- Qual **versão do Kubernetes** você usa hoje e para qual pretende migrar
- Onde você quer rodar a checagem (**GitHub Actions/CI**, **Helm** ou **cluster ao vivo**)

Posso te passar os comandos e a configuração exata já adaptados para o novo registro de imagens.

Para validar a migração do **Kubernetes 1.34 para 1.35 usando [Kustomize](https://kustomize.io/)**, o fluxo ideal é renderizar os manifestos finais e enviá-los via pipe (`stdin`) para o comando `pluto detect`. [[1](https://medium.com/@rameshavutu/kubernetes-upgrade-deprecated-apis-kubent-pluto-30c917c77835)]

**1. Como rodar com Kustomize + Pluto**

Como o Kustomize gera o YAML consolidado (aplicando patches, overlays e componentes), não basta escanear os arquivos brutos — você deve renderizar cada ambiente primeiro:

**bash**

```
# Renderiza o overlay desejado e envia direto para o Pluto
kustomize build overlays/production | pluto detect - --target-versions k8s=v1.35.0
```

Use o código com cuidado.

*(Se preferir usar o Kustomize embutido no `kubectl`, substitua `kustomize build` por `kubectl kustomize`.)*

- **Dica para CI/CD.** Adicione `--ignore-deprecations` se quiser que o pipeline falhe apenas quando houver APIs **removidas** (que quebram o deploy) e não apenas marcadas como depreciadas.

**2. O que realmente muda no upgrade 1.34 → 1.35**

- **APIs REST.** O Kubernetes 1.35 **não remove nenhuma versão de API REST** em relação ao 1.34 (as últimas remoções de APIs core ocorreram no 1.32). Ainda assim, rodar o Pluto garante que nenhum chart de terceiros (caso você use `helmCharts` dentro do seu `kustomization.yaml`) ou manifesto antigo carregue APIs legadas. [[1](https://kubernetes.recipes/recipes/configuration/kubernetes-1-35-1-36-upgrade-checklist/)]
- **Pontos de atenção na infraestrutura (fora dos manifestos).** Os maiores impactos da versão 1.35 estão nos **nodes** e não nos YAMLs de aplicação:
    - **Fim do suporte a cgroup v1.** O `kubelet` agora bloqueia inicialização em sistemas com cgroup v1 por padrão (`FailCgroupV1=true`), exigindo nodes Linux com **cgroup v2**.
    - **containerd 1.x em fase final.** O 1.35 é a última versão a suportar o `containerd 1.x` (planeje a atualização para o `containerd 2.x`).
    - **kube-proxy IPVS depreciado.** Se você gerencia clusters próprios com IPVS, o modo recomendado passa a ser `nftables`. [[1](https://kubernetes.io/blog/2025/11/26/kubernetes-v1-35-sneak-peek/), [2](https://v1-35.docs.kubernetes.io/docs/tasks/administer-cluster/cluster-upgrade/), [3](https://kubernetes.recipes/recipes/configuration/kubernetes-1-35-1-36-upgrade-checklist/)]

**3. Validação complementar recomendada**

Além de checar os manifestos do Kustomize, vale validar o comportamento do seu código contra os schemas exatos da versão 1.35 usando o [**kubeconform**](https://github.com/yannh/kubeconform):

**bash**

```
kustomize build overlays/production | kubeconform -kubernetes-version1.35.0 -strict -summary
```

Use o código com cuidado.

Isso captura campos inválidos, tipos incorretos ou alterações de validação de schema antes mesmo de aplicar no cluster.

Se quiser integrar isso na sua esteira, me diga:

- Qual **ferramenta de CI/CD** você usa (GitHub Actions, GitLab CI, ArgoCD, Flux, etc.)
- Se o seu Kustomize também renderiza **charts Helm** (`helmCharts` generator)

Posso montar o snippet pronto para o seu pipeline.