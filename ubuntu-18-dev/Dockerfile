# Yocto build host on Ubuntu 18.04. Ubuntu 18.04 is past standard support;
# see the README. Dependabot moves the base image digest.
FROM ubuntu:18.04@sha256:152dc042452c496007f07ca9127571cb9c29697f42acbfad72324b2bb2e43c98

ARG DEBIAN_FRONTEND=noninteractive
ARG RUNNER_UID=1001
# SHA-256 of Google's Python 2 repo launcher (repo-1). A mismatch means a new
# launcher was published: review it and bump.
ARG REPO1_LAUNCHER_SHA256=b5caa4be6496419057c5e1b1cdff1e4bdd3c1845eec87bd89ecb2e463a3ee62c

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# One layer so the package lists are never stale. They are kept: users of
# this image install more packages at run time.
# git-lfs comes from the Ubuntu archive instead of a piped packagecloud
# script.
RUN apt-get update \
  && apt-get install -y apt-utils \
  && apt-get install -y \
       gawk wget git-core diffstat unzip texinfo gcc-multilib build-essential \
       chrpath socat cpio python3 python3-pip python3-pexpect xz-utils \
       debianutils iputils-ping libsdl1.2-dev xterm make xsltproc \
       docbook-utils fop dblatex xmlto python-git coreutils gettext locales \
       lsb-release software-properties-common python3-git python3-jinja2 \
       libegl1-mesa pylint3 pylint \
       libncurses5 libncurses5-dev libncursesw5-dev libssl-dev \
       linux-headers-generic u-boot-tools device-tree-compiler bison flex g++ \
       libyaml-dev libmpc-dev libgmp-dev \
       bsdmainutils sed curl bc lrzsz corkscrew nano cvs subversion mercurial \
       nfs-common nfs-kernel-server libarchive-zip-perl dos2unix texi2html \
       libxml2-utils repo rsync srecord liblz4-tool zstd libxml-simple-perl \
       git-lfs \
  && git lfs install --system \
  && locale-gen en_US.UTF-8

ENV LANG=en_US.UTF-8

# Make bash /bin/sh. dpkg-reconfigure on its own keeps the current debconf
# answer, which is dash, so the answer has to be changed first.
RUN echo "dash dash/sh boolean false" | debconf-set-selections \
  && dpkg-reconfigure dash \
  && [ "$(readlink /bin/sh)" = bash ]

RUN adduser --disabled-password --gecos '' -u "${RUNNER_UID}" dev

USER dev
WORKDIR /home/dev

# No SSH key is generated here: a key baked into a public image is a private
# key anyone can pull. Mount one at run time.
RUN mkdir -m 700 /home/dev/.ssh

# Python 2 repo launcher, kept beside the Ubuntu repo package as before, now
# checked against a pinned checksum.
RUN mkdir -p /home/dev/bin \
  && curl -fsSL --retry 5 -o /home/dev/bin/repo \
       https://storage.googleapis.com/git-repo-downloads/repo-1 \
  && echo "${REPO1_LAUNCHER_SHA256}  /home/dev/bin/repo" | sha256sum -c - \
  && chmod a+x /home/dev/bin/repo
