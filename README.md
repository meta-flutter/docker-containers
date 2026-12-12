# docker-containers

Container images for meta-flutter CI and development, published to
`ghcr.io/meta-flutter/meta-flutter/<image>`.

## Images

| Image | Base | Platforms | Purpose | Status |
|---|---|---|---|---|
| `ubuntu-24-dev` | Ubuntu 24.04 | amd64, arm64 | Yocto build host for meta-flutter CI (master, wrynose, scarthgap, kirkstone) | Active, rebuilt weekly |
| `ubuntu-22-dev` | Ubuntu 22.04 | amd64, arm64 | Yocto build host for meta-flutter CI (dunfell) | Active, rebuilt weekly |
| `ubuntu-24-user` | Ubuntu 24.04 | amd64, arm64 | Minimal runner user image | Active |
| `ubuntu-22-user` | Ubuntu 22.04 | amd64, arm64 | Minimal runner user image | Active |
| `ubuntu-20-dev` | Ubuntu 20.04 | amd64 | Yocto build host | End of life |
| `ubuntu-20-user` | Ubuntu 20.04 | amd64 | Minimal runner user image | End of life |
| `ubuntu-18-dev` | Ubuntu 18.04 | amd64 | Yocto build host | End of life |
| `ubuntu-16-dev` | Ubuntu 16.04 | amd64 | Yocto build host | End of life |

"End of life" means the Ubuntu release is past standard support. These images
still build, but get no scheduled rebuilds and no new features. They can be
removed once nothing depends on them.

## Tags

| Tag | Published by |
|---|---|
| `:main` | pushes to `main`, scheduled rebuilds, and manual runs on `main` |
| `:sha-<short>` | every published build |
| `:v*` | pushing a `v*` git tag; a tag push never moves `:main` |

`:main` moves on every rebuild. To make CI reproducible, pin by digest, for
example `ghcr.io/meta-flutter/meta-flutter/ubuntu-24-dev@sha256:...`, and
update the digest deliberately. Every published build also carries an SBOM
and build provenance.

## Running

The images do not contain an SSH key or a git identity. Mount a key read-only
at `/home/dev/.ssh`, and set `GIT_AUTHOR_NAME`, `GIT_AUTHOR_EMAIL`,
`GIT_COMMITTER_NAME` and `GIT_COMMITTER_EMAIL` (or run `git config`) if the
container makes commits.

The `dev` user (UID 1001) has passwordless sudo in the images that configure
it, through `/etc/sudoers.d/dev`.

## Building

Each image has a workflow, `.github/workflows/ubuntuNN-*.yml`, that calls the
shared `.github/workflows/build-image.yml`. Every platform is built natively
on its own GitHub-hosted runner, then run through `tests/smoke-test.sh`
before it is pushed; an image that fails the smoke test is not published.
Pull requests build and test without pushing.

To smoke test a local build:

```sh
docker run --rm -v "$PWD/tests/smoke-test.sh:/smoke-test.sh:ro" \
  --entrypoint bash ubuntu-24-dev --noprofile --norc \
  /smoke-test.sh ubuntu-24-dev
```

To build locally:

```sh
docker build -t ubuntu-24-dev ubuntu-24-dev
```

To add an image, add `<image>/Dockerfile`, copy one of the image workflows
and change its name, paths and `image`/`context` inputs, add a case for it
to `tests/smoke-test.sh`, and add the directory to `.github/dependabot.yml`.

## Maintenance

- Dependabot updates the pinned action SHAs and base image digests weekly.
- The `repo` launcher, the apt.llvm.org key and the CMake tarballs are
  checked against pinned checksums or fingerprints. When an upstream file
  changes, the build fails at that step; review the new file and update the
  pinned value in the Dockerfile.
- `lint.yml` runs actionlint, hadolint and shellcheck on every pull request.
