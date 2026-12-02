# =============================================================================
#  conf-fedora — déploiement de ma config sur une Fedora
#  Usage : make help
#
#  Ce fichier ne contient que le "squelette". Chaque étape vit dans son module
#  mk/<étape>.mk, inclus plus bas. Intérêt : le Dockerfile copie chaque module
#  juste avant l'étape qui l'utilise → modifier un module ne rejoue que son
#  étape et les suivantes (cache Docker).
# =============================================================================

# --- Réglages du shell utilisé par les recettes ------------------------------
# .ONESHELL : toute la recette tourne dans UN seul shell bash (sinon chaque
#             ligne = un nouveau shell, et un `cd` ou une variable est perdu).
# -e : stop à la 1re erreur   -u : erreur si variable non définie
# -o pipefail : une erreur au milieu d'un pipe (a | b) fait échouer le tout
.ONESHELL:
SHELL         := /bin/bash
.SHELLFLAGS   := -eu -o pipefail -c
.DEFAULT_GOAL := help

# Ton shell a `alias make='make -j16'` : make lancerait les cibles en parallèle.
# Une install doit se faire dans l'ordre → on interdit le parallélisme ici.
.NOTPARALLEL:

.PHONY: help install

##@ Aide

help: ## Affiche cette aide
	@awk 'BEGIN {FS = ":.*##"} \
	  /^[a-zA-Z0-9_-]+:.*##/ { printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2 } \
	  /^##@/                 { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) }' $(MAKEFILE_LIST)
	echo

install: install-base install-shell install-apps install-vscode install-docker install-flatpak dotfiles test ## Installe tout + tests

# --- Modules -------------------------------------------------------------------
# L'ordre compte : common.mk définit variables et macros utilisées par les autres,
# et c'est aussi l'ordre d'affichage dans `make help` ($(MAKEFILE_LIST)).
MODULES := mk/common.mk mk/base.mk mk/shell.mk mk/apps.mk mk/vscode.mk mk/docker-engine.mk \
           mk/flatpak.mk mk/dotfiles.mk mk/test.mk mk/docker.mk

# `include` : erreur si un fichier manque.   `-include` : l'ignore en silence.
# Pendant le `docker build`, les modules arrivent un par un → `-include`.
# Partout ailleurs (vrai PC), un module manquant est une ERREUR à voir tout de
# suite, pas une cible qui "disparaît" en silence → `include`.
# $(wildcard f) renvoie f s'il existe, du vide sinon : c'est le "if exists" de make.
ifeq ($(wildcard /.dockerenv),)
include $(MODULES)
else
-include $(MODULES)
endif
