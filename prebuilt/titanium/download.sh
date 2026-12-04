#!/bin/bash
# Baixa o Titanium Browser somente se o APK ainda nao existir.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=version.env
source "$DIR/version.env"

APK="$DIR/Titanium.apk"
TMP="$APK.tmp"

if [[ -s "$APK" ]]; then
    echo "Titanium.apk ja presente ($(stat -c%s "$APK") bytes) - skipping"
    exit 0
fi

echo "Baixando Titanium ${VERSAO}..."
rm -f "$TMP"
if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 3 --connect-timeout 20 -o "$TMP" "$URL"
elif command -v wget >/dev/null 2>&1; then
    wget -q --show-progress -O "$TMP" "$URL"
else
    echo "ERRO: nem curl nem wget estao disponiveis" >&2
    exit 1
fi

if [[ ! -s "$TMP" ]]; then
    rm -f "$TMP"
    echo "ERRO: download vazio" >&2
    exit 1
fi

mv "$TMP" "$APK"
echo "OK: $APK ($(stat -c%s "$APK") bytes)"
