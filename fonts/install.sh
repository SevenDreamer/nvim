#!/usr/bin/env bash
# macOS/Linux 用户级安装，不需要 sudo。
set -euo pipefail
here="$(cd -- "$(dirname -- "$0")" && pwd)"
case "$(uname -s)" in
  Darwin) dest="$HOME/Library/Fonts/SevenDreamer-MapleMono" ;;
  Linux) dest="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/SevenDreamer-MapleMono" ;;
  *) echo 'Windows 请使用 fonts/install.ps1' >&2; exit 1 ;;
esac
checksum() { if command -v sha256sum >/dev/null; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
hash="$(checksum "$here/maple-mono.json" | cut -c1-64)"
tag="maple-v7.9-${hash:0:16}"
if [[ -f "$dest/.config-sha256" ]]; then
  [[ "$(cat "$dest/.config-sha256")" == "$hash" ]] || { echo '请先卸载旧版本字体' >&2; exit 1; }
  if (cd "$dest" && checksum -c fonts.sha256); then echo "字体已安装：$tag"; exit 0; fi
fi
stage="$(mktemp -d)"
trap 'rm -r -- "$stage"' EXIT
base="https://github.com/SevenDreamer/nvim/releases/download/$tag"
for f in SHA256SUMS MapleMono-NF-CN.zip; do
  curl --fail --location --retry 2 --max-time 600 --output "$stage/$f" "$base/$f"
done
cd "$stage"
[[ "$(wc -l < SHA256SUMS | tr -d ' ')" == 1 ]]
grep -Eq '^[0-9a-fA-F]{64}  MapleMono-NF-CN\.zip$' SHA256SUMS
checksum -c SHA256SUMS
unzip -Z1 MapleMono-NF-CN.zip | while IFS= read -r f; do
  [[ "$f" =~ ^(MapleMono-NF-CN-[A-Za-z]+\.ttf|LICENSE\.txt|AUTHORS\.txt|config\.json|build-config\.json|manifest\.json|fonts\.sha256)$ ]] || exit 1
done
mkdir files; unzip -q MapleMono-NF-CN.zip -d files; cd files
[[ "$(checksum config.json | cut -c1-64)" == "$hash" ]]
[[ "$(wc -l < fonts.sha256 | tr -d ' ')" == 16 ]]
while IFS= read -r line; do
  [[ "$line" =~ ^[0-9a-fA-F]{64}[[:space:]][[:space:]]MapleMono-NF-CN-[A-Za-z]+\.ttf$ ]] || exit 1
done < fonts.sha256
checksum -c fonts.sha256
mkdir -p "$dest"
for f in *.ttf; do
  if [[ -e "$dest/$f" ]] && ! cmp -s -- "$f" "$dest/$f"; then echo "不覆盖不同版本：$dest/$f" >&2; exit 1; fi
done
cp -- *.ttf LICENSE.txt AUTHORS.txt fonts.sha256 "$dest/"
printf '%s\n' "$hash" > "$dest/.config-sha256"
if command -v fc-cache >/dev/null; then fc-cache -f "$dest"; fi
echo '已安装 Maple Mono NF CN。请重新打开终端。'
