# =============================================================================
#  mk/docker.mk — tester la config dans une Fedora jetable (à lancer sur TON PC)
#  Pas copié dans l'image : il ne sert qu'à l'hôte.
# =============================================================================
.PHONY: docker-build docker-run docker-shell docker-clean

IMAGE  ?= conf-fedora
DOCKER ?= docker

##@ Docker (à lancer sur TON PC, pour tester la config)

docker-build: ## Construit l'image Fedora de test
	$(DOCKER) build -t $(IMAGE) .

docker-run: ## Lance un conteneur jetable depuis l'image
	$(DOCKER) run --rm -it --name $(IMAGE) $(IMAGE)

docker-shell: ## Conteneur jetable avec le repo monté (modifs visibles en direct)
	$(DOCKER) run --rm -it --name $(IMAGE)-dev -v "$(REPO_DIR)":/opt/conf-fedora $(IMAGE)

docker-clean: ## Supprime l'image de test
	$(DOCKER) rmi -f $(IMAGE)
