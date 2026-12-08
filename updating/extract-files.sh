#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <path-to-racket-minimal-tarball.tgz>" >&2
  exit 1
fi

tarball="$1"

echo 'ZOS = ['
tar tzf "$tarball" | grep '\.zo$' | sed 's|^racket/||; s|.*|"&",|'
echo ']'
echo ''
echo 'BINARIES = ['
echo '"bin/racket",'
echo '"bin/raco",'
(tar tzf "$tarball" | grep '\.dylib$' || true) | sed 's|^racket/||; s|.*|"&",|'
echo ']'
