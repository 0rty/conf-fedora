# Image de TEST : une Fedora vierge sur laquelle on rejoue le Makefile,
# comme on le ferait sur un nouveau PC.
#
# CACHE : Docker réutilise une couche tant que son instruction ET ses entrées
# (fichiers copiés, couches précédentes) n'ont pas changé. Dès qu'une couche
# change, TOUTES les suivantes sont reconstruites.
# → Ordre : du plus stable au plus souvent modifié, et chaque fichier copié
#   juste avant l'étape qui en a besoin (jamais un `COPY .` global en tête).
FROM fedora:latest

# L'image Fedora est minimale : ni sudo ni make.
# /.dockerenv : Docker le crée au `run` mais PAS pendant le `build`.
# On le crée pour que le Makefile puisse détecter "je suis dans Docker"
# (il utilise alors `-include` : les modules mk/ arrivent un par un).
RUN dnf install -y sudo make && dnf clean all && touch /.dockerenv

# Un utilisateur normal (comme sur un vrai PC), sudo sans mot de passe
# UNIQUEMENT le temps du build (retiré à la fin, astuce skillarch).
RUN useradd -m -s /bin/bash -G wheel dev && \
    echo 'dev ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/dev

USER dev
WORKDIR /opt/conf-fedora

# --- Squelette : change rarement → tout en haut ---------------------------------
# --chown : les fichiers appartiennent à dev (sinon root, car COPY ignore USER).
COPY --chown=dev:dev Makefile ./
COPY --chown=dev:dev mk/common.mk mk/

# --- Une étape = son module + ses données, puis RUN ---------------------------
COPY --chown=dev:dev mk/base.mk mk/
COPY --chown=dev:dev packages/base.txt packages/
RUN make install-base

COPY --chown=dev:dev mk/shell.mk mk/
COPY --chown=dev:dev packages/shell.txt packages/
RUN make install-shell

COPY --chown=dev:dev mk/apps.mk mk/
COPY --chown=dev:dev packages/apps.txt packages/
RUN make install-apps

# VS Code : dépôt tiers Microsoft + paquet `code` (aucune donnée annexe à copier).
COPY --chown=dev:dev mk/vscode.mk mk/
RUN make install-vscode

# Docker CE : installe le paquet (le service systemd et le groupe ne sont pas
# testables dans le build, ils sont sautés via la détection /.dockerenv).
COPY --chown=dev:dev mk/docker-engine.mk mk/
RUN make install-docker

# Flatpak : installe flatpak + ajoute Flathub (l'install des apps est sautée dans
# le conteneur via /.dockerenv ; le build vérifie juste flatpak + le dépôt).
COPY --chown=dev:dev mk/flatpak.mk mk/
COPY --chown=dev:dev packages/flatpak.txt packages/
RUN make install-flatpak

# Les dotfiles changent souvent → après les installs (longues) : les modifier
# ne rejoue que les liens et les tests, en quelques secondes.
COPY --chown=dev:dev mk/dotfiles.mk mk/
COPY --chown=dev:dev dotfiles/ dotfiles/
RUN make dotfiles

COPY --chown=dev:dev mk/test.mk mk/
RUN make test

# Fin du build : sudo redemande un mot de passe (dev n'en a pas → pas de sudo).
USER root
RUN rm /etc/sudoers.d/dev
USER dev
WORKDIR /home/dev
CMD ["/bin/zsh", "-l"]
