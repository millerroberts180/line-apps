#!/bin/zsh
# How many times each download has been fetched, from the apps' GitHub releases (where the site's
# /downloads/ links lead). Counts every fetch: the site's buttons, Homebrew and direct links alike, and
# a bot's too, including the counts of earlier builds that a rebuild replaced (docs/download-counts.tsv). Counting started on 2026-11-30, when the files moved to GitHub; earlier downloads from
# Vercel weren't counted. Needs the gh CLI; no sign-in is needed for public repositories.
#
#   scripts/downloads.sh
set -euo pipefail
root="${0:A:h:h}"
ledger="$root/docs/download-counts.tsv"

# Counts from files that were replaced by a rebuild (scripts/publish-download.sh keeps them).
typeset -A earlier
if [[ -f $ledger ]]; then
  while IFS=$'\t' read -r repo tag name count replaced; do
    [[ $repo == repo ]] && continue
    earlier[$name]=$(( ${earlier[$name]:-0} + count ))
  done < "$ledger"
fi

total=0
printf '%-26s %-9s %9s\n' File Release Downloads
for repo in tuck pulse hum glow line-apps; do
  while IFS=$'\t' read -r tag name count; do
    [[ $name == *.sha256 ]] && continue
    count=$(( count + ${earlier[$name]:-0} ))
    printf '%-26s %-9s %9d\n' "$name" "$tag" "$count"
    total=$((total + count))
  done < <(gh api "repos/millerroberts180/$repo/releases" --paginate \
             -q '.[] | .tag_name as $t | .assets[] | [$t, .name, .download_count] | @tsv')
done
printf '%-26s %-9s %9d\n' Total '' "$total"
