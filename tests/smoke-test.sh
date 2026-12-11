#!/bin/bash
# Smoke test run inside a freshly built image, as its default user, before
# the image is pushed. It checks what the images promise their users, not
# just that the build finished.
#
# Usage: smoke-test.sh <image>    e.g. smoke-test.sh ubuntu-24-dev
set -uo pipefail

image="${1:?usage: smoke-test.sh <image>}"
failures=0

pass() { echo "ok   $*"; }
fail() {
  echo "FAIL $*"
  failures=$((failures + 1))
}

# check <description> <command...>: run the command and report the result.
check() {
  local what="$1"
  shift
  local out
  if out="$("$@" 2>&1)"; then
    pass "${what}${out:+: ${out%%$'\n'*}}"
  else
    fail "${what}${out:+: ${out%%$'\n'*}}"
  fi
}

# --- Every image --------------------------------------------------------

check "user is dev" test "$(id -un)" = dev
check "uid is 1001" test "$(id -u)" = 1001
check "/home/dev/.ssh is mode 700" test "$(stat -c %a "${HOME}/.ssh")" = 700
check "/home/dev/.ssh is empty" test -z "$(ls -A "${HOME}/.ssh")"
check "no git user.name" test -z "$(git config --global user.name || true)"
check "no git user.email" test -z "$(git config --global user.email || true)"
check "LANG is en_US.UTF-8" test "${LANG:-}" = en_US.UTF-8
check "git" git --version
check "python3" python3 --version

# --- Per image ------------------------------------------------------------

sudo_checks() {
  check "sudo -v without a password" sudo -n -v
  check "sudo runs a command" sudo -n true
  check "secure_path kept" sudo -n grep -q secure_path /etc/sudoers
}

yocto_host_checks() {
  local tool
  for tool in gcc g++ make gawk chrpath diffstat cpio unzip xz zstd lz4 socat; do
    check "${tool} on PATH" command -v "${tool}"
  done
  check "git-lfs" git lfs version
}

dev_checks() {
  # PATH must work without shell startup files, as in GitHub Actions run
  # steps (bash --noprofile --norc), which is how this script is started.
  check "repo is /home/dev/bin/repo" test "$(command -v repo)" = /home/dev/bin/repo
  check "repo is executable" test -x /home/dev/bin/repo
  check "cmake is /home/dev/cmake/bin/cmake" test "$(command -v cmake)" = /home/dev/cmake/bin/cmake
  check "cmake runs" cmake --version
  check "clang-18" clang-18 --version
  check "ninja" ninja --version
}

case "${image}" in
  ubuntu-24-dev | ubuntu-22-dev)
    sudo_checks
    yocto_host_checks
    dev_checks
    check "apt lists removed" test -z "$(find /var/lib/apt/lists -mindepth 1 -maxdepth 1 \
      ! -name partial ! -name lock 2>/dev/null)"
    ;;
  ubuntu-20-dev)
    sudo_checks
    yocto_host_checks
    dev_checks
    ;;
  ubuntu-18-dev)
    yocto_host_checks
    check "/bin/sh is bash" test "$(readlink -f /bin/sh)" = /bin/bash
    check "repo-1 launcher in /home/dev/bin" test -x /home/dev/bin/repo
    ;;
  ubuntu-16-dev)
    check "git-lfs" git lfs version
    check "repo is /home/dev/bin/repo" test "$(command -v repo)" = /home/dev/bin/repo
    check "repo is executable" test -x /home/dev/bin/repo
    ;;
  ubuntu-20-user | ubuntu-22-user | ubuntu-24-user)
    sudo_checks
    check "ssh client" command -v ssh
    check "virtualenv" python3 -m virtualenv --version
    ;;
  *)
    fail "no smoke test for image ${image}"
    ;;
esac

if [ "${failures}" -ne 0 ]; then
  echo "${failures} check(s) failed for ${image}"
  exit 1
fi
echo "all checks passed for ${image}"
