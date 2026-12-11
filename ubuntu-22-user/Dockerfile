# Minimal runner user image on Ubuntu 22.04.
# Published for linux/amd64 and linux/arm64.
# Dependabot moves the base image digest.
FROM ubuntu:22.04@sha256:b000e69a50ff940390233025e7a337fb8469b509e2334fa4d018ac30f3e18cdb

ENV DEBIAN_FRONTEND=noninteractive
ARG RUNNER_USER_UID=1001
ARG DOCKER_GROUP_GID=121

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# One layer so the package lists are never stale. They are kept: users of
# this image install more packages at run time.
RUN apt-get update \
  && apt-get install -y \
       locales openssh-client git git-core sudo python3 python3-pip python3-git \
  && locale-gen en_US.UTF-8

ENV LANG=en_US.UTF-8

# hadolint ignore=DL3042
RUN pip3 install virtualenv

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

# No SSH key is generated here: a key baked into a public image is a private
# key anyone can pull. Mount one at run time.
RUN mkdir -m 700 /home/dev/.ssh
