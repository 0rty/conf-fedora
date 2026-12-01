# =============================================================================
#  mk/shell.mk — zsh, plugins, starship              (données : packages/shell.txt)
#  Le lien ~/.zshrc est fait par `make dotfiles` (tous les liens au même endroit).
# =============================================================================
.PHONY: install-shell

STARSHIP_VERSION := 1.27.0
STARSHIP_SHA256  := 10c8eb4cb3b761d9bf59ea828444c2dab36c900b7d69a69e08814b286969df89
STARSHIP_URL     := https://github.com/starship/starship/releases/download/v$(STARSHIP_VERSION)/starship-x86_64-unknown-linux-musl.tar.gz
STARSHIP_BIN     := $(OPT_DIR)/starship/$(STARSHIP_VERSION)/starship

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

install-shell: check-fedora $(STARSHIP_BIN) ## zsh + plugins + starship, zsh par défaut
	@$(call INFO,Installation des paquets de packages/shell.txt)
	$(DNF) $(call read_pkgs,$(PKG_DIR)/shell.txt)
	$(call INFO,zsh comme shell par défaut)
	me=$$(id -un)
	if [[ "$$(getent passwd "$$me" | cut -d: -f7)" != /usr/bin/zsh ]]; then
	  sudo usermod -s /usr/bin/zsh "$$me"
	  $(call WARN,Shell changé : effectif à la prochaine connexion)
	fi
	$(call OK,Shell installé)
