#!/usr/bin/env bash
# Rebuilds the "Recently shipped" table in README.md from the latest commits
# on the owner's public, non-fork repositories (6 most recently pushed).
set -euo pipefail

OWNER="${OWNER:-meraezekiel}"
README="README.md"

rows=$(gh api "users/$OWNER/repos?type=owner&sort=pushed&per_page=20" \
  --jq ".[] | select(.fork|not) | select(.name != \"$OWNER\") | .name" | head -6)

table="| Repo | Latest commit | Date |"$'\n'"|---|---|---|"
for repo in $rows; do
  line=$(gh api "repos/$OWNER/$repo/commits?per_page=1" \
    --jq '.[0] | [(.commit.message|split("\n")[0]|gsub("\\|";"/")), .commit.author.date[0:10], .html_url] | @tsv' 2>/dev/null || true)
  [ -z "$line" ] && continue
  IFS=$'\t' read -r msg date url <<<"$line"
  [ ${#msg} -gt 72 ] && msg="${msg:0:69}..."
  table+=$'\n'"| [$repo](https://github.com/$OWNER/$repo) | [$msg]($url) | $date |"
done

tmp=$(mktemp)
printf '%s\n' "$table" > "$tmp"
awk -v f="$tmp" '
  /<!-- activity:start -->/ { print; while ((getline l < f) > 0) print l; skip=1; next }
  /<!-- activity:end -->/   { skip=0 }
  !skip { print }
' "$README" > "$README.new" && mv "$README.new" "$README"
rm -f "$tmp"
