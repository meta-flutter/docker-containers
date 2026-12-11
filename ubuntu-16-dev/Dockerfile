# Yocto build host on Ubuntu 16.04. Ubuntu 16.04 is past standard support;
# see the README. Dependabot moves the base image digest.
FROM ubuntu:16.04@sha256:1f1a2d56de1d604801a9671f301190704c25d604a416f59e03c04f5c6ffee0d6

ARG DEBIAN_FRONTEND=noninteractive
ARG RUNNER_UID=1001
# SHA-256 of Google's Python 2 repo launcher (repo-1). A mismatch means a new
# launcher was published: review it and bump.
ARG REPO1_LAUNCHER_SHA256=b5caa4be6496419057c5e1b1cdff1e4bdd3c1845eec87bd89ecb2e463a3ee62c

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# One layer so the package lists are never stale. They are kept: users of
# this image install more packages at run time.
RUN apt-get update \
  && apt-get install -y \
       lsb-release wget software-properties-common \
       bash gawk git-core diffstat unzip texinfo gcc-multilib build-essential \
       chrpath socat cpio python python3-pexpect xz-utils debianutils \
       libxml-simple-perl dos2unix jq nano locales make xsltproc \
       docbook-utils fop dblatex xmlto python-git realpath gettext curl \
       android-tools-fsutils git iputils-ping libgmp-dev libmpc-dev \
       libsdl1.2-dev libssl-dev pylint python3 python3-git python3-jinja2 \
       python3-pip xterm

# hadolint ignore=DL3042
RUN pip3 install virtualenv

# Ubuntu 16.04 has no git-lfs package, so it still comes from packagecloud.
# curl -f and pipefail keep an HTTP error page from being piped to bash.
RUN curl -fsSL https://packagecloud.io/install/repositories/github/git-lfs/script.deb.sh | bash \
  && apt-get install -y git-lfs \
  && apt-get autoremove -y \
  && apt-get autoclean

RUN adduser --disabled-password --gecos '' -u "${RUNNER_UID}" dev \
  && locale-gen en_US.UTF-8

ENV LANG=en_US.UTF-8

USER dev
WORKDIR /home/dev

# Set in the image rather than ~/.bashrc: GitHub Actions run steps start bash
# with --noprofile --norc, so a PATH set in .bashrc never reached CI.
ENV PATH=/home/dev/bin:${PATH}

# No SSH key is generated here: a key baked into a public image is a private
# key anyone can pull. Mount one at run time.
RUN mkdir -m 700 /home/dev/.ssh \
  && git config --global credential.helper 'cache --timeout 3600' \
  && git config --global core.autocrlf false \
  && git config --global core.filemode false \
  && git config --global color.ui false

# Python 2 repo launcher. This was downloaded from git.codelinaro.org without
# a checksum; it now comes from Google's repo-1, as in ubuntu-18-dev, checked
# against a pinned checksum.
RUN mkdir -p /home/dev/bin \
  && curl -fsSL --retry 5 -o /home/dev/bin/repo \
       https://storage.googleapis.com/git-repo-downloads/repo-1 \
  && echo "${REPO1_LAUNCHER_SHA256}  /home/dev/bin/repo" | sha256sum -c - \
  && chmod a+x /home/dev/bin/repo
