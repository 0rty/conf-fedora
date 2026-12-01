# =============================================================================
#  conf-fedora — déploiement de ma config sur une Fedora
#  Usage : make help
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

# --- Variables ----------------------------------------------------------------
# :=  évaluée une seule fois, tout de suite
# ?=  valeur par défaut, surchargeable :  make docker-build IMAGE=test
REPO_DIR  := $(CURDIR)
PKG_DIR   := $(REPO_DIR)/packages
DNF       := sudo dnf install -y
IMAGE     ?= conf-fedora
DOCKER    ?= docker

# Fonction maison : lit un fichier de paquets, retire les commentaires (# ...)
# et les lignes vides. Appel : $(call read_pkgs,fichier)
# ($$ = un $ littéral : make mange le premier $, sed reçoit le second)
read_pkgs = $(shell sed -e 's/\#.*//' -e '/^[[:space:]]*$$/d' $(1))
comma     := ,

# --- Affichage en couleur (idée reprise de skillarch) -------------------------
C_RST  := \033[0m
C_OK   := \033[1;32m
C_INFO := \033[1;34m
C_WARN := \033[1;33m
C_ERR  := \033[1;31m
INFO = echo -e "$(C_INFO)→  $(1)$(C_RST)"
OK   = echo -e "$(C_OK)✔  $(1)$(C_RST)"
WARN = echo -e "$(C_WARN)⚠  $(1)$(C_RST)"
ERR  = echo -e "$(C_ERR)✖  $(1)$(C_RST)" >&2

# --- Macro multi-lignes : symlink d'un dotfile avec sauvegarde ----------------
# Appel : $(call link,source_dans_le_repo,destination)
# Si la destination est un VRAI fichier (pas déjà un lien), on le garde en .bak,
# puis on crée le lien → le fichier "vit" dans le repo, git suit les modifs.
# $(1) et $(2) = 1er et 2e argument du call.
define link
	mkdir -p "$$(dirname "$(2)")"
	if [[ -e "$(2)" && ! -L "$(2)" ]]; then
	  mv "$(2)" "$(2).bak"; $(call WARN,Sauvegarde : $(2).bak)
	fi
	ln -sfn "$(1)" "$(2)"
	$(call OK,Lien : $(2) → $(1))
endef

# --- Outils installés dans /opt (binaires GitHub, absents des dépôts) ---------
# Version ET checksum épinglés : un téléchargement corrompu ou modifié
# (ou une page d'erreur HTML !) fait échouer l'install au lieu de passer.
OPT_DIR          := /opt

# curl commun à tous les téléchargements :
#  -f : échoue sur un code HTTP d'erreur (au lieu d'enregistrer la page d'erreur)
#  --retry-all-errors : réessaie sur TOUTE erreur. Sans lui, curl ne réessaie que
#    sur une liste courte (timeouts, 5xx...) et abandonne sur les erreurs du CDN
#    GitHub comme "618 jwt:expired". Sans risque : le sha256 vérifie le résultat.
CURL             := curl -fsSL --retry 5 --retry-delay 3 --retry-all-errors
STARSHIP_VERSION := 1.27.0
STARSHIP_SHA256  := 10c8eb4cb3b761d9bf59ea828444c2dab36c900b7d69a69e08814b286969df89
STARSHIP_URL     := https://github.com/starship/starship/releases/download/v$(STARSHIP_VERSION)/starship-x86_64-unknown-linux-musl.tar.gz
STARSHIP_BIN     := $(OPT_DIR)/starship/$(STARSHIP_VERSION)/starship

# Police : les polices "locales" vont dans /usr/local/share/fonts (convention
# FHS, l'équivalent de /opt pour les polices). Dossier versionné, comme starship :
# nouvelle version = nouveau dossier, l'ancien est à supprimer à la main.
NERDFONT_VERSION := 3.5.1
NERDFONT_SHA256  := 04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf
NERDFONT_URL     := https://github.com/ryanoasis/nerd-fonts/releases/download/v$(NERDFONT_VERSION)/JetBrainsMono.tar.xz
FONT_DIR         := /usr/local/share/fonts/JetBrainsMonoNerdFont-$(NERDFONT_VERSION)
FONT_FILE        := $(FONT_DIR)/JetBrainsMonoNerdFont-Regular.ttf

# .PHONY : ces cibles ne sont PAS des fichiers → toujours exécutées.
.PHONY: help check-fedora install install-base install-shell install-apps apps-packages dotfiles test \
        docker-build docker-run docker-shell docker-clean

##@ Aide

help: ## Affiche cette aide
	@awk 'BEGIN {FS = ":.*##"} \
	  /^[a-zA-Z0-9_-]+:.*##/ { printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2 } \
	  /^##@/                 { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) }' $(MAKEFILE_LIST)
	echo

##@ Installation (à lancer SUR la Fedora / dans le conteneur)

# Cible "garde-fou" : pas de ## → n'apparaît pas dans l'aide.
check-fedora:
	@grep -q '^ID=fedora' /etc/os-release || { $(call ERR,Ce n'est pas une Fedora$(comma) j'arrête.); exit 1; }
	sudo true || { $(call ERR,sudo est requis); exit 1; }

install: install-base install-shell install-apps dotfiles test ## Installe tout + tests

install-base: check-fedora ## dnf plus rapide, mise à jour, paquets de base
	@$(call INFO,Réglage de dnf : téléchargements parallèles)
	# Idempotent : on n'ajoute la ligne que si elle n'existe pas déjà.
	grep -q '^max_parallel_downloads' /etc/dnf/dnf.conf \
	  || echo 'max_parallel_downloads=10' | sudo tee -a /etc/dnf/dnf.conf > /dev/null
	$(call INFO,Mise à jour du système)
	sudo dnf upgrade -y
	$(call INFO,Installation des paquets de packages/base.txt)
	$(DNF) $(call read_pkgs,$(PKG_DIR)/base.txt)
	$(call OK,Base installée)

# Cible-FICHIER (pas .PHONY) : make ne l'exécute que si le fichier n'existe pas.
# → idempotence gratuite. Changer STARSHIP_VERSION = nouveau chemin = réinstall.
# Variables automatiques : $@ = la cible, $(@D) = son dossier.
$(STARSHIP_BIN):
	@$(call INFO,Installation de starship $(STARSHIP_VERSION) dans $(@D))
	tmp=$$(mktemp -d)
	trap 'rm -rf "$$tmp"' EXIT          # nettoyage même en cas d'erreur
	$(CURL) -o "$$tmp/starship.tgz" "$(STARSHIP_URL)"
	echo "$(STARSHIP_SHA256)  $$tmp/starship.tgz" | sha256sum -c -
	sudo mkdir -p "$(@D)"
	sudo tar -xzf "$$tmp/starship.tgz" -C "$(@D)"
	# /opt/starship/current → version active (rollback = changer ce lien)
	sudo ln -sfn "$(STARSHIP_VERSION)" "$(OPT_DIR)/starship/current"
	sudo ln -sf "$(OPT_DIR)/starship/current/starship" /usr/local/bin/starship
	$(call OK,starship installé : $@)

install-shell: check-fedora $(STARSHIP_BIN) ## zsh + plugins + starship + dotfiles zsh
	@$(call INFO,Installation des paquets de packages/shell.txt)
	$(DNF) $(call read_pkgs,$(PKG_DIR)/shell.txt)
	$(call INFO,Liens des dotfiles zsh)
	$(call link,$(REPO_DIR)/dotfiles/zsh/zshrc,$(HOME)/.zshrc)
	$(call INFO,zsh comme shell par défaut)
	me=$$(id -un)
	if [[ "$$(getent passwd "$$me" | cut -d: -f7)" != /usr/bin/zsh ]]; then
	  sudo usermod -s /usr/bin/zsh "$$me"
	  $(call WARN,Shell changé : effectif à la prochaine connexion)
	fi
	$(call OK,Shell installé)

apps-packages: check-fedora
	@$(call INFO,Installation des paquets de packages/apps.txt)
	$(DNF) $(call read_pkgs,$(PKG_DIR)/apps.txt)

# `| apps-packages` = prérequis ORDER-ONLY : apps-packages passe AVANT (il
# fournit xz et fontconfig), mais ne rend PAS la police "périmée". Avec un
# prérequis normal, une cible .PHONY toujours "neuve" forcerait un
# re-téléchargement de la police à chaque make.
$(FONT_FILE): | apps-packages
	@$(call INFO,Installation de JetBrainsMono Nerd Font $(NERDFONT_VERSION))
	tmp=$$(mktemp -d)
	trap 'rm -rf "$$tmp"' EXIT
	$(CURL) -o "$$tmp/font.tar.xz" "$(NERDFONT_URL)"
	echo "$(NERDFONT_SHA256)  $$tmp/font.tar.xz" | sha256sum -c -
	sudo mkdir -p "$(@D)"
	sudo tar -xJf "$$tmp/font.tar.xz" -C "$(@D)" --wildcards '*.ttf' OFL.txt
	sudo fc-cache -f "$(@D)"                  # rafraîchit le cache des polices
	$(call OK,Police installée dans $(@D))

# Pas de $(MAKE) dans une recette ici : sous `make -n`, make EXÉCUTE quand même
# les lignes contenant $(MAKE)... et avec .ONESHELL la recette entière est UNE
# ligne → le dry-run lancerait l'install pour de vrai. On passe par les prérequis.
install-apps: apps-packages $(FONT_FILE) ## kitty, neovim, gopls + police JetBrainsMono Nerd Font
	@$(call OK,Applications installées)

dotfiles: ## Lie les configs du repo dans ~ (kitty, nvim, tmux, git)
	@$(call INFO,Liens des dotfiles)
	$(call link,$(REPO_DIR)/dotfiles/kitty,$(HOME)/.config/kitty)
	$(call link,$(REPO_DIR)/dotfiles/nvim,$(HOME)/.config/nvim)
	$(call link,$(REPO_DIR)/dotfiles/tmux/tmux.conf,$(HOME)/.tmux.conf)
	$(call link,$(REPO_DIR)/dotfiles/git/gitconfig,$(HOME)/.gitconfig)
	# L'identité git reste hors du repo : on indique comment la créer.
	if [[ ! -f "$(HOME)/.gitconfig.local" ]]; then
	  $(call WARN,Identité git absente. À faire une fois :)
	  echo '    git config --file ~/.gitconfig.local user.name  "TonPseudo"'
	  echo '    git config --file ~/.gitconfig.local user.email "toi@exemple.com"'
	fi

##@ Vérifications

test: ## Smoke tests : les outils attendus sont-ils présents ?
	@pass=0; fail=0
	check() {  # check <nom> <commande>
	  # ( ... ) = SOUS-SHELL : un `exit` dans la commande testée ne tue que le
	  # sous-shell. Bug corrigé : le `exit` du test tmux arrêtait TOUT le script
	  # avec le code 0 → make test "réussissait" malgré un FAIL.
	  if ( eval "$$2" ) > /dev/null 2>&1; then
	    $(call OK,[PASS] $$1); pass=$$((pass+1))
	  else
	    $(call ERR,[FAIL] $$1  ($$2)); fail=$$((fail+1))
	  fi
	}
	echo "--- Base ---"
	for bin in git curl wget vim tmux htop jq rg fd bat fzf tree unzip tar ip trash-put; do
	  check "$$bin" "command -v $$bin"
	done
	check "dnf parallèle" "grep -q '^max_parallel_downloads' /etc/dnf/dnf.conf"
	echo "--- Shell ---"
	for bin in zsh eza starship; do
	  check "$$bin" "command -v $$bin"
	done
	check "plugin autosuggestions"     "[[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]"
	check "plugin syntax-highlighting" "[[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]"
	check "~/.zshrc est un lien"       "[[ -L ~/.zshrc ]]"
	check "zsh = shell par défaut"     "[[ \$$(getent passwd \$$(id -un) | cut -d: -f7) == /usr/bin/zsh ]]"
	# Le zshrc se charge SANS rien écrire sur stderr (pas d'erreur cachée)
	check "zshrc sans erreur"          "[[ -z \$$(zsh -i -c true 2>&1 >/dev/null) ]]"
	echo "--- Applications ---"
	for bin in kitty nvim go gopls wl-copy fc-list; do
	  check "$$bin" "command -v $$bin"
	done
	# PAS de `fc-list | grep -q` : grep -q s'arrête au 1er résultat, fc-list
	# reçoit SIGPIPE (code 141), et avec `-o pipefail` tout le pipe "échoue".
	check "police Nerd Font"           "[[ -n \$$(fc-list 'JetBrainsMono Nerd Font') ]]"
	echo "--- Dotfiles ---"
	for f in ~/.config/kitty ~/.config/nvim ~/.tmux.conf ~/.gitconfig; do
	  check "lien $$f" "[[ -L $$f && -e $$f ]]"   # lien ET cible existante
	done
	# Serveur tmux isolé (-L test) démarré SANS conf, puis `source-file` :
	# contrairement au chargement au démarrage, source-file renvoie une erreur
	# (code ≠ 0) si une ligne de la conf est invalide → vrai test de syntaxe.
	check "tmux.conf valide"           "tmux -L test -f /dev/null new-session -d && tmux -L test source-file ~/.tmux.conf; r=\$$?; tmux -L test kill-server; exit \$$r"
	echo
	if [[ $$fail -eq 0 ]]; then $(call OK,Tous les tests passent ($$pass)); \
	else $(call ERR,$$fail échec(s) sur $$((pass+fail))); exit 1; fi

##@ Docker (à lancer sur TON PC, pour tester la config)

docker-build: ## Construit l'image Fedora de test
	$(DOCKER) build -t $(IMAGE) .

docker-run: ## Lance un conteneur jetable depuis l'image
	$(DOCKER) run --rm -it --name $(IMAGE) $(IMAGE)

docker-shell: ## Conteneur jetable avec le repo monté (modifs visibles en direct)
	$(DOCKER) run --rm -it --name $(IMAGE)-dev -v "$(REPO_DIR)":/opt/conf-fedora $(IMAGE)

docker-clean: ## Supprime l'image de test
	$(DOCKER) rmi -f $(IMAGE)
