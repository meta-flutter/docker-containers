# Ubuntu 20.04 runner image with meta-flutter/workspace-automation set up.
# Ubuntu 20.04 is past standard support; see the README.
# Dependabot moves the base image digest.
FROM ubuntu:20.04@sha256:8feb4d8ca5354def3d8fce243717141ce31e2c428701f6682bd2fafe15388214

ENV DEBIAN_FRONTEND=noninteractive
ARG RUNNER_USER_UID=1001
ARG DOCKER_GROUP_GID=121
# workspace-automation commit to build from. Pinned so a rebuild produces the
# same image; bump it to pick up workspace-automation changes.
ARG WORKSPACE_AUTOMATION_REF=7dc6df07951858f98f2845166b94dd77248059fb

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# One layer so the package lists are never stale. They are kept:
# flutter_workspace.py installs more packages.
RUN apt-get update \
  && apt-get install -y \
       locales openssh-client git git-core sudo python3 python3-pip \
       python3-git python3-virtualenv \
  && locale-gen en_US.UTF-8

ENV LANG=en_US.UTF-8

# Runner user, with passwordless sudo through a drop-in rather than by
# replacing /etc/sudoers, which would lose secure_path and env_reset.
# verifypw=any: the stock %sudo rule in /etc/sudoers still asks for a
# password, and with the default verifypw=all, sudo -v would too.
RUN adduser --disabled-password --gecos '' -u "${RUNNER_USER_UID}" dev \
  && groupadd docker --gid "${DOCKER_GROUP_GID}" \
  && usermod -aG sudo,docker dev \
  && printf '%s\n' \
       '%sudo ALL=(ALL:ALL) NOPASSWD:ALL' \
       'Defaults env_keep += "DEBIAN_FRONTEND"' \
       'Defaults verifypw=any' \
       > /etc/sudoers.d/dev \
  && chmod 0440 /etc/sudoers.d/dev \
  && visudo -cf /etc/sudoers.d/dev

USER dev
WORKDIR /home/dev

# Install workspace automation at the pinned commit.
RUN git clone https://github.com/meta-flutter/workspace-automation.git \
  && git -C workspace-automation checkout --detach "${WORKSPACE_AUTOMATION_REF}"
WORKDIR /home/dev/workspace-automation
ENV PREFER_LLVM=14
RUN ./flutter_workspace.py
