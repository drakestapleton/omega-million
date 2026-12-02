#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Build self-hosted omc-epoll (Stage 1 == Stage 2 fixpoint) + native Rung 5 io_uring omega-million + bench_wire.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OMC="${OMC:-$HERE/bin/omc-epoll}"
ARCH="$(uname -m)"
mkdir -p "$HERE/bin"

hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

find_or_fetch_base_omc() {
  if [ -n "${BASE_OMC:-}" ] && [ -x "$BASE_OMC" ]; then
    printf '%s\n' "$BASE_OMC"
    return 0
  fi
  for cand in "$HOME/omega-mv/seed/out/omc" "$HOME/canon/omega-mv/seed/out/omc" "$HOME/.local/bin/omc" "/usr/local/bin/omc" "$(command -v omc 2>/dev/null || true)"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
      printf '%s\n' "$cand"
      return 0
    fi
  done
  BASE="https://interplane.io/omega/downloads"
  if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "amd64" ]; then
    TAR="omega-compiler-bb1f6ccb-linux-x86_64.tar.gz"
    SUM="omega-bb1f6ccb-linux-x86_64.sha256"
  elif [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
    TAR="omega-compiler-3086ed3ca106-linux-aarch64.tar.gz"
    SUM="omega-3086ed3ca106.sha256"
  else
    echo "FAIL: unsupported host arch $ARCH and no BASE_OMC set" >&2
    exit 2
  fi
  TMPD="$(mktemp -d "${TMPDIR:-/tmp}/omega-omc-boot.XXXXXX")"
  curl -fsSL "$BASE/$TAR" -o "$TMPD/$TAR"
  curl -fsSL "$BASE/$SUM" -o "$TMPD/$SUM"
  EXP="$(grep "$TAR" "$TMPD/$SUM" | awk '{print $1}' | head -n 1)"
  GOT="$(hash_file "$TMPD/$TAR")"
  if [ -z "$EXP" ] || [ "$EXP" != "$GOT" ]; then
    echo "FAIL: base omc tarball sha256 mismatch (exp=$EXP got=$GOT)" >&2
    rm -rf "$TMPD"
    exit 2
  fi
  tar -xzf "$TMPD/$TAR" -C "$TMPD"
  BIN_OMC="$(find "$TMPD" -type f -name omc -perm -u+x | head -n 1)"
  if [ -z "$BIN_OMC" ]; then
    echo "FAIL: omc binary not found in $TAR" >&2
    rm -rf "$TMPD"
    exit 2
  fi
  cp "$BIN_OMC" "$HERE/bin/omc-base"
  chmod +x "$HERE/bin/omc-base"
  rm -rf "$TMPD"
  printf '%s\n' "$HERE/bin/omc-base"
}

if [ ! -x "$OMC" ] || [ "$HERE/omc-epoll/omc.om" -nt "$OMC" ]; then
  BASE_OMC_BIN="$(find_or_fetch_base_omc)"
  if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "amd64" ]; then
    { printf 'target x86linux\n'; cat "$HERE/omc-epoll/omc.om"; } | "$BASE_OMC_BIN" > "$HERE/bin/omc-epoll.s1"
    chmod +x "$HERE/bin/omc-epoll.s1"
    { printf 'target x86linux\n'; cat "$HERE/omc-epoll/omc.om"; } | "$HERE/bin/omc-epoll.s1" > "$OMC"
  else
    "$BASE_OMC_BIN" < "$HERE/omc-epoll/omc.om" > "$HERE/bin/omc-epoll.s1"
    chmod +x "$HERE/bin/omc-epoll.s1"
    "$HERE/bin/omc-epoll.s1" < "$HERE/omc-epoll/omc.om" > "$OMC"
  fi
  chmod +x "$OMC"
  S1_H="$(hash_file "$HERE/bin/omc-epoll.s1")"
  S2_H="$(hash_file "$OMC")"
  rm -f "$HERE/bin/omc-epoll.s1"
  if [ "$S1_H" != "$S2_H" ]; then
    echo "FAIL: omc-epoll self-hosting fixpoint mismatch (s1=$S1_H s2=$S2_H)" >&2
    exit 3
  fi
  echo "OK: omc-epoll fixpoint ($ARCH) sha256=$S2_H" >&2
fi

if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "amd64" ]; then
  { printf 'target x86linux\nom2 release\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/wx_sha256_pe.om" "$HERE/om/b64url.om" "$HERE/om/json_jwt.om" "$HERE/om/pgwire.om" "$HERE/om/pg_uring.om" "$HERE/om/gzip_fast.om" "$HERE/om/memo_engine.om" "$HERE/om/gb10_live_rank.om" "$HERE/om/server_r5.om"; } | "$OMC" > "$HERE/bin/omega-million.tmp"
  { printf 'target x86linux\nom2 release\n'; cat "$HERE/om/bench_wire.om"; } | "$OMC" > "$HERE/bin/bench_wire.tmp"
  { printf 'target x86linux\nom2 release\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/omega_stateless.om"; } | "$OMC" > "$HERE/bin/omega-stateless.tmp"
  { printf 'target x86linux\nom2 release\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/bench_stateless.om"; } | "$OMC" > "$HERE/bin/bench-stateless.tmp"
else
  { printf 'om2 release\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/wx_sha256_pe.om" "$HERE/om/b64url.om" "$HERE/om/json_jwt.om" "$HERE/om/pgwire.om" "$HERE/om/pg_uring.om" "$HERE/om/gzip_fast.om" "$HERE/om/memo_engine.om" "$HERE/om/gb10_live_rank.om" "$HERE/om/server_r5.om"; } | "$OMC" > "$HERE/bin/omega-million.tmp"
  { printf 'om2 release\n'; cat "$HERE/om/bench_wire.om"; } | "$OMC" > "$HERE/bin/bench_wire.tmp"
  { printf 'om2 release\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/omega_stateless.om"; } | "$OMC" > "$HERE/bin/omega-stateless.tmp"
  { printf 'om2 release\n'; cat "$HERE/om/sha256_hmac.om" "$HERE/om/bench_stateless.om"; } | "$OMC" > "$HERE/bin/bench-stateless.tmp"
fi
chmod +x "$HERE/bin/omega-million.tmp" "$HERE/bin/bench_wire.tmp" "$HERE/bin/omega-stateless.tmp" "$HERE/bin/bench-stateless.tmp"
mv -f "$HERE/bin/omega-million.tmp" "$HERE/bin/omega-million"
mv -f "$HERE/bin/bench_wire.tmp" "$HERE/bin/bench_wire"
mv -f "$HERE/bin/omega-stateless.tmp" "$HERE/bin/omega-stateless"
mv -f "$HERE/bin/bench-stateless.tmp" "$HERE/bin/bench-stateless"
