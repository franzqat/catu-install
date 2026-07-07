#!/bin/sh
# ==============================================================================
# Script Name: install.sh
# Usage:       curl -fsSL https://catu.dev/install.sh | sh
# Source:      https://catu.dev — contact: help@catu.dev
# ==============================================================================

set -eu

SKILL_URL="${CATU_SKILL_URL:-https://catu.dev/skill.md}"
MARK_START='<!-- >>> catu block'
MARK_END='<!-- <<< catu block'

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM
BLOCK_FILE="$TMP_DIR/block.md"
SKILL_FILE="$TMP_DIR/skill.md"
INSTALLED=""

log()  { printf '%s\n' "catu-install: $*"; }
fail() { printf '%s\n' "catu-install: ERROR: $*" >&2; exit 1; }

# ------------------------------------------------------------------------------
# 1. Fetch skill.md and extract the managed block (single source of truth).
#    Validation is strict: a broken marker upstream must fail loudly here,
#    never install a truncated or empty block.
# ------------------------------------------------------------------------------
command -v curl >/dev/null 2>&1 || fail "curl is required"

curl -fsSL "$SKILL_URL" -o "$SKILL_FILE" || fail "cannot fetch $SKILL_URL"

awk -v s="$MARK_START" -v e="$MARK_END" '
  index($0, s) { f = 1 }
  f            { print }
  index($0, e) { exit }
' "$SKILL_FILE" > "$BLOCK_FILE"

grep -q "$MARK_START" "$BLOCK_FILE" || fail "start marker not found in $SKILL_URL"
grep -q "$MARK_END"   "$BLOCK_FILE" || fail "end marker not found in $SKILL_URL"
[ "$(wc -l < "$BLOCK_FILE")" -ge 8 ] || fail "extracted block is suspiciously short, aborting"

# ------------------------------------------------------------------------------
# 2. Append the block to a markdown memory file, or replace it in place if the
#    markers are already present. Only the managed section is ever touched.
# ------------------------------------------------------------------------------
install_block() {
  target="$1"
  mkdir -p "$(dirname "$target")"
  if [ -f "$target" ] && grep -q "$MARK_START" "$target"; then
    awk -v s="$MARK_START" -v e="$MARK_END" -v bf="$BLOCK_FILE" '
      index($0, s) { skip = 1
                     while ((getline line < bf) > 0) print line
                     close(bf)
                     next }
      index($0, e) { skip = 0; next }
      skip != 1    { print }
    ' "$target" > "$target.catu.tmp" && mv "$target.catu.tmp" "$target"
    log "updated block in $target"
  else
    {
      if [ -f "$target" ] && [ -s "$target" ]; then printf '\n'; fi
      cat "$BLOCK_FILE"
      printf '\n'
    } >> "$target"
    log "installed block in $target"
  fi
  INSTALLED="$INSTALLED $target"
}

# --- Claude Code: global memory, loaded at every session ---------------------
if [ -d "$HOME/.claude" ]; then
  install_block "$HOME/.claude/CLAUDE.md"
fi

# --- Codex CLI: global AGENTS.md ----------------------------------------------
if [ -d "$HOME/.codex" ]; then
  install_block "$HOME/.codex/AGENTS.md"
fi

# --- Cursor: global rule, fully managed file, alwaysApply so the commit
# --- discipline fires in tasks that never mention catu ------------------------
if [ -d "$HOME/.cursor" ]; then
  MDC="$HOME/.cursor/rules/catu.mdc"
  mkdir -p "$HOME/.cursor/rules"
  {
    printf -- '---\n'
    printf 'description: catu.dev persistent agent memory, session recovery and commit discipline\n'
    printf 'alwaysApply: true\n'
    printf -- '---\n'
    cat "$BLOCK_FILE"
    printf '\n'
  } > "$MDC"
  log "wrote $MDC (alwaysApply: true)"
  INSTALLED="$INSTALLED $MDC"
fi

# --- Aider: conventions file plus a read: entry in the global config ----------
if command -v aider >/dev/null 2>&1 || [ -f "$HOME/.aider.conf.yml" ]; then
  CONV="$HOME/.catu/CONVENTIONS.md"
  mkdir -p "$HOME/.catu"
  cp "$BLOCK_FILE" "$CONV"
  log "wrote $CONV"
  INSTALLED="$INSTALLED $CONV"
  CONF="$HOME/.aider.conf.yml"
  if [ ! -f "$CONF" ]; then
    printf 'read: %s\n' "$CONV" > "$CONF"
    log "created $CONF with a read: entry"
  elif ! grep -q 'CONVENTIONS.md' "$CONF"; then
    # Editing user YAML from a script is fragile, ask for one manual line instead.
    log "ACTION NEEDED: add this line to $CONF (edit with: vim $CONF):"
    log "  read: $CONV"
  fi
fi

# ------------------------------------------------------------------------------
# 3. Report. If nothing was detected, print the block so it can be placed by
#    hand into whatever memory file the harness loads at session start.
# ------------------------------------------------------------------------------
if [ -z "$INSTALLED" ]; then
  log "no supported harness detected (~/.claude, ~/.codex, ~/.cursor, aider)"
  log "add the block below to the memory file your agent loads at every session:"
  echo
  cat "$BLOCK_FILE"
  exit 0
fi

log "done. Installed or updated:$INSTALLED"
log "safe to re-run any time, it refreshes only its own marked block."
