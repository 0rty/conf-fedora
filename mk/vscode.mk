# =============================================================================
#  mk/vscode.mk — Visual Studio Code (dépôt Microsoft)
#  Même schéma que docker-engine.mk : VS Code n'est PAS dans les dépôts Fedora,
#  on ajoute le dépôt TIERS Microsoft (+ sa clé GPG) avant d'installer `code`.
#  (Build propriétaire Microsoft. Alternative 100 % libre : VSCodium.)
# =============================================================================
.PHONY: install-vscode

install-vscode: check-fedora ## VS Code (dépôt Microsoft + paquet code)
	@$(call INFO,Import de la clé GPG Microsoft)
	# Idempotent : réimporter une clé déjà connue ne fait rien.
	sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
	$(call INFO,Dépôt Microsoft (VS Code))
	# On écrit le .repo ligne par ligne (printf '%s\n'), sans heredoc.
	# Idempotent : on ne réécrit pas le fichier s'il existe déjà.
	[[ -f /etc/yum.repos.d/vscode.repo ]] || printf '%s\n' \
	  '[code]' \
	  'name=Visual Studio Code' \
	  'baseurl=https://packages.microsoft.com/yumrepos/vscode' \
	  'enabled=1' \
	  'autorefresh=1' \
	  'type=rpm-md' \
	  'gpgcheck=1' \
	  'gpgkey=https://packages.microsoft.com/keys/microsoft.asc' \
	  | sudo tee /etc/yum.repos.d/vscode.repo > /dev/null
	$(call INFO,Installation de VS Code)
	# dnf -y importe au besoin la clé GPG déclarée dans le .repo.
	$(DNF) code
	$(call OK,VS Code installé (commande : code))
