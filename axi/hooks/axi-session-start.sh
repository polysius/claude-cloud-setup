#!/usr/bin/env bash
# SessionStart hook of the axi plugin: make sure cloud sessions have the
# gh-axi and chrome-devtools-axi CLIs that local machines get from
# agent-toolkit, then print each tool's status the way the local user-level
# hooks do. install.sh normally installs them while the cloud environment is
# set up; this hook covers an install that failed or was skipped.
#
# Local sessions already have both tools and their own hooks, so this script
# only runs where Claude Code sets CLAUDE_CODE_REMOTE=true (cloud sessions).

if [ "$CLAUDE_CODE_REMOTE" != "true" ]; then
  exit 0
fi

# The tools whose status the local hooks print.
AXI_TOOLS="gh-axi chrome-devtools-axi"

# chrome-devtools-axi starts chrome-devtools-mcp with a reduced environment
# that has no proxy settings, so it cannot download it with npx in a cloud
# session. A global install puts it on PATH, where chrome-devtools-axi looks
# first.
NPM_PACKAGES="gh-axi chrome-devtools-axi chrome-devtools-mcp"

# Used only when the default global npm prefix is not writable.
USER_PREFIX="$HOME/.npm-global"

all_tools_installed() {
  for tool in $NPM_PACKAGES; do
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
# install path, which the cloud image does not use. Chrome refuses to start as
# root without --no-sandbox. It also starts without the session's proxy
# variables, so it gets the proxy as a flag. Values already set are kept.
configure_chrome() {
  if [ -z "$CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH" ] && [ -n "$CHROME_PATH" ]; then
    export CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH="$CHROME_PATH"
    persist_export "export CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH=\"$CHROME_PATH\""
  fi

  local args="$CHROME_DEVTOOLS_AXI_CHROME_ARGS"
  local proxy="${HTTPS_PROXY:-$https_proxy}"
  if [ "$(id -u)" = "0" ] && [[ "$args" != *--no-sandbox* ]]; then
    args="$args --no-sandbox"
  fi
  if [ -n "$proxy" ] && [[ "$args" != *--proxy-server* ]]; then
    args="$args --proxy-server=$proxy"
  fi
  args="${args# }"
  if [ "$args" != "$CHROME_DEVTOOLS_AXI_CHROME_ARGS" ]; then
    export CHROME_DEVTOOLS_AXI_CHROME_ARGS="$args"
    persist_export "export CHROME_DEVTOOLS_AXI_CHROME_ARGS=\"$args\""
  fi
}

configure_chrome

install_tools() {
  if npm install -g $NPM_PACKAGES >/dev/null 2>&1 && all_tools_installed; then
    return 0
  fi
  npm install -g --prefix "$USER_PREFIX" $NPM_PACKAGES >/dev/null 2>&1 || return 1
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
    echo "axi tools: install failed, so this session may lack gh-axi or chrome-devtools-axi. Use gh, git and the session's own tools."
    exit 0
  fi
fi

# Same output the local hooks print. A failure here (for example a gh call
# the cloud proxy rejects) must not stop the session.
for tool in $AXI_TOOLS; do
  "$tool" 2>&1 | head -n 40 || true
done
exit 0
