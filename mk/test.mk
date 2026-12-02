# =============================================================================
#  mk/test.mk — smoke tests : tout ce qui a été installé est-il là et valide ?
#  Copié en DERNIER dans l'image : ajouter un test ne rejoue que les tests.
# =============================================================================
.PHONY: test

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
	for f in ~/.zshrc ~/.config/kitty ~/.config/nvim ~/.tmux.conf ~/.gitconfig; do
	  check "lien $$f" "[[ -L $$f && -e $$f ]]"   # lien ET cible existante
	done
	# Serveur tmux isolé (-L test) démarré SANS conf, puis `source-file` :
	# contrairement au chargement au démarrage, source-file renvoie une erreur
	# (code ≠ 0) si une ligne de la conf est invalide → vrai test de syntaxe.
	check "tmux.conf valide"           "tmux -L test -f /dev/null new-session -d && tmux -L test source-file ~/.tmux.conf; r=\$$?; tmux -L test kill-server; exit \$$r"
	echo "--- Docker ---"
	check "docker"                     "command -v docker"
	check "docker compose (plugin)"    "docker compose version"
	check "dépôt docker-ce"            "[[ -f /etc/yum.repos.d/docker-ce.repo ]]"
	check "module tun au boot"         "[[ -f /etc/modules-load.d/tun.conf ]]"
	# Appartenance au groupe via getent (id ne la voit qu'après reconnexion).
	check "utilisateur dans le groupe docker" "getent group docker | grep -qw \$$(id -un)"
	echo "--- VS Code ---"
	check "code"                       "command -v code"
	check "dépôt vscode"               "[[ -f /etc/yum.repos.d/vscode.repo ]]"
	echo "--- Flatpak ---"
	check "flatpak"                    "command -v flatpak"
	check "dépôt flathub"              "[[ -n \$$(flatpak remotes | grep -w flathub) ]]"
	# App installée seulement hors conteneur (sautée dans le build) : la vérif se
	# court-circuite à "vrai" sous Docker, et teste vraiment sur l'hôte.
	check "Obsidian (flatpak, hôte)"   "[[ -f /.dockerenv ]] || flatpak info md.obsidian.Obsidian >/dev/null"
	echo
	if [[ $$fail -eq 0 ]]; then $(call OK,Tous les tests passent ($$pass)); \
	else $(call ERR,$$fail échec(s) sur $$((pass+fail))); exit 1; fi
