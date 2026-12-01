# Image de TEST : une Fedora vierge sur laquelle on rejoue le Makefile,
# comme on le ferait sur un nouveau PC.
FROM fedora:latest

# L'image Fedora est minimale : ni sudo ni make.
# /.dockerenv : Docker le crée au `run` mais PAS pendant le `build`.
# On le crée pour que le Makefile puisse détecter "je suis dans Docker".
RUN dnf install -y sudo make && dnf clean all && touch /.dockerenv

# Un utilisateur normal (comme sur un vrai PC), sudo sans mot de passe
# UNIQUEMENT le temps du build (retiré à la fin, astuce skillarch).
RUN useradd -m -s /bin/bash -G wheel dev && \
    echo 'dev ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/dev

COPY --chown=dev:dev . /opt/conf-fedora
USER dev
WORKDIR /opt/conf-fedora

# Une couche Docker par cible : si une étape casse, Docker reprend
# depuis le cache des étapes précédentes au prochain build.
RUN make install-base
RUN make install-shell
RUN make install-apps
RUN make dotfiles
RUN make test

# Fin du build : sudo redemande un mot de passe (dev n'en a pas → pas de sudo).
USER root
RUN rm /etc/sudoers.d/dev
USER dev
WORKDIR /home/dev
CMD ["/bin/zsh", "-l"]
