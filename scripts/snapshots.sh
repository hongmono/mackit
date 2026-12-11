#!/usr/bin/env bash
# 설정 창 페이지를 PNG 로 쓴다. 사용법: scripts/snapshots.sh <출력 폴더> [빌드 산출물 경로]
set -euo pipefail
OUT="${1:?출력 폴더}"
BIN="${2:-.build/release/MacKit}"
mkdir -p "$OUT"
for page in general keyRemap hud appInput tipTap permissions; do
    "$BIN" --snapshot "$page" "$OUT/$page-light.png"
done
for page in keyRemap hud; do
    "$BIN" --snapshot "$page" "$OUT/$page-dark.png" dark
done
ls "$OUT"
