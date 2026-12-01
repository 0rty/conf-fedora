# =============================================================================
#  mk/apps.mk — kitty, neovim, gopls + police         (données : packages/apps.txt)
# =============================================================================
.PHONY: install-apps apps-packages

# Police : les polices "locales" vont dans /usr/local/share/fonts (convention
# FHS, l'équivalent de /opt pour les polices). Dossier versionné, comme starship :
# nouvelle version = nouveau dossier, l'ancien est à supprimer à la main.
NERDFONT_VERSION := 3.5.1
NERDFONT_SHA256  := 04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf
NERDFONT_URL     := https://github.com/ryanoasis/nerd-fonts/releases/download/v$(NERDFONT_VERSION)/JetBrainsMono.tar.xz
FONT_DIR         := /usr/local/share/fonts/JetBrainsMonoNerdFont-$(NERDFONT_VERSION)
FONT_FILE        := $(FONT_DIR)/JetBrainsMonoNerdFont-Regular.ttf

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
