# conf-fedora

Ma config **Fedora** déployable en une commande : paquets, shell (zsh + starship),
applications (kitty, neovim, tmux), outils hors dépôts dans `/opt`, dotfiles.
Le tout piloté par un **Makefile** et testé dans un conteneur Fedora jetable.

Inspiré de [laluka/skillarch](https://github.com/laluka/skillarch) (Arch), adapté à Fedora.

> Projet jumeau : **[pentest-env](https://github.com/0rty/pentest-env)** — l'environnement
> offensif Kali (conteneurs). conf-fedora installe Docker, pentest-env tourne dessus.

---

## Installation sur un nouveau PC

```bash
# 1. Outils d'amorçage
sudo dnf install -y git make

# 2. Récupérer la config et tout installer
git clone https://github.com/0rty/conf-fedora.git ~/conf-fedora
cd ~/conf-fedora
make install
```

> Tu comptes y mettre tes propres modifications ? Commence plutôt par **forker** le dépôt
> et cloner ton fork. Pour pousser ensuite, authentifie-toi avec `gh`, qui crée au passage
> une clé SSH : `sudo dnf install -y gh && gh auth login` (GitHub.com → SSH → « Generate a
> new SSH key »).

### Après l'installation

```bash
# Identité git (volontairement HORS du repo)
git config --file ~/.gitconfig.local user.name  "<ton nom>"
git config --file ~/.gitconfig.local user.email "<ton email>"
```

- **Se déconnecter / reconnecter** : zsh devient le shell par défaut, et l'appartenance
  au groupe `docker` prend effet (plus besoin de `sudo` devant les commandes Docker).
- Config privée ou propre à une machine (alias perso, variables, tokens) :
  `~/.zshrc.local`, sourcé automatiquement, jamais versionné.
- Un fichier de config qui existait déjà est conservé en `<fichier>.bak` avant d'être
  remplacé par un lien vers le repo.

---

## Commandes

```bash
make help            # liste toutes les cibles
make install         # tout : base, shell, apps, dotfiles, puis tests
make install-base    # dnf (téléchargements parallèles), mise à jour, paquets CLI
make install-shell   # zsh + plugins + starship, zsh par défaut
make install-apps    # kitty, neovim, gopls + police JetBrainsMono Nerd Font
make install-vscode  # Visual Studio Code (dépôt Microsoft)
make install-docker  # Docker CE (dépôt officiel) + groupe docker + module tun
make install-flatpak # Flatpak + Flathub + apps (Obsidian) ← packages/flatpak.txt
make dotfiles        # (re)crée les liens des configs dans ~
make test            # smoke tests : tout est-il installé et valide ?
```

Toutes les cibles sont **idempotentes** : on peut les relancer sans risque.

### Tester sans toucher à sa machine

Une Fedora vierge dans Docker rejoue toute l'installation et les tests :

```bash
make docker-build    # construit l'image (échoue si un test échoue)
make docker-run      # entre dans le conteneur (jetable, sous zsh)
make docker-shell    # idem, avec le repo monté : modifs visibles en direct
```

Si l'utilisateur n'est pas dans le groupe `docker` : ajouter `DOCKER="sudo docker"`.
Le cache est découpé par étape : modifier un dotfile ne rejoue que `dotfiles` et `test`.

---

## Structure

```
Makefile            squelette : réglages, help, install, inclusion des modules
mk/common.mk        variables, macros (link, couleurs), garde-fou check-fedora
mk/base.mk          install-base        ← packages/base.txt
mk/shell.mk         install-shell       ← packages/shell.txt   (+ starship dans /opt)
mk/apps.mk          install-apps        ← packages/apps.txt    (+ police)
mk/vscode.mk        install-vscode      (dépôt Microsoft + paquet code)
mk/docker-engine.mk install-docker      (dépôt Docker CE + groupe docker + tun)
mk/flatpak.mk       install-flatpak     ← packages/flatpak.txt (Flathub : Obsidian…)
mk/dotfiles.mk      dotfiles            ← dotfiles/
mk/test.mk          test
mk/docker.mk        docker-*            (uniquement sur l'hôte)
packages/*.txt      un paquet dnf par ligne, commentaires # autorisés
dotfiles/           zsh, kitty, nvim, tmux, git
Dockerfile          Fedora de test, une couche par étape
```

---

## Modifier la config

| Je veux… | Où |
|---|---|
| Ajouter un paquet des dépôts Fedora | Une ligne dans `packages/<étape>.txt` (vérifier qu'il existe : `dnf info <nom>`) |
| Modifier une config | Directement dans `dotfiles/` : `~` pointe dessus, c'est immédiat, `git diff` le voit |
| Ajouter un dotfile | Le copier dans `dotfiles/<outil>/` + une ligne `$(call link,…)` dans `mk/dotfiles.mk` |
| Ajouter un outil absent des dépôts | Cible-fichier `/opt/<outil>/<version>/…` avec version **et** sha256 épinglés (modèle : starship dans `mk/shell.mk`) |
| Ajouter une étape | Nouveau `mk/<étape>.mk` + l'ajouter à `MODULES` dans le `Makefile` + `COPY`/`RUN` dans le `Dockerfile` + ses tests dans `mk/test.mk` |

Toujours valider avec `make docker-build` avant de commiter.

---

## Mettre à jour

```bash
cd ~/conf-fedora && git pull && make install    # appliquer la dernière version de la config
sudo dnf upgrade --refresh                      # mises à jour de la version Fedora actuelle
```

Changement de version majeure de Fedora (une fois par an environ) :

```bash
sudo dnf system-upgrade download --releasever=<N+1>
sudo dnf offline reboot
```
- **Licence** : [MIT](LICENSE)
