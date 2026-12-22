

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


