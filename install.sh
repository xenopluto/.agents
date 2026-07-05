#!/usr/bin/env bash
# Links this .agents repo into Claude Code, Codex CLI, and Gemini CLI so all
# three read the same AGENTS.md and skills/*. Safe to re-run; every action is
# recorded in .install-state.posix.log so uninstall.sh can reverse it precisely.
#
# Symlinks are attempted first, but some environments (notably Git Bash / MSYS
# on Windows without Developer Mode) silently fall back to a plain copy inside
# `ln -s` itself instead of erroring, so every link is verified with `-L`
# afterwards and a marked fallback copy is made when the real symlink didn't
# take - the same way install.ps1 handles missing symlink privilege.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="$REPO_ROOT/.install-state.posix.log"
IMPORT_LINE='@~/.agents/AGENTS.md'
MARKER='<!-- managed-by: .agents install -->'
SKILL_MARKER='.agents-managed'

: > "$STATE_FILE.tmp"
log_action() { printf '%s\n' "$1" >> "$STATE_FILE.tmp"; }

expected_home="$HOME/.agents"
if [ "$REPO_ROOT" != "$expected_home" ]; then
  echo "warning: repo is at $REPO_ROOT, not $expected_home - Codex CLI and Gemini CLI only auto-discover ~/.agents/skills from that exact path" >&2
fi

# Scan: report what already exists in ~/.claude, ~/.codex, ~/.gemini, ~/.agents
# before touching anything, and print a diff for any rule file that already
# exists with content that differs from this repo's AGENTS.md.
echo "== Scan: existing installs =="
source_agents_md="$REPO_ROOT/AGENTS.md"

claude_md_path="$HOME/.claude/CLAUDE.md"
if [ -f "$claude_md_path" ]; then
  if grep -qF "$IMPORT_LINE" "$claude_md_path"; then
    echo "  [found] $claude_md_path (import already present: true)"
  else
    echo "  [found] $claude_md_path (import already present: false)"
  fi
else
  echo "  [none] $claude_md_path - will be created"
fi

claude_skills_path="$HOME/.claude/skills"
if [ -d "$claude_skills_path" ]; then
  entries="$(ls -A "$claude_skills_path" 2>/dev/null | tr '\n' ',' | sed 's/,$//')"
  echo "  [found] $claude_skills_path (entries: $entries)"
else
  echo "  [none] $claude_skills_path - will be created"
fi

show_rule_file_scan() {
  tool="$1"
  target_file="$2"

  if [ ! -e "$target_file" ]; then
    echo "  [none] $target_file - will be created"
    return
  fi
  if [ -L "$target_file" ] && [ "$(readlink "$target_file")" = "$source_agents_md" ]; then
    echo "  [ok] $target_file - already linked to this repo"
    return
  fi
  first_line="$(head -n1 "$target_file" || true)"
  if [ "$first_line" = "$MARKER" ]; then
    echo "  [ok] $target_file - already a managed copy from this repo"
    return
  fi

  if diff -q "$target_file" "$source_agents_md" >/dev/null 2>&1; then
    echo "  [found] $target_file - foreign file, but content is already identical; will be backed up and switched to a live link"
  else
    echo "  [CONFLICT] $target_file already exists with DIFFERENT content than AGENTS.md. It will be backed up to *.bak-<timestamp> before being replaced. Diff (- existing / + repo AGENTS.md):" >&2
    diff -u "$target_file" "$source_agents_md" | sed 's/^/    /' || true
  fi
}

show_rule_file_scan "codex" "$HOME/.codex/AGENTS.md"
show_rule_file_scan "gemini" "$HOME/.gemini/GEMINI.md"

echo

echo "== Claude Code: skills =="
mkdir -p "$HOME/.claude/skills"
for skill_dir in "$REPO_ROOT"/skills/*/; do
  name="$(basename "$skill_dir")"
  target="${skill_dir%/}"
  link="$HOME/.claude/skills/$name"

  if [ -L "$link" ]; then
    if [ "$(readlink "$link")" = "$target" ]; then
      echo "  [ok] $link already linked"
      log_action "claude-skill-link|$link|created"
    else
      echo "  [skip] $link points elsewhere - leaving it alone" >&2
    fi
    continue
  elif [ -e "$link" ]; then
    if [ -f "$link/$SKILL_MARKER" ]; then
      rm -rf "$link"
    else
      echo "  [skip] $link already exists and is not a symlink - leaving it alone" >&2
      continue
    fi
  fi

  ln -s "$target" "$link" 2>/dev/null || true
  if [ -L "$link" ]; then
    echo "  [linked] $link -> $target"
  else
    rm -rf "$link"
    cp -r "$target" "$link"
    touch "$link/$SKILL_MARKER"
    echo "  [copied] $link (symlinks unavailable here - re-run install.sh after editing skills/$name to refresh)" >&2
  fi
  log_action "claude-skill-link|$link|created"
done

echo
echo "== Claude Code: rules (CLAUDE.md imports AGENTS.md) =="
mkdir -p "$HOME/.claude"
claude_md="$HOME/.claude/CLAUDE.md"
if [ ! -f "$claude_md" ]; then
  printf '%s\n' "$IMPORT_LINE" > "$claude_md"
  echo "  [created] $claude_md"
  log_action "claude-md-import|$claude_md|createdFile"
elif grep -qF "$IMPORT_LINE" "$claude_md"; then
  # Was this our doing on a previous install run, or did the user already have
  # this line? Check the last manifest (if any) before we overwrite it, so
  # re-running install.sh doesn't make uninstall.sh forget it owns this line.
  prev_status=""
  if [ -f "$STATE_FILE" ]; then
    prev_status="$(awk -F'|' -v p="$claude_md" '$1=="claude-md-import" && $2==p {s=$3} END{print s}' "$STATE_FILE")"
  fi
  if [ -n "$prev_status" ] && [ "$prev_status" != "preexisting" ]; then
    echo "  [ok] $claude_md already imports AGENTS.md"
    log_action "claude-md-import|$claude_md|created"
  else
    echo "  [ok] $claude_md already imports AGENTS.md (present before install, not managed)"
    log_action "claude-md-import|$claude_md|preexisting"
  fi
else
  tmp="$(mktemp)"
  { printf '%s\n\n' "$IMPORT_LINE"; cat "$claude_md"; } > "$tmp"
  mv "$tmp" "$claude_md"
  echo "  [updated] $claude_md (added import line)"
  log_action "claude-md-import|$claude_md|lineAdded"
fi

sync_rule_file() {
  tool="$1"
  target_file="$2"
  source_file="$REPO_ROOT/AGENTS.md"
  mkdir -p "$(dirname "$target_file")"
  backup=""

  if [ -L "$target_file" ]; then
    if [ "$(readlink "$target_file")" = "$source_file" ]; then
      echo "  [ok] $target_file already linked"
      log_action "rule-file|$tool|$target_file|created|"
      return
    fi
    rm -f "$target_file"
  elif [ -e "$target_file" ]; then
    first_line="$(head -n1 "$target_file" || true)"
    if [ "$first_line" = "$MARKER" ]; then
      rm -f "$target_file"
    else
      backup="$target_file.bak-$(date +%Y%m%d%H%M%S)"
      mv "$target_file" "$backup"
      echo "  [backup] existing $target_file -> $backup" >&2
    fi
  fi

  ln -s "$source_file" "$target_file" 2>/dev/null || true
  if [ -L "$target_file" ]; then
    echo "  [linked] $target_file -> $source_file"
  else
    rm -f "$target_file"
    { printf '%s\n' "$MARKER"; cat "$source_file"; } > "$target_file"
    echo "  [copied] $target_file (symlinks unavailable here - re-run install.sh after editing AGENTS.md to refresh)" >&2
  fi
  log_action "rule-file|$tool|$target_file|created|$backup"
}

echo
echo "== Codex CLI: rules (~/.codex/AGENTS.md) =="
sync_rule_file "codex" "$HOME/.codex/AGENTS.md"

echo
echo "== Gemini CLI: rules (~/.gemini/GEMINI.md) =="
sync_rule_file "gemini" "$HOME/.gemini/GEMINI.md"

echo
echo "== Codex CLI / Gemini CLI: skills =="
echo "  [ok] no action needed - both read $REPO_ROOT/skills natively when the repo lives at ~/.agents"

mv "$STATE_FILE.tmp" "$STATE_FILE"
echo
echo "Done. State recorded at $STATE_FILE"
