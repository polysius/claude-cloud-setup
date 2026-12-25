#!/usr/bin/env bash
# Install the owner's Claude Code setup into this machine's user folder:
#   - the global agent rules (CLAUDE.md), the checker and Explore agents, and
#     the pstack model rule
#   - the pstack and axi plugins from this repository's marketplace
#   - the gh-axi and chrome-devtools-axi CLIs
#
# A cloud environment's setup script runs this before Claude Code starts (see
# README.md). Each step runs on its own, so one failure does not stop the
# others, and the script always exits 0 so it never keeps a session from
# starting.
#
# Do not run it on the owner's machine without a scratch CLAUDE_CONFIG_DIR:
# it would point the local pstack-local marketplace at this copy.

set -u

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
MARKETPLACE="pstack-local"
PLUGINS="pstack axi"
AXI_TOOLS="gh-axi chrome-devtools-axi"

# First line of the CLAUDE.md this repository ships. A CLAUDE.md without it
# was written by someone else and is left alone.
CLAUDE_MD_MARKER="<!-- installed by claude-cloud-setup -->"

say() {
  echo "claude-cloud-setup: $*"
}

install_claude_md() {
  local target="$CLAUDE_DIR/CLAUDE.md"
  if [ -f "$target" ] && ! head -n 1 "$target" | grep -qxF "$CLAUDE_MD_MARKER"; then
    say "kept the existing $target, which this setup did not write"
    return 0
  fi
  cp "$REPO_DIR/home/CLAUDE.md" "$target"
}

install_home_files() {
  mkdir -p "$CLAUDE_DIR/agents" "$CLAUDE_DIR/rules" &&
    cp "$REPO_DIR"/home/agents/*.md "$CLAUDE_DIR/agents/" &&
    cp "$REPO_DIR"/home/rules/*.md "$CLAUDE_DIR/rules/" &&
    install_claude_md
}

# The documented route: add this repository as a marketplace and install the
# plugins from it, so they load as pstack@pstack-local and axi@pstack-local,
# the same names as on the owner's machine.
install_plugins_with_cli() {
  claude plugin marketplace add "$REPO_DIR" --scope user ||
    claude plugin marketplace update "$MARKETPLACE" ||
    return 1
  local plugin
  for plugin in $PLUGINS; do
    claude plugin install "$plugin@$MARKETPLACE" --scope user || return 1
  done
}

# Without the claude CLI, copy each plugin into the user skills folder, where
# Claude Code loads a folder with a plugin manifest as <name>@skills-dir.
copy_plugins_to_skills_dir() {
  mkdir -p "$CLAUDE_DIR/skills" || return 1
  local plugin
  for plugin in $PLUGINS; do
    rm -rf "${CLAUDE_DIR:?}/skills/$plugin"
    cp -R "$REPO_DIR/$plugin" "$CLAUDE_DIR/skills/$plugin" || return 1
  done
}

# Only one route ever runs, so a plugin never loads twice.
install_plugins() {
  if command -v claude >/dev/null 2>&1; then
    install_plugins_with_cli
  else
    say "the claude CLI is not on PATH, so the plugins go into $CLAUDE_DIR/skills/"
    copy_plugins_to_skills_dir
  fi
}

install_axi_tools() {
  # shellcheck disable=SC2086 # AXI_TOOLS is a list of package names
  npm install -g --no-fund --no-audit --loglevel=error $AXI_TOOLS
}

run_step() {
  local name="$1"
  shift
  if "$@"; then
    say "$name: done"
  else
    say "$name: FAILED, the other steps still ran"
  fi
}

run_step "agent rules, agents and model rule" install_home_files
run_step "pstack and axi plugins" install_plugins
run_step "gh-axi and chrome-devtools-axi" install_axi_tools
exit 0
