#!/usr/bin/env bash
# Install the owner's Claude Code setup into this machine's user folder:
#   - the global agent rules (CLAUDE.md), the checker and Explore agents, the
#     pstack model rule and the deslop skill
#   - the pstack and axi plugins from this repository's marketplace
#   - the gh-axi and chrome-devtools-axi CLIs, and chrome-devtools-mcp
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
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-${HOME:-/root}/.claude}"
MARKETPLACE="pstack-local"
PLUGINS="pstack axi"
# chrome-devtools-axi starts chrome-devtools-mcp without the proxy settings,
# so it could not download it with npx in a cloud session. Installed
# globally, it is on PATH, where chrome-devtools-axi looks first.
NPM_PACKAGES="gh-axi chrome-devtools-axi chrome-devtools-mcp"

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
  mkdir -p "$CLAUDE_DIR/agents" "$CLAUDE_DIR/rules" "$CLAUDE_DIR/skills" &&
    cp "$REPO_DIR"/home/agents/*.md "$CLAUDE_DIR/agents/" &&
    cp "$REPO_DIR"/home/rules/*.md "$CLAUDE_DIR/rules/" &&
    cp -R "$REPO_DIR"/home/skills/. "$CLAUDE_DIR/skills/" &&
    install_claude_md
}

# The documented route: add this repository as a marketplace, so plugins
# installed from it load as <name>@pstack-local.
add_marketplace() {
  command -v claude >/dev/null 2>&1 || return 1
  claude plugin marketplace add "$REPO_DIR" --scope user ||
    claude plugin marketplace update "$MARKETPLACE"
}

# The fallback: Claude Code loads a folder in the user skills folder that has a
# plugin manifest as <name>@skills-dir.
copy_plugin_to_skills_dir() {
  local plugin="$1"
  mkdir -p "$CLAUDE_DIR/skills" &&
    rm -rf "${CLAUDE_DIR:?}/skills/$plugin" &&
    cp -R "$REPO_DIR/$plugin" "$CLAUDE_DIR/skills/$plugin"
}

# Each plugin is installed one way only, so it never loads twice.
install_plugins() {
  local can_use_cli=false
  if add_marketplace; then
    can_use_cli=true
  else
    say "no claude CLI or marketplace, so the plugins go into $CLAUDE_DIR/skills/"
  fi

  local plugin
  local all_installed=true
  for plugin in $PLUGINS; do
    if [ "$can_use_cli" = true ] && claude plugin install "$plugin@$MARKETPLACE" --scope user; then
      continue
    fi
    if [ "$can_use_cli" = true ]; then
      say "claude plugin install $plugin failed, so it goes into $CLAUDE_DIR/skills/"
    fi
    copy_plugin_to_skills_dir "$plugin" || all_installed=false
  done
  [ "$all_installed" = true ]
}

install_npm_packages() {
  # shellcheck disable=SC2086 # NPM_PACKAGES is a list of package names
  npm install -g --no-fund --no-audit --loglevel=error $NPM_PACKAGES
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

run_step "agent rules, agents, model rule and deslop" install_home_files
run_step "pstack and axi plugins" install_plugins
run_step "gh-axi, chrome-devtools-axi and chrome-devtools-mcp" install_npm_packages
exit 0
