# Yocto build host for meta-flutter's dunfell branch, published for
# linux/amd64 and linux/arm64. It follows ubuntu-24-dev on Ubuntu 22.04.
# Dependabot moves the base image digest.
FROM ubuntu:22.04@sha256:b000e69a50ff940390233025e7a337fb8469b509e2334fa4d018ac30f3e18cdb

ARG CMAKE_VERSION=3.31.8
# SHA-256 of the repo launcher. Google updates the launcher in place, so a
# checksum mismatch means a new launcher was published: review it and bump.
ARG REPO_LAUNCHER_SHA256=05f571deafd6ed6da0d20fa707dde29aa5624dbf35553d697a40dbdd4c8d178a
# Fingerprint of the apt.llvm.org signing key. The downloaded key must match
# it before it is trusted for the LLVM apt source.
ARG LLVM_KEY_FINGERPRINT=6084F3CF814B57C1CF12EFD515CF4D18AF4F7421
ARG RUNNER_USER_UID=1001
ARG DOCKER_GROUP_GID=121
ARG TARGETARCH
ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# Yocto host packages, LLVM 18, then the desktop build dependencies, in one
# layer so the package lists are never stale and are removed afterwards.
#
# Ubuntu 22.04 does not ship LLVM 18, so it comes from apt.llvm.org, added as
# a signed apt source after checking the key's fingerprint, rather than by
# running llvm.sh. The package set matches llvm.sh "all", less
# libunwind-18-dev: it conflicts with libunwind-dev below.
#
# git-lfs comes from the Ubuntu archive instead of a piped packagecloud
# script.
RUN apt-get update \
  && apt-get upgrade -y \
  && apt-get install -y apt-utils \
  && apt-get install -y \
       curl lsb-release software-properties-common gnupg apt-file \
       build-essential libtool chrpath cpio debianutils diffstat file \
       gawk gcc git git-lfs iproute2 iputils-ping libacl1 locales python3 \
       python3-git python3-jinja2 python3-pexpect python3-pip python3-subunit \
       socat sudo texinfo unzip wget xz-utils zstd lz4 \
  && curl -fsSL --retry 5 -o /tmp/llvm.asc https://apt.llvm.org/llvm-snapshot.gpg.key \
  && [ "$(gpg --show-keys --with-colons /tmp/llvm.asc \
         | awk -F: '$1 == "fpr" && !n++ {print $10}')" = "${LLVM_KEY_FINGERPRINT}" ] \
  && gpg --dearmor -o /usr/share/keyrings/apt.llvm.org.gpg /tmp/llvm.asc \
  && rm -rf /tmp/llvm.asc /root/.gnupg \
  && echo "deb [signed-by=/usr/share/keyrings/apt.llvm.org.gpg] http://apt.llvm.org/jammy/ llvm-toolchain-jammy-18 main" \
       > /etc/apt/sources.list.d/apt.llvm.org.list \
  && apt-get update \
  && apt-get install -y \
       clang-18 lldb-18 lld-18 clangd-18 clang-tidy-18 clang-format-18 \
       clang-tools-18 llvm-18-dev llvm-18-tools libomp-18-dev libc++-18-dev \
       libc++abi-18-dev libclang-common-18-dev libclang-18-dev \
       libclang-cpp18-dev liblldb-18-dev libclang-rt-18-dev libpolly-18-dev \
  && apt-get install -y \
       libwayland-dev wayland-protocols mesa-common-dev libegl1-mesa-dev \
       libgles2-mesa-dev mesa-utils libcurl4-openssl-dev libjpeg-turbo8-dev \
       libpng-dev libsqlite3-dev libssl-dev libfreetype6-dev libharfbuzz-dev \
       libxi-dev libunwind-dev ninja-build \
  && git lfs install --system \
  && locale-gen en_US.UTF-8 \
  && rm -rf /var/lib/apt/lists/*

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

# Set in the image rather than ~/.bashrc: GitHub Actions run steps start bash
# with --noprofile --norc, so a PATH set in .bashrc never reached CI.
ENV PATH=/home/dev/bin:/home/dev/cmake/bin:${PATH}

# No SSH key is generated here: a key baked into a public image is a private
# key anyone can pull. Mount one at run time.
RUN mkdir -m 700 /home/dev/.ssh

RUN mkdir -p /home/dev/bin \
  && curl -fsSL --retry 5 -o /home/dev/bin/repo \
       https://storage.googleapis.com/git-repo-downloads/repo \
  && echo "${REPO_LAUNCHER_SHA256}  /home/dev/bin/repo" | sha256sum -c - \
  && chmod a+x /home/dev/bin/repo

# CMake publishes x86_64 and aarch64 tarballs; pick the one for the platform
# being built. A failed signature or checksum check fails the build. The
# signing key is fetched by its full fingerprint.
RUN case "${TARGETARCH}" in \
       amd64) CMAKE_ARCH=x86_64 ;; \
       arm64) CMAKE_ARCH=aarch64 ;; \
       *) echo "unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
     esac \
  && gpg --keyserver keyserver.ubuntu.com \
       --recv-keys C6C265324BBEBDC350B513D02D2CEF1034921684 \
  && CMAKE_TGZ="cmake-${CMAKE_VERSION}-linux-${CMAKE_ARCH}.tar.gz" \
  && CMAKE_URL="https://cmake.org/files/v${CMAKE_VERSION%.*}" \
  && curl -fsSLO --compressed --retry 5 --retry-max-time 120 "${CMAKE_URL}/${CMAKE_TGZ}" \
  && curl -fsSLO --compressed --retry 5 --retry-max-time 120 "${CMAKE_URL}/cmake-${CMAKE_VERSION}-SHA-256.txt.asc" \
  && curl -fsSLO --compressed --retry 5 --retry-max-time 120 "${CMAKE_URL}/cmake-${CMAKE_VERSION}-SHA-256.txt" \
  && gpg --verify "cmake-${CMAKE_VERSION}-SHA-256.txt.asc" "cmake-${CMAKE_VERSION}-SHA-256.txt" \
  && grep " ${CMAKE_TGZ}\$" "cmake-${CMAKE_VERSION}-SHA-256.txt" | sha256sum -c - \
  && mkdir -p /home/dev/cmake \
  && tar xzf "${CMAKE_TGZ}" -C /home/dev/cmake --strip-components=1 \
  && rm -f cmake-"${CMAKE_VERSION}"*
