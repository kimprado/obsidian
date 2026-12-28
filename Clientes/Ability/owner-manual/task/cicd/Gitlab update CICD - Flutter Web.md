

https://share.google/aimode/5DHcwLlhJ86EnrK5a
https://share.google/aimode/gYFyoRSy6PBIphYtR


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


**Aqui está o `.gitlab/.gitlab-ci.yml` pronto para o Flutter Web seguindo exatamente o mesmo padrão do seu backend Go (`spec: inputs`, `workflow: rules` explícito com bloqueio de Draft, âncora DinD, reset das branches `*-deploy` não-protegidas e Kustomize).**

Antes de colar no repositório, aponte o caminho customizado no GitLab em **Settings > CI/CD > General pipelines > CI/CD configuration file** para `.gitlab/.gitlab-ci.yml` (fora de `./build/` para o `flutter clean` nunca apagar o arquivo).

1. Arquivo `.gitlab/.gitlab-ci.yml`

yaml

```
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
    # 1. Acionamento manual pela UI ("Run pipeline") funciona mesmo em Draft
    - if: $CI_PIPELINE_SOURCE == "web"
    # 2. Bloqueia disparo automático quando o MR estiver marcado como Draft
    - if: $CI_PIPELINE_SOURCE == "merge_request_event" && $CI_MERGE_REQUEST_DRAFT == "true"
      when: never
    # 3. Merge Request pronto
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    # 4. Push direto nas branches principais
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|main|digitalocean-master)$/

# Reusable Docker Daemon anchor for publish job
.docker_dind_service: &docker_dind_service
  services:
    - name: docker:29.10.2-dind
      alias: dockerhost
      entrypoint: ["dockerd-entrypoint.sh", "--tls=false"]

variables:
  DOCKER_HOST: tcp://dockerhost:2375/
  DOCKER_DRIVER: overlay2
  DOCKER_TLS_CERTDIR: ""
  PUB_CACHE: $CI_PROJECT_DIR/.pub-cache
  FLUTTER_VERSION: "3.44.0"

stages:
  - test
  - build
  - publish
  - deploy

test:
  stage: test
  image: ghcr.io/cirruslabs/flutter:${FLUTTER_VERSION}
  cache:
    key:
      files:
        - pubspec.lock
    paths:
      - .pub-cache/
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_PIPELINE_SOURCE == "web"
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|main|digitalocean-master)$/
  script:
    - flutter pub get --enforce-lockfile
    - flutter analyze
    - flutter test

build_web:
  stage: build
  image: ghcr.io/cirruslabs/flutter:${FLUTTER_VERSION}
  cache:
    key:
      files:
        - pubspec.lock
    paths:
      - .pub-cache/
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|main|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - flutter pub get --enforce-lockfile
    - flutter build web --release --dart-define=APP_ENV="$DEPLOY_TARGET"
    - find build/web -type f ! -name "*.gz" -exec gzip -9 -k {} +
  artifacts:
    expire_in: 1 hour
    paths:
      - build/web/

publish:
  stage: publish
  image: docker:29.10.2-cli
  <<: *docker_dind_service
  needs:
    - build_web
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|main|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - docker info
    - docker image build -t "$CI_REGISTRY_IMAGE/$DEPLOY_TARGET:$CI_COMMIT_SHA" -f .gitlab/Dockerfile .
    - docker push "$CI_REGISTRY_IMAGE/$DEPLOY_TARGET:$CI_COMMIT_SHA"

deploy:
  stage: deploy
  image: alpine:3.21
  services: []
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^(develop|master|main|digitalocean-master)$/
    - if: '$CI_PIPELINE_SOURCE == "web" && "$[[ inputs.deploy_env ]]" != "none"'
      variables:
        TARGET_ENV: "$[[ inputs.deploy_env ]]"
  before_script:
    - apk add --no-cache git curl bash coreutils
    - curl -s "https://githubusercontent.com" | bash
    - mv kustomize /usr/local/bin/
    - git remote set-url origin "https://${CI_USERNAME}:${CI_ACCESS_TOKEN}@${CI_SERVER_HOST}/${CI_PROJECT_PATH}.git"
    - git config --global user.email "cloudops@ability-app.com.br"
    - git config --global user.name "Ability-app GitLab CI/CD"
  script:
    - export DEPLOY_TARGET="${TARGET_ENV:-$CI_COMMIT_BRANCH}"
    - git fetch origin
    - git checkout -B "$DEPLOY_TARGET-deploy" "origin/$DEPLOY_TARGET-deploy" || git checkout -b "$DEPLOY_TARGET-deploy"
    - |
      if echo "$DEPLOY_TARGET" | grep -qE "^(.*-)?(master|main|staging)$"; then
        git merge -X theirs "origin/$CI_COMMIT_BRANCH"
      else
        git reset --hard "origin/$CI_COMMIT_BRANCH"
      fi
    - cd "deploy/$DEPLOY_TARGET"
    - kustomize edit set image "$CI_REGISTRY_IMAGE/$DEPLOY_TARGET:$CI_COMMIT_SHA"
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

---

2. `.gitlab/Dockerfile` enxuto (recebe `build/web/` pronto do artifact)

Como o job `build_web` já compila e gera os `.gz` de todos os artefatos (incluindo JS, CSS e Wasm), o `Dockerfile` vira apenas uma cópia estática sobre `nginx:1.29.6-alpine`:

dockerfile

```
FROM nginx:1.29.6-alpine

COPY .gitlab/nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /usr/share/nginx/html

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

Use o código com cuidado.

---

3. Pontos de atenção específicos do Flutter Web

- **Aviso sobre a imagem da Cirrus Labs:** O repositório [cirruslabs/docker-images-flutter](https://github.com/cirruslabs/docker-images-flutter) encerrou atualizações de novas tags em maio de 2026 (a última publicada na série é a `3.44.0`). Ela funciona normalmente para versões fixas até `3.44.0`, mas se o projeto usar um Flutter mais recente, vale espelhar uma imagem própria no seu `$CI_REGISTRY` (exatamente como comentamos antes para o Go).
- **Separar `build_web` do `publish`:** Compilar o Flutter fora do DinD permite aproveitar o cache de `.pub-cache/` via `pubspec.lock` e evita passar o SDK inteiro do Flutter para dentro do daemon Docker.
- **Pré-compressão `.gz`:** O comando `find build/web -type f ! -name "*.gz" -exec gzip -9 -k {} +` mantém o arquivo original (`-k`) e cria o `.gz` ao lado de cada arquivo para o Nginx servir direto via `gzip_static on;` sem comprimir em tempo de execução.
- **URL dinâmica do repositório no `deploy`:** Usar `${CI_SERVER_HOST}/${CI_PROJECT_PATH}.git` evita deixar o nome do repositório fixo e reaproveita o mesmo bloco no backend e no frontend. [[1](https://github.com/cirruslabs/docker-images-flutter), [2](https://github.com/orgs/cirruslabs/packages/container/package/flutter)]

Se quiser, posso gerar agora:

O arquivo **`.gitlab/nginx.conf`** ajustado para `gzip_static` e cache de SPA do Flutter WebO script **`.gitlab/deploy.sh`** externo para eliminar os blocos `- |` do YAML