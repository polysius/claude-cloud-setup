#!/usr/bin/env bash
# SessionStart hook of the axi plugin: make sure cloud sessions have the
# gh-axi and chrome-devtools-axi CLIs that local machines get from
# agent-toolkit, then print each tool's status the way the local user-level
# hooks do. install.sh normally installs both while the cloud environment is
# set up; this hook covers an install that failed or was skipped.
#
# Local sessions already have both tools and their own hooks, so this script
# only runs where Claude Code sets CLAUDE_CODE_REMOTE=true (cloud sessions).

if [ "$CLAUDE_CODE_REMOTE" != "true" ]; then
  exit 0
fi

AXI_TOOLS="gh-axi chrome-devtools-axi"

# Used only when the default global npm prefix is not writable.
USER_PREFIX="$HOME/.npm-global"

all_tools_installed() {
  for tool in $AXI_TOOLS; do
    command -v "$tool" >/dev/null 2>&1 || return 1
  done
}

# Keep an export line for the rest of the session through CLAUDE_ENV_FILE.
# Safe to repeat: each line is written once.
persist_export() {
  local export_line="$1"
  [ -n "$CLAUDE_ENV_FILE" ] || return 0
  grep -qxF "$export_line" "$CLAUDE_ENV_FILE" 2>/dev/null || echo "$export_line" >> "$CLAUDE_ENV_FILE"
}

# Put the home-folder prefix on PATH for this script and the session.
use_user_prefix() {
  export PATH="$USER_PREFIX/bin:$PATH"
  persist_export "export PATH=\"$USER_PREFIX/bin:\$PATH\""
}

# chrome-devtools-axi ignores CHROME_PATH and looks for Chrome at the default
# install path, which the cloud image does not use. Chrome also refuses to
# start as root without --no-sandbox. An environment variable that is already
# set wins.
configure_chrome() {
  if [ -z "$CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH" ] && [ -n "$CHROME_PATH" ]; then
    export CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH="$CHROME_PATH"
    persist_export "export CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH=\"$CHROME_PATH\""
  fi
  if [ -z "$CHROME_DEVTOOLS_AXI_CHROME_ARGS" ] && [ "$(id -u)" = "0" ]; then
    export CHROME_DEVTOOLS_AXI_CHROME_ARGS="--no-sandbox"
    persist_export "export CHROME_DEVTOOLS_AXI_CHROME_ARGS=\"--no-sandbox\""
  fi
}

configure_chrome

install_tools() {
  if npm install -g $AXI_TOOLS >/dev/null 2>&1 && all_tools_installed; then
    return 0
  fi
  npm install -g --prefix "$USER_PREFIX" $AXI_TOOLS >/dev/null 2>&1 || return 1
  use_user_prefix
  all_tools_installed
}

# The hook runs again on resume, clear and compact. Reuse an earlier
# home-folder install instead of installing a second time.
if [ -d "$USER_PREFIX/bin" ]; then
  use_user_prefix
fi

if ! all_tools_installed; then
  if ! install_tools; then
    echo "axi tools: install failed, so this session has no gh-axi or chrome-devtools-axi. Use gh, git and the session's own tools."
    exit 0
  fi
fi

# Same output the local hooks print. A failure here (for example a gh call
# the cloud proxy rejects) must not stop the session.
for tool in $AXI_TOOLS; do
  "$tool" 2>&1 | head -n 40 || true
done
exit 0
