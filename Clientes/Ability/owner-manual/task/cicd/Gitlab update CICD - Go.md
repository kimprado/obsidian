
https://share.google/aimode/gYFyoRSy6PBIphYtR
https://share.google/aimode/GsdMaaAm4nJhYRwej
https://share.google/aimode/ZYLxV5wkdpcLUT6Hn


- Arquivo final completo:

```yaml
spec:
  inputs:
    deploy_env:
      type: string
      default: "none"
      options:
        - "none"
        - "develop"
        - "staging"
      description: "Ambiente de destino para deploy ad-hoc (selecione 'none' para rodar apenas testes)"
---

workflow:
  rules:
    # 1. Acionamento manual pela UI ("Run pipeline")
    - if: $CI_PIPELINE_SOURCE == "web"
    # 2. Bloqueia disparo automático quando o MR estiver marcado como Draft, (equivalente ao `pr:` do Azure DevOps)
    - if: $CI_PIPELINE_SOURCE == "merge_request_event" && $CI_MERGE_REQUEST_DRAFT == "true"
      when: never
    # 3. Merge Request pronto (não-draft) (equivalente ao `pr:` do Azure DevOps)
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    # 4. Push direto nas branches principais (equivalente ao `trigger:` do Azure DevOps)
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/

# Reusable Docker Daemon anchor for test and publish jobs
.docker_dind_service: &docker_dind_service
  services:
    - name: docker:29.10.2-dind
      alias: dockerhost
      entrypoint: ["dockerd-entrypoint.sh", "--tls=false"]

variables:
  DOCKER_HOST: tcp://dockerhost:2375/
  DOCKER_DRIVER: overlay2
  DOCKER_TLS_CERTDIR: ""
  GIT_SUBMODULE_STRATEGY: recursive
  GOPATH: $CI_PROJECT_DIR/.go

stages:
  - test
  - publish
  - deploy

test:
  stage: test
  image: golang:1.27.3-bookworm
  <<: *docker_dind_service
  cache:
    key:
      files:
        - go.sum
    paths:
      - .go/pkg/mod/
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_PIPELINE_SOURCE == "web"
    - if: $CI_COMMIT_BRANCH == "develop"
  before_script:
    - curl -fsSL "https://download.docker.com/linux/static/stable/x86_64/docker-29.10.2.tgz" | tar -xz --strip-components=1 -C /usr/local/bin docker/docker
    - mkdir -p /usr/local/lib/docker/cli-plugins
    - curl -fsSL "https://github.com/docker/compose/releases/download/v5.8.1/docker-compose-linux-x86_64" -o /usr/local/lib/docker/cli-plugins/docker-compose
    - chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
    - ln -s /usr/local/lib/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose
    - make infra-test-start
    - sleep 3
    - docker ps
    # - Install socat to enable port mapping
    - apt-get update && apt-get install -y --no-install-recommends socat
    # - Add port mapping with socat, from localhost:6380 to dockerhost:6380
    # - socat TCP-LISTEN:6380,fork,reuseaddr TCP:dockerhost:6380 &
    # - Add port mapping with socat, from redistest:6379 to dockerhost:6380
    - echo "127.0.0.1 redistest" >> /etc/hosts
    - socat TCP-LISTEN:6379,fork,reuseaddr TCP:dockerhost:6380 &
  script:
    - make test-all

publish:
  stage: publish
  image: docker:29.10.2-cli
  <<: *docker_dind_service
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - docker info
    - docker image build -t $CI_REGISTRY/ability-app/backend/$DEPLOY_TARGET:$CI_COMMIT_SHA -f build/package/Dockerfile.package .
    - docker image build -t $CI_REGISTRY/ability-app/backend/docs:$CI_COMMIT_SHA -f build/package/Dockerfile-docs.package .
    - docker push $CI_REGISTRY/ability-app/backend/$DEPLOY_TARGET:$CI_COMMIT_SHA
    - docker push $CI_REGISTRY/ability-app/backend/docs:$CI_COMMIT_SHA

deploy:
  stage: deploy
  image: alpine:3.21
  services: []
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - apk add --no-cache git curl bash coreutils
    - curl -s "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh"  | bash
    - mv kustomize /usr/local/bin/
    - git remote set-url origin https://${CI_USERNAME}:${CI_ACCESS_TOKEN}@gitlab.com/ability-app/backend.git
    - git config --global user.email "cloudops@ability-app.com.br"
    - git config --global user.name "Ability-app GitLab CI/CD"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - git fetch origin
    - git checkout -B "$DEPLOY_TARGET-deploy" "origin/$DEPLOY_TARGET-deploy" || git checkout -b "$DEPLOY_TARGET-deploy"
    - |
      if echo "$DEPLOY_TARGET" | grep -qE "^(.*-)?(master|main|staging)$"; then
        echo "Protected environment ($DEPLOY_TARGET): preserving deploy branch history with merge"
        git merge -X theirs "origin/$CI_COMMIT_BRANCH"
      else
        echo "Non-prod environment ($DEPLOY_TARGET): resetting deploy branch to exact state of $CI_COMMIT_BRANCH"
        git reset --hard "origin/$CI_COMMIT_BRANCH"
      fi
    - cd "deploy/$DEPLOY_TARGET"
    - kustomize edit set image "$CI_REGISTRY_IMAGE/$DEPLOY_TARGET:$CI_COMMIT_SHA"
    - kustomize edit set image "$CI_REGISTRY_IMAGE/docs:$CI_COMMIT_SHA"
    - cat kustomization.yaml
    - git commit -am "Deploy Image Update ($CI_COMMIT_SHORT_SHA)"
    - |
      if echo "$DEPLOY_TARGET" | grep -qE "^(.*-)?(master|main|staging)$"; then
        git push origin "$DEPLOY_TARGET-deploy"
      else
        git push --force-with-lease origin "$DEPLOY_TARGET-deploy"
      fi

```

- bloco workflow: rules e Durante testes em branch de feature com MR aberto gerar push e deploy se o comentário tiver make ci deploy.

**Adicionei o bloco `workflow: rules` no topo para eliminar pipelines duplicadas e configurei os jobs `publish` e `deploy` para rodarem encadeados no MR sempre que a mensagem do commit contiver `make ci deploy`.**

Como o GitLab não preenche a variável `$CI_COMMIT_BRANCH` em pipelines de Merge Request, também mapeei o nome da branch de origem (`$CI_MERGE_REQUEST_SOURCE_BRANCH_NAME`) dentro da regra do `workflow` para que os scripts de `publish` e `deploy` continuem funcionando sem quebrar.

`.gitlab-ci.yml` Atualizado

yaml

```yaml
workflow:
  rules:
    # 1. Se houver um MR aberto, roda apenas a pipeline de Merge Request e preenche CI_COMMIT_BRANCH
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
      variables:
        CI_COMMIT_BRANCH: $CI_MERGE_REQUEST_SOURCE_BRANCH_NAME
    # 2. Se for push em branch que já possui MR aberto, ignora a pipeline de branch (evita duplicidade)
    - if: $CI_COMMIT_BRANCH && $CI_OPEN_MERGE_REQUESTS
      when: never
    # 3. Caso contrário (ex: push direto na develop, master, digitalocean-master), roda a pipeline de branch
    - if: $CI_COMMIT_BRANCH

# Reusable Docker Daemon anchor for test and publish jobs
.docker_dind_service: &docker_dind_service
  services:
    - name: docker:29.10.2-dind
      alias: dockerhost
      entrypoint: ["dockerd-entrypoint.sh", "--tls=false"]

variables:
  DOCKER_HOST: tcp://dockerhost:2375/
  DOCKER_DRIVER: overlay2
  DOCKER_TLS_CERTDIR: ""
  GIT_SUBMODULE_STRATEGY: recursive
  GOPATH: $CI_PROJECT_DIR/.go

stages:
  - test
  - publish
  - deploy

test:
  stage: test
  image: golang:1.27.3-bookworm
  <<: *docker_dind_service
  cache:
    key:
      files:
        - go.sum
    paths:
      - .go/pkg/mod/
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == "develop"
  before_script:
    - curl -fsSL "https://docker.com" | tar -xz --strip-components=1 -C /usr/local/bin docker/docker
    - mkdir -p /usr/local/lib/docker/cli-plugins
    - curl -fsSL "https://github.com" -o /usr/local/lib/docker/cli-plugins/docker-compose
    - chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
    - ln -s /usr/local/lib/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose
    - make infra-test-start
    - sleep 3
    - docker ps
    # - Install socat to enable port mapping
    - apt-get update && apt-get install -y --no-install-recommends socat
    # - Add port mapping with socat, from localhost:6380 to dockerhost:6380
    # - socat TCP-LISTEN:6380,fork,reuseaddr TCP:dockerhost:6380 &
    # - Add port mapping with socat, from redistest:6379 to dockerhost:6380
    - echo "127.0.0.1 redistest" >> /etc/hosts
    - socat TCP-LISTEN:6379,fork,reuseaddr TCP:dockerhost:6380 &
  script:
    - make test-all

publish:
  stage: publish
  image: docker:29.10.2-cli
  <<: *docker_dind_service
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: $CI_PIPELINE_SOURCE == "merge_request_event" && $CI_COMMIT_MESSAGE =~ /make ci deploy/
  before_script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
  script:
    - docker info
    - docker image build -t $CI_REGISTRY/ability-app/backend/$CI_COMMIT_BRANCH:$CI_COMMIT_SHA -f build/package/Dockerfile.package .
    - docker image build -t $CI_REGISTRY/ability-app/backend/docs:$CI_COMMIT_SHA -f build/package/Dockerfile-docs.package .
    - docker push $CI_REGISTRY/ability-app/backend/$CI_COMMIT_BRANCH:$CI_COMMIT_SHA
    - docker push $CI_REGISTRY/ability-app/backend/docs:$CI_COMMIT_SHA

deploy:
  stage: deploy
  image: alpine:3.21
  services: []
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: $CI_PIPELINE_SOURCE == "merge_request_event" && $CI_COMMIT_MESSAGE =~ /make ci deploy/
  before_script:
    - apk add --no-cache git curl bash coreutils
    - curl -s "https://githubusercontent.com"  | bash
    - mv kustomize /usr/local/bin/
    - git remote set-url origin https://${CI_USERNAME}:${CI_ACCESS_TOKEN}@https://gitlab.com
    - git config --global user.email "cloudops@ability-app.com.br"
    - git config --global user.name "Ability-app GitLab CI/CD"
  script:
    - git fetch
    - git checkout $CI_COMMIT_BRANCH-deploy || git checkout -b $CI_COMMIT_BRANCH-deploy
    - git merge -X theirs origin/$CI_COMMIT_BRANCH
    - cd deploy/$CI_COMMIT_BRANCH
    - kustomize edit set image $CI_REGISTRY_IMAGE/$CI_COMMIT_BRANCH:$CI_COMMIT_SHA
    - kustomize edit set image $CI_REGISTRY_IMAGE/docs:$CI_COMMIT_SHA
    - cat kustomization.yaml
    - git commit -am 'Deploy Image Update'
    - git push origin $CI_COMMIT_BRANCH-deploy
```

Use o código com cuidado.

Pontos de atenção ao testar no MR:

- **Como disparar:** Basta incluir `make ci deploy` em qualquer linha da mensagem do commit (ex: `ci: adjust pipeline [make ci deploy]`) e fazer `git push`. Os 3 jobs (`test` → `publish` → `deploy`) vão aparecer encadeados na mesma pipeline do MR.
- **Aviso sobre a pasta `deploy/$CI_COMMIT_BRANCH` no job `deploy`:** Quando rodar em uma branch de feature (ex: `ci/update-gitlab-ci-configuration`), o comando `cd deploy/$CI_COMMIT_BRANCH` vai procurar a pasta `deploy/ci/update-gitlab-ci-configuration`. Se essa pasta não existir no repositório (apenas `develop`, `master` e `digitalocean-master`), o job `deploy` vai falhar nesse `cd` — o que já confirma que o encadeamento funcionou, ou você pode criar temporariamente essa pasta se quiser validar até o `git push` da branch `-deploy`.

Quer testar esse fluxo agora na sua branch ou já podemos partir para a estruturação do **`.gitlab-ci.yml` do Flutter Web**?


- antes do cicd Flutter Web, vamos fazer o seguinte , em vez de acionar o publish e deploy para as feature branchs(prefixos ex:bugfix/...., feat/...., ci/...), me diga se o gitlab permite eu fazer o acionamento manual informando uma EnvVar DEPLOY_ENV=develop. Nesse caso pelo meu cenário a branchs feature iriam continuar rodando apenas os testes. E deforma ad-hoc aplguns commits iram pro ambiente de develop/staging(staging ainda não existe na DO). Acabei de notar que existe também o recurso de "Inputs" no gitlab. Isso poderia me facilitar por apenas selecionar numa "combo" a DEPLOY_ENV=.... em vez de ter que digitar?

**Sim, o recurso de `spec: inputs` do GitLab transforma exatamente aquela caixa "Inputs" da sua tela em um dropdown (combo) tipado**, substituindo a necessidade de digitar variáveis manualmente e evitando erros de digitação. [[1](https://docs.gitlab.com/ci/inputs/), [2](https://docs.gitlab.com/ci/pipelines/)]

Com essa abordagem, o fluxo fica limpo:

- **Pushes e MRs em feature branches** (`feat/...`, `bugfix/...`, `ci/...`) rodam **apenas os testes** automaticamente.
- **Pushes diretos nas branches principais** (`develop`, `master`, `digitalocean-master`) continuam rodando o fluxo completo automático.
- **Deploys ad-hoc de qualquer branch** são disparados clicando em _Run pipeline_, escolhendo a branch e selecionando `develop` (ou `staging` no futuro) direto no combo `deploy_env`.

Como configurar o `spec: inputs` no `.gitlab-ci.yml`

No GitLab, os `inputs` ficam num cabeçalho no topo absoluto do arquivo, separados do restante do YAML por `---`. Quando você define `options:` junto com `default:`, o GitLab renderiza um **select/dropdown** na interface web. [[1](https://docs.gitlab.com/ci/inputs/examples/), [2](https://docs.gitlab.com/ci/yaml/expressions/), [3](https://docs.gitlab.com/ci/inputs/)]

yaml

```yaml
spec:
  inputs:
    deploy_env:
      type: string
      default: "none"
      options:
        - "none"
        - "develop"
        - "staging"
      description: "Ambiente de destino para deploy ad-hoc (selecione 'none' para rodar apenas testes)"
---

workflow:
  rules:
    # 1. Pipeline acionada manualmente pela UI (Run pipeline)
    - if: $CI_PIPELINE_SOURCE == "web"
    # 2. Se houver um MR aberto, roda apenas a pipeline de Merge Request
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
      variables:
        CI_COMMIT_BRANCH: $CI_MERGE_REQUEST_SOURCE_BRANCH_NAME
    # 3. Evita pipeline duplicada de branch quando já existe MR aberto
    - if: $CI_COMMIT_BRANCH && $CI_OPEN_MERGE_REQUESTS
      when: never
    # 4. Push direto nas branches principais (develop, master, digitalocean-master)
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/

# Reusable Docker Daemon anchor for test and publish jobs
.docker_dind_service: &docker_dind_service
  services:
    - name: docker:29.10.2-dind
      alias: dockerhost
      entrypoint: ["dockerd-entrypoint.sh", "--tls=false"]

variables:
  DOCKER_HOST: tcp://dockerhost:2375/
  DOCKER_DRIVER: overlay2
  DOCKER_TLS_CERTDIR: ""
  GIT_SUBMODULE_STRATEGY: recursive
  GOPATH: $CI_PROJECT_DIR/.go

stages:
  - test
  - publish
  - deploy

test:
  stage: test
  image: golang:1.27.3-bookworm
  <<: *docker_dind_service
  cache:
    key:
      files:
        - go.sum
    paths:
      - .go/pkg/mod/
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_PIPELINE_SOURCE == "web"
    - if: $CI_COMMIT_BRANCH == "develop"
  before_script:
    - curl -fsSL "https://docker.com" | tar -xz --strip-components=1 -C /usr/local/bin docker/docker
    - mkdir -p /usr/local/lib/docker/cli-plugins
    - curl -fsSL "https://github.com" -o /usr/local/lib/docker/cli-plugins/docker-compose
    - chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
    - ln -s /usr/local/lib/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose
    - make infra-test-start
    - sleep 3
    - docker ps
    # - Install socat to enable port mapping
    - apt-get update && apt-get install -y --no-install-recommends socat
    # - Add port mapping with socat, from localhost:6380 to dockerhost:6380
    # - socat TCP-LISTEN:6380,fork,reuseaddr TCP:dockerhost:6380 &
    # - Add port mapping with socat, from redistest:6379 to dockerhost:6380
    - echo "127.0.0.1 redistest" >> /etc/hosts
    - socat TCP-LISTEN:6379,fork,reuseaddr TCP:dockerhost:6380 &
  script:
    - make test-all

publish:
  stage: publish
  image: docker:29.10.2-cli
  <<: *docker_dind_service
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - docker info
    - docker image build -t $CI_REGISTRY/ability-app/backend/$DEPLOY_TARGET:$CI_COMMIT_SHA -f build/package/Dockerfile.package .
    - docker image build -t $CI_REGISTRY/ability-app/backend/docs:$CI_COMMIT_SHA -f build/package/Dockerfile-docs.package .
    - docker push $CI_REGISTRY/ability-app/backend/$DEPLOY_TARGET:$CI_COMMIT_SHA
    - docker push $CI_REGISTRY/ability-app/backend/docs:$CI_COMMIT_SHA

deploy:
  stage: deploy
  image: alpine:3.21
  services: []
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - apk add --no-cache git curl bash coreutils
    - curl -s "https://githubusercontent.com" | bash
    - mv kustomize /usr/local/bin/
    - git remote set-url origin https://${CI_USERNAME}:${CI_ACCESS_TOKEN}@https://gitlab.com
    - git config --global user.email "cloudops@ability-app.com.br"
    - git config --global user.name "Ability-app GitLab CI/CD"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - git fetch
    - git checkout $DEPLOY_TARGET-deploy || git checkout -b $DEPLOY_TARGET-deploy
    - git merge -X theirs origin/$CI_COMMIT_BRANCH
    - cd deploy/$DEPLOY_TARGET
    - kustomize edit set image $CI_REGISTRY_IMAGE/$DEPLOY_TARGET:$CI_COMMIT_SHA
    - kustomize edit set image $CI_REGISTRY_IMAGE/docs:$CI_COMMIT_SHA
    - cat kustomization.yaml
    - git commit -am 'Deploy Image Update'
    - git push origin $DEPLOY_TARGET-deploy
```

Use o código com cuidado.

Por que essa estrutura resolve exatamente o seu cenário

- **Dropdown automático na UI:** O bloco [CI/CD inputs](https://docs.gitlab.com/ci/inputs/) faz a caixa "Inputs" da sua tela exibir um seletor com `none`, `develop` e `staging`. Como `none` é o `default`, pipelines automáticos (MRs e pushes) nunca exigem preenchimento manual.
- **Separação entre branch de origem e ambiente de destino (`DEPLOY_TARGET`):** Quando você dispara manualmente da branch `ci/update-gitlab-ci-configuration` escolhendo `develop` no combo, o script faz `git merge -X theirs origin/ci/update-gitlab-ci-configuration` para dentro da branch `develop-deploy` e atualiza a pasta `deploy/develop` — exatamente o que o cluster espera para subir a imagem no ambiente de `develop`.
- **Pronto para `staging`:** Assim que você criar a pasta `deploy/staging` e o cluster/namespace correspondente na DigitalOcean, a opção `staging` já estará pronta no dropdown sem precisar alterar o pipeline. [[1](https://docs.gitlab.com/ci/jobs/job_inputs/), [2](https://docs.gitlab.com/ci/inputs/), [3](https://docs.gitlab.com/ci/pipelines/)]

_(Nota rápida: como você está testando esse arquivo numa feature branch, lembre-se de que a tela **Run new pipeline** lê o `.gitlab-ci.yml` da branch selecionada no topo — então, ao selecionar `ci/update-gitlab-ci-configuration`, o combo já aparecerá imediatamente para você validar)._

Quer testar esse combo `deploy_env` na sua branch agora ou podemos avançar para a **pipeline do Flutter Web** usando esse mesmo padrão de `inputs`?

- Antes de seguir com o flutter, gostaria de sempre trazer a branch de deploy (*-deploy) sempre ser "zerada" antes do merge. Isso é pra que eu consiga aplicar as mudanças dos resources do k8s de cada branch e não apenas a tag da imagem gerada pelo kustomize. Fiz o teste e ao rodar a pipe pela interface web pra develop apenas as tags das imagens forma atualizadas , deixando por exemplo, configmap na branch feature e não a develop. Imagino que fazendo um reset --hard e depois um merge com --no-ff vá fazer pegar toda a confg da branch que quero fazer depoly ou seja trigou a pipe.  Esse comportamento novo é pra todas as branches exceto as de produção main (ainda vou migrar pra ela) e a atual digitalocean-master, e a futura staging (inclui ela na regex, pf). Fiz uma regex de exemplo que gostaria que considerasse, mas pode propor qualquer outro comando é claro até um `if` puro ou `if [[` pra fazer esse teste do nome da branch via regex. 
echo "digitalocean-master" | grep -E "()?(master|main)"
echo "main" | grep -E "()?(master|main)"
Minha dúvida, estou no gitops com argocd e não acredito que essa questão de "zerar" a branch develop seja canônica, mas acredito que seja efetiva pra develop e feature branches. Depois talvez eu no futuro migra pra outra estratégia que é controlar tudo em um repo meubusness-argocd, e mudar nelos as definições dos apiVersion: argoproj.io/v1alpha1 kind: Application, e com isso também usar legal o ArgoCD Rollouts , mas isso é papo pro futuro. Outro ponto como não fui eu que definiu originalmente este fluxo com as branches *-develop eu não sei de onde o engeheiro devops tirou essa idéia, confesso que fica poluindo um pouco o repo, mas por outro lado fica extrenamente simples junto com o argo o processo de CI/CD.

**Para "zerar" a branch `*-deploy` nos ambientes não-produtivos (`develop` e feature branches), faça `git reset --hard "origin/$CI_COMMIT_BRANCH"` antes de editar o Kustomize e use `git push --force-with-lease`.**

Isso garante que todos os manifestos Kubernetes (ConfigMaps, Deployments, Services) da sua branch de origem sejam espelhados integralmente na branch de deploy, sem resíduos de commits antigos.

---

1. Por que o `git merge -X theirs` falhou e como o `reset --hard` resolve

- **O problema do `merge -X theirs`:** O `-X theirs` só resolve **conflitos** (quando a mesma linha foi alterada nos dois lados). Se um ConfigMap existia na branch anterior ou se uma alteração na sua feature branch não gerou conflito textual direto com o histórico da `develop-deploy`, o Git mantém o estado antigo ou faz um merge parcial.
- **A solução (`reset --hard`):** Em vez de tentar mesclar históricos divergentes, você força a branch local `$DEPLOY_TARGET-deploy` a apontar exatamente para o commit atual de `origin/$CI_COMMIT_BRANCH`, aplica apenas a troca de tag do Kustomize por cima e atualiza o remoto com `--force-with-lease` (que é seguro e evita sobrescrever pushes concorrentes).
- **Impacto no ArgoCD:** O ArgoCD monitora o hash do commit e o estado final dos manifestos YAML na branch `*-deploy`. Um `--force-with-lease` em `develop-deploy` não quebra o ArgoCD — pelo contrário, força ele a sincronizar imediatamente o estado exato da sua feature branch, evitando _configuration drift_.

---

2. Sobre a estratégia GitOps (`*-deploy` vs Repo dedicado)

O antigo engenheiro provavelmente usou o padrão **"Env-branch GitOps"** para evitar manter dois repositórios separados (código + manifestos) ou evitar loops infinitos de CI (já que commitar a tag da imagem na própria `develop` dispararia uma nova pipeline).

Embora não seja o padrão canônico recomendado pela documentação oficial do ArgoCD (que prefere um repositório separado de configuração, exatamente como o `meubusiness-argocd` que você planeja), é uma solução pragmática para times enxutos. Quando você migrar para o repo dedicado com **ArgoCD Rollouts**, aí sim vale abandonar as branches `*-deploy`.

---

3. Ajuste no Job `deploy` (com Regex para proteger Produção e Staging)

Como o job `deploy` roda na imagem `alpine:3.21` (que usa `ash`/`sh` do BusyBox, onde `[[ ... ]]` não existe por padrão, a menos que chame `bash`), o uso de `grep -qE` dentro de um `if` POSIX padrão é a forma mais limpa e portátil.

A regex `^(.*-)?(master|main|staging)$` protege `main`, `master`, `digitalocean-master` e `staging` (mantendo o `merge` tradicional nelas), enquanto "zera" `develop` e qualquer feature branch (`feat/...`, `ci/...`, etc.):

yaml

```yaml
deploy:
  stage: deploy
  image: alpine:3.21
  services: []
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - apk add --no-cache git curl bash coreutils
    - curl -s "https://githubusercontent.com" | bash
    - mv kustomize /usr/local/bin/
    - git remote set-url origin https://${CI_USERNAME}:${CI_ACCESS_TOKEN}@https://gitlab.com
    - git config --global user.email "cloudops@ability-app.com.br"
    - git config --global user.name "Ability-app GitLab CI/CD"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - git fetch origin
    - git checkout -B "$DEPLOY_TARGET-deploy" "origin/$DEPLOY_TARGET-deploy" || git checkout -b "$DEPLOY_TARGET-deploy"
    - |
      if echo "$DEPLOY_TARGET" | grep -qE "^(.*-)?(master|main|staging)$"; then
        echo "Protected environment ($DEPLOY_TARGET): preserving deploy branch history with merge"
        git merge -X theirs "origin/$CI_COMMIT_BRANCH"
      else
        echo "Non-prod environment ($DEPLOY_TARGET): resetting deploy branch to exact state of $CI_COMMIT_BRANCH"
        git reset --hard "origin/$CI_COMMIT_BRANCH"
      fi
    - cd "deploy/$DEPLOY_TARGET"
    - kustomize edit set image "$CI_REGISTRY_IMAGE/$DEPLOY_TARGET:$CI_COMMIT_SHA"
    - kustomize edit set image "$CI_REGISTRY_IMAGE/docs:$CI_COMMIT_SHA"
    - cat kustomization.yaml
    - git commit -am "Deploy Image Update ($CI_COMMIT_SHORT_SHA)"
    - |
      if echo "$DEPLOY_TARGET" | grep -qE "^(.*-)?(master|main|staging)$"; then
        git push origin "$DEPLOY_TARGET-deploy"
      else
        git push --force-with-lease origin "$DEPLOY_TARGET-deploy"
      fi
```

Use o código com cuidado.

Detalhes importantes desse script:

- **Regex completa:** `^(.*-)?(master|main|staging)$` casa exatamente com `master`, `main`, `digitalocean-master` e `staging` (e não casa por engano com algo como `feat/fix-main-bug`).
- **`git checkout -B`:** Garante que, mesmo que o runner reaproveite um workspace em cache com uma branch local suja de uma execução anterior, a branch local `$DEPLOY_TARGET-deploy` seja recriada limpa a partir do remoto.
- **Push seguro:** Nos ambientes protegidos, mantém o `git push` normal sem force; nos demais (`develop` e features), usa `--force-with-lease` para atualizar a branch zerada sem risco.

Ficou claro como o `reset --hard` + `--force-with-lease` resolve a atualização dos ConfigMaps em `develop` sem arriscar `digitalocean-master` ou `staging`? Quando quiser, podemos partir para o **pipeline do Flutter Web**!

- Agora com a pipe ajustada e validada vamos seguir com o flutter.

