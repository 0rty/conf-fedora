# =============================================================================
#  Aliases & fonctions — sélection inspirée de skillarch, adaptée à Fedora
#  Astuce : `help-aliases` pour chercher dedans avec fzf
# =============================================================================

# --- Ce repo ------------------------------------------------------------------
alias conf="cd $CONF_FEDORA"
alias help-aliases='alias | fzf --layout=reverse-list'

# --- dnf (équivalents de tes réflexes pacman) ---------------------------------
alias dnfi='sudo dnf install'          # pacman -S
alias dnfu='sudo dnf upgrade --refresh' # pacman -Syu
alias dnfr='sudo dnf remove'           # pacman -R
alias dnfs='dnf search'                # pacman -Ss
alias dnfp='dnf provides'              # quel paquet fournit ce fichier ? (pacman -F)
alias dnfh='dnf history'               # historique des transactions (annulables !)
alias dnfl='dnf list --installed'      # pacman -Q

# --- Fichiers -----------------------------------------------------------------
alias l='eza -l --group-directories-first --git'
alias la='l -a'
alias t='l -T'           # arbre
alias t2='t -L 2'
alias rm='trash-put'     # corbeille au lieu de suppression définitive
alias te='trash-empty'
alias cp='cp -i'
alias mv='mv -i'
alias b='bat'
alias v="$EDITOR"
ff() { fd -i "$1" 2>/dev/null }                 # chercher un fichier par nom
cdtmp() { cd "$(mktemp -d)" && pwd }            # dossier jetable
alias get-du='du -hd1 2>/dev/null | sort -h'

# --- Réseau ---------------------------------------------------------------------
alias ipa='ip -c -br a'
alias sop='sudo ss -lntup'                      # ports ouverts + processus
alias get-ip='curl -sS ipinfo.io/ip; echo'
cheat() { curl -s "cheat.sh/$1" }               # mémo rapide d'une commande

# --- Divers ---------------------------------------------------------------------
alias suc='sort | uniq -c | sort -n'            # compter les occurrences
alias nocolor='sed -r "s/\x1B\[([0-9]{1,2}(;[0-9]{1,2})?)?[mGK]//g"'
alias nosleep='systemd-inhibit --what sleep:idle sleep infinity'
urld() { printf '%b\n' "${${1//+/ }//\%/\\x}" } # url-decode : urld 'a%20b'
