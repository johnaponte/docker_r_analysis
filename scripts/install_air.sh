#!/bin/bash
set -euo pipefail

# Air (Posit's R formatter), pinned to AIR_VERSION, installed to /usr/local/bin
# so root and rstudio (and --entrypoint "" containers) all find it on PATH.
# Downloads the release tarball for the build architecture and verifies its
# published sha256 instead of piping the installer script into sh.
: "${AIR_VERSION:?AIR_VERSION must be set}"

case "$(uname -m)" in
  x86_64)  arch=x86_64 ;;
  aarch64) arch=aarch64 ;;
  *) echo "ERROR: unsupported architecture $(uname -m)" >&2; exit 1 ;;
esac

asset="air-${arch}-unknown-linux-gnu.tar.gz"
url="https://github.com/posit-dev/air/releases/download/${AIR_VERSION}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "${tmp}/${asset}" "${url}/${asset}"
curl -fsSL -o "${tmp}/${asset}.sha256" "${url}/${asset}.sha256"
(cd "$tmp" && echo "$(cut -d' ' -f1 "${asset}.sha256")  ${asset}" | sha256sum -c -)

tar -xzf "${tmp}/${asset}" -C "$tmp"
install -m 0755 "$(find "$tmp" -type f -name air | head -n1)" /usr/local/bin/air
air --version
