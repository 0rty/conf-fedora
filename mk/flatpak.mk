# =============================================================================
#  mk/flatpak.mk — Flatpak + dépôt Flathub + applications  (données : packages/flatpak.txt)
#  Nouveau concept : Flatpak, un gestionnaire d'applications SANDBOXÉES, séparé de
#  dnf. Idéal pour les apps absentes des dépôts Fedora (ex. Obsidian), avec des
#  mises à jour indépendantes du système.
# =============================================================================
.PHONY: install-flatpak

install-flatpak: check-fedora ## Flatpak + Flathub + apps (packages/flatpak.txt)
	@$(call INFO,Installation de Flatpak)
	$(DNF) flatpak
	$(call INFO,Ajout du dépôt Flathub)
	# --if-not-exists : idempotent, ne refait rien si le dépôt est déjà déclaré.
	sudo flatpak remote-add --if-not-exists flathub \
	  https://dl.flathub.org/repo/flathub.flatpakrepo
	# L'installation des APPS a besoin des portails/D-Bus de session : elle ne
	# tourne pas dans le build Docker. On la saute dans le conteneur (détection
	# /.dockerenv), comme le service systemd de install-docker. Le build vérifie
	# donc seulement que flatpak + Flathub sont en place.
	if [[ ! -f /.dockerenv ]]; then
	  $(call INFO,Applications Flatpak depuis Flathub)
	  sudo flatpak install -y --noninteractive flathub $(call read_pkgs,$(PKG_DIR)/flatpak.txt)
	else
	  $(call WARN,Build Docker : apps Flatpak non installées (vérifiées sur l'hôte))
	fi
	$(call OK,Flatpak prêt)
