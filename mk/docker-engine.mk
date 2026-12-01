# =============================================================================
#  mk/docker-engine.mk — Docker CE (dépôt officiel Docker) + module tun
#  Nouveau concept : ajouter un DÉPÔT TIERS avec sa clé GPG, activer un SERVICE
#  systemd, et gérer l'appartenance à un groupe.
# =============================================================================
.PHONY: install-docker

install-docker: check-fedora ## Docker CE (dépôt Docker) + groupe docker + module tun
	@$(call INFO,Ajout du dépôt Docker CE)
	# On dépose le .repo officiel (il contient baseurl + gpgkey + gpgcheck=1).
	# Idempotent : on ne le retélécharge pas s'il est déjà là.
	[[ -f /etc/yum.repos.d/docker-ce.repo ]] || \
	  sudo curl -fsSL -o /etc/yum.repos.d/docker-ce.repo \
	    https://download.docker.com/linux/fedora/docker-ce.repo
	$(call INFO,Installation de Docker CE)
	# dnf -y importe automatiquement la clé GPG déclarée dans le .repo.
	$(DNF) docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
	$(call INFO,Module tun chargé au démarrage (conteneurs offensifs / ligolo))
	echo tun | sudo tee /etc/modules-load.d/tun.conf > /dev/null
	$(call INFO,Groupe docker)
	# Être dans le groupe docker = utiliser docker sans sudo (= root de fait).
	getent group docker > /dev/null || sudo groupadd docker
	sudo usermod -aG docker "$$(id -un)"
	# Service + module : hors conteneur seulement (pas de systemd dans le build).
	if [[ ! -f /.dockerenv ]]; then
	  sudo systemctl enable --now docker
	  sudo modprobe tun 2>/dev/null || true
	  $(call WARN,Déconnecte-toi/reconnecte-toi pour appliquer le groupe docker)
	fi
	$(call OK,Docker installé)
