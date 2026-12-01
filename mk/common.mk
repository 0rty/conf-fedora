# =============================================================================
#  mk/common.mk — variables, fonctions et macros partagées par tous les modules
#  ⚠ Le modifier invalide tout le cache Docker (il est copié en premier).
# =============================================================================

# --- Variables ----------------------------------------------------------------
# :=  évaluée une seule fois, tout de suite
# ?=  valeur par défaut, surchargeable :  make docker-build IMAGE=test
REPO_DIR  := $(CURDIR)
PKG_DIR   := $(REPO_DIR)/packages
# install_weak_deps=False : ne pas tirer les dépendances "recommandées"
# (image plus légère). Les 42 tests attrapent un éventuel manque.
DNF       := sudo dnf install -y --setopt=install_weak_deps=False
OPT_DIR   := /opt

# curl commun à tous les téléchargements :
#  -f : échoue sur un code HTTP d'erreur (au lieu d'enregistrer la page d'erreur)
#  --retry-all-errors : réessaie sur TOUTE erreur. Sans lui, curl ne réessaie que
#    sur une liste courte (timeouts, 5xx...) et abandonne sur les erreurs du CDN
#    GitHub comme "618 jwt:expired". Sans risque : le sha256 vérifie le résultat.
CURL      := curl -fsSL --retry 5 --retry-delay 3 --retry-all-errors

# Fonction maison : lit un fichier de paquets, retire les commentaires (# ...)
# et les lignes vides. Appel : $(call read_pkgs,fichier)
# ($$ = un $ littéral : make mange le premier $, sed reçoit le second)
# $(if COND,ALORS,SINON) + $(error ...) : fichier absent → make s'arrête avec un
# message clair, au lieu de lancer un `dnf install -y` vide sans rien dire.
read_pkgs = $(if $(wildcard $(1)),$(shell sed -e 's/\#.*//' -e '/^[[:space:]]*$$/d' $(1)),$(error Liste de paquets introuvable : $(1)))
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

# --- Garde-fou ------------------------------------------------------------------
.PHONY: check-fedora

# Pas de ## → n'apparaît pas dans l'aide.
check-fedora:
	@grep -q '^ID=fedora' /etc/os-release || { $(call ERR,Ce n'est pas une Fedora$(comma) j'arrête.); exit 1; }
	sudo true || { $(call ERR,sudo est requis); exit 1; }
