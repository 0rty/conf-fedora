# =============================================================================
#  mk/base.mk — dnf + paquets CLI de base          (données : packages/base.txt)
# =============================================================================
.PHONY: install-base

##@ Installation (à lancer SUR la Fedora / dans le conteneur)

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
