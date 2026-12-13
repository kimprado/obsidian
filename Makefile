.DEFAULT_GOAL := help
.PHONY: help
.PHONY: fetch 
.PHONY: merge 
.PHONY: push 
.PHONY: commit 
.PHONY: add-all 
.PHONY: sync

##@ General

help: ## Display this help.
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  \033[36m%-49s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Git Fetch

fetch: ## Fetch git changes from origin.
	git fetch origin -v

##@ Git Merge

merge: ## Merge git changes from origin/main.
	git merge origin/main

##@ Git Push

push: ## Push git changes to origin.
	git push origin

##@ Git Commit

commit: ## Commit git changes.
	git commit -m "sync: $(shell date +'%Y-%m-%d %H:%M:%S')"

add-all: ## Add all changes.
	git add .

##@ Git sync

sync: add-all fetch merge commit push ## Sync git changes.
	