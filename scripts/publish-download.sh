#!/bin/zsh
# Puts a rebuilt download on its app's GitHub release, where the site's /downloads/ links lead. GitHub
# restarts a file's download count when the file is replaced, so the old count goes into
# docs/download-counts.tsv first, and scripts/downloads.sh adds it back. Makes the release if the
# version is new. Commit the ledger afterwards.
#
#   scripts/publish-download.sh <repo> <file>
#   scripts/publish-download.sh tuck ~/Desktop/Tuck/dist/Tuck-1.0.0-unsigned.dmg
#
# The file is published under its site name (Tuck-1.0.0.dmg, without "-unsigned").
set -euo pipefail
root="${0:A:h:h}"
repo=$1 file=$2
name=${file:t:s/-unsigned/}
version=$(print -r -- $name | sed -E 's/^[A-Za-z-]+-([0-9][0-9.]*[0-9])\..*$/\1/')
tag="v$version"
ledger="$root/docs/download-counts.tsv"
[[ -f $ledger ]] || printf 'repo\ttag\tfile\tcount\treplaced\n' > "$ledger"

if gh release view "$tag" -R "millerroberts180/$repo" >/dev/null 2>&1; then
  old=$(gh api "repos/millerroberts180/$repo/releases/tags/$tag" -q ".assets[] | select(.name == \"$name\") | .download_count")
  if [[ -n $old && $old -gt 0 ]]; then
    printf '%s\t%s\t%s\t%s\t%s\n' "$repo" "$tag" "$name" "$old" "$(date +%F)" >> "$ledger"
    echo "Kept $old earlier downloads of $name in docs/download-counts.tsv"
  fi
else
  gh release create "$tag" -R "millerroberts180/$repo" --target main --title "${name%%-[0-9]*} $version" \
    --notes "Not notarized by Apple yet: macOS asks you to confirm the first time you open it. Step-by-step guide, virus scans and checksums: https://lineapps.vercel.app/install/"
fi
staged=$(mktemp -d)
cp "$file" "$staged/$name"
gh release upload "$tag" "$staged/$name" -R "millerroberts180/$repo" --clobber
rm -rf "$staged"
echo "Published https://github.com/millerroberts180/$repo/releases/download/$tag/$name"
