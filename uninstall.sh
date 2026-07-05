#!/usr/bin/env bash
# Reverses everything install.sh did, using .install-state.posix.log as the
# record of what was created. Restores any backups it made along the way.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="$REPO_ROOT/.install-state.posix.log"
IMPORT_LINE='@~/.agents/AGENTS.md'

if [ ! -f "$STATE_FILE" ]; then
  echo "No $STATE_FILE found - nothing to uninstall."
  exit 0
fi

reverse_lines() {
  awk '{a[NR]=$0} END {for (i=NR;i>=1;i--) print a[i]}' "$1"
}

while IFS='|' read -r type a b c d; do
  case "$type" in
    claude-skill-link)
      path="$a"; status="$b"
      if [ "$status" = "preexisting" ]; then
        echo "  [skip] $path was already present before install - leaving it alone"
        continue
      fi
      if [ -e "$path" ] || [ -L "$path" ]; then
        rm -rf "$path"
        echo "  [removed] $path"
      fi
      ;;
    claude-md-import)
      path="$a"; status="$b"
      if [ "$status" = "preexisting" ]; then
        echo "  [skip] $path already had the import before install"
        continue
      fi
      if [ -f "$path" ]; then
        stripped="$(grep -vF "$IMPORT_LINE" "$path" | sed '/./,$!d')" || true
        if [ -z "$(printf '%s' "$stripped" | tr -d '[:space:]')" ]; then
          rm -f "$path"
          echo "  [removed] $path"
        else
          printf '%s\n' "$stripped" > "$path"
          echo "  [updated] $path (import line removed)"
        fi
      fi
      ;;
    rule-file)
      tool="$a"; path="$b"; status="$c"; backup="$d"
      if [ "$status" = "preexisting" ]; then
        echo "  [skip] $path was already present before install - leaving it alone"
        continue
      fi
      if [ -e "$path" ]; then rm -f "$path"; fi
      if [ -n "$backup" ] && [ -e "$backup" ]; then
        mv "$backup" "$path"
        echo "  [restored] $path from backup"
      else
        echo "  [removed] $path"
      fi
      ;;
  esac
done < <(reverse_lines "$STATE_FILE")

rm -f "$STATE_FILE"
echo
echo "Uninstall complete. $STATE_FILE removed."
