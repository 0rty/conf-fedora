# =============================================================================
#  mk/dotfiles.mk — liens des configs du repo dans ~        (données : dotfiles/)
#  Placé APRÈS les installs : modifier un dotfile ne rejoue que cette étape.
# =============================================================================
.PHONY: dotfiles

dotfiles: ## Lie les configs du repo dans ~ (zsh, kitty, nvim, tmux, git)
	@$(call INFO,Liens des dotfiles)
	$(call link,$(REPO_DIR)/dotfiles/zsh/zshrc,$(HOME)/.zshrc)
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
