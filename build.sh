#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OMC="${OMC:-$HERE/bin/omc-epoll}"
mkdir -p "$HERE/bin"
if [ ! -x "$OMC" ]; then
  BASE_OMC="${BASE_OMC:-$HOME/omega-mv/seed/out/omc}"
  "$BASE_OMC" < "$HERE/omc-epoll/omc.om" > "$HERE/bin/omc-epoll.s1"
  chmod +x "$HERE/bin/omc-epoll.s1"
  "$HERE/bin/omc-epoll.s1" < "$HERE/omc-epoll/omc.om" > "$OMC"
  chmod +x "$OMC"
  rm -f "$HERE/bin/omc-epoll.s1"
fi
ARCH="$(uname -m)"
if [ "$ARCH" = "x86_64" ]; then
  { printf 'target x86linux\nom2\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/b64url.om" "$HERE/om/json_jwt.om" "$HERE/om/pgwire.om" "$HERE/om/gzip_fast.om" "$HERE/om/pg_async.om" "$HERE/om/server_r2.om"; } | "$OMC" > "$HERE/bin/omega-million"
else
  { printf 'om2\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/b64url.om" "$HERE/om/json_jwt.om" "$HERE/om/pgwire.om" "$HERE/om/gzip_fast.om" "$HERE/om/pg_async.om" "$HERE/om/server_r2.om"; } | "$OMC" > "$HERE/bin/omega-million"
fi
chmod +x "$HERE/bin/omega-million"
