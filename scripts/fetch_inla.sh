#!/bin/bash
# Usage: scripts/fetch_inla.sh <INLA_VERSION>
#
# Downloads INLA_<version>.tar.gz into .cache/inla/ before the image build,
# retrying until the server returns a real gzip file. inla.r-inla-download.org
# intermittently answers automated clients with an HTML "One moment, please..."
# page instead of the file, which breaks the download inside `docker build`.
# install_inla.sh uses the cached file when present. Does nothing if the file
# is already cached.
set -euo pipefail

VERSION="${1:?usage: $0 <INLA_VERSION>}"
URL="https://inla.r-inla-download.org/R/testing/src/contrib/INLA_${VERSION}.tar.gz"
DIR="$(cd "$(dirname "$0")/.." && pwd)/.cache/inla"
OUT="${DIR}/INLA_${VERSION}.tar.gz"
ATTEMPTS="${INLA_FETCH_ATTEMPTS:-30}"
WAIT="${INLA_FETCH_WAIT:-20}"

is_gzip() { [ "$(head -c 2 "$1" 2>/dev/null | od -An -tx1 | tr -d ' \n')" = "1f8b" ]; }

mkdir -p "$DIR"
if [ -f "$OUT" ] && is_gzip "$OUT" && tar -tzf "$OUT" >/dev/null 2>&1; then
  echo "INLA ${VERSION} already cached: ${OUT}"
  exit 0
fi

for i in $(seq 1 "$ATTEMPTS"); do
  rm -f "${OUT}.part"
  if curl -fsSL -o "${OUT}.part" "$URL" && is_gzip "${OUT}.part" && tar -tzf "${OUT}.part" >/dev/null 2>&1; then
    mv "${OUT}.part" "$OUT"
    echo "INLA ${VERSION} downloaded (attempt ${i}): ${OUT}"
    exit 0
  fi
  echo "attempt ${i}/${ATTEMPTS}: server did not return the tarball; retrying in ${WAIT}s" >&2
  sleep "$WAIT"
done
rm -f "${OUT}.part"
echo "ERROR: could not download INLA ${VERSION} after ${ATTEMPTS} attempts" >&2
exit 1
