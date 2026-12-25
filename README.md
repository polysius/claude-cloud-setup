# claude-cloud-setup

My Claude Code setup for cloud sessions at claude.ai/code. A cloud environment's setup script downloads this repository and runs `install.sh` before Claude Code starts, so every new session in that environment has the same tools as my machine, whatever repository it opens.

## What a session gets

`install.sh` puts these into the session machine's `~/.claude` folder:

- `CLAUDE.md`: my global agent rules, with notes for the cloud (`home/CLAUDE.md`).
- The `checker` and `Explore` agents (`home/agents/`).
- The pstack model rule, `rules/pstack-models.md` (`home/rules/`).
- The `deslop` skill (`home/skills/deslop/`), which pstack calls before commits. It comes from Cursor's cursor-team-kit, MIT licensed.
- The `pstack` plugin (`pstack/`), a copy of pstack from [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack) with my local changes, MIT licensed. Commands keep the `pstack:` prefix, such as `/pstack:reframe`.
- The `axi` plugin (`axi/`). Its SessionStart hook installs the tools below if they are missing, sets the Chrome variables below, and prints the status of `gh-axi` and `chrome-devtools-axi`, as my local hooks do.

It also installs `gh-axi`, `chrome-devtools-axi` and `chrome-devtools-mcp` with `npm install -g`. chrome-devtools-axi starts chrome-devtools-mcp without the session's proxy settings, so it could not download it at run time.

Both plugins come from this repository's marketplace, `pstack-local`. It has the same name as my local marketplace, so pstack is `pstack@pstack-local` in both places, and a repository that turns that plugin off turns it off in the cloud too. On my machine axi is a pair of hooks in my settings, not a plugin. When a plugin cannot be installed with the `claude` CLI during setup, `install.sh` copies it into `~/.claude/skills/` instead, where it loads as `pstack@skills-dir` or `axi@skills-dir`. A repository then has to turn off `pstack@skills-dir` as well.

Not carried over: the default and advisor model settings, gnhf, the BuildPartner plugin, and my other personal skills (domain-modeling, find-skills, grilling and the grill skills, rederive, reverse-engineer-anything, socratic-tutor, teach-loop, unslop).

## Setting up an environment

At claude.ai/code, open the environment selector under the message box and click the settings icon on the environment you start sessions in, such as Default. Editing that one means every new session gets this setup. If you add a new environment instead, pick it in the selector; the desktop, mobile and web apps start sessions in the environment the selector shows, and `/remote-env` in a terminal sets it for `claude --cloud`.

1. **Setup script**: paste this.

   ```bash
   #!/bin/bash
   # claude-cloud-setup, setup script v1. Change this line to rebuild the saved environment.
   dir=/opt/claude-cloud-setup
   repo=polysius/claude-cloud-setup
   rm -rf "$dir"
   if ! GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 "https://github.com/$repo.git" "$dir"; then
     # Extract only a complete download, so a cut-off one installs nothing.
     bundle=/tmp/claude-cloud-setup.tar.gz
     mkdir -p "$dir"
     curl -fsSL -o "$bundle" "https://raw.githubusercontent.com/$repo/bundle/claude-cloud-setup.tar.gz" &&
       tar -xzf "$bundle" -C "$dir" ||
       rm -rf "$dir"
   fi
   if [ -f "$dir/install.sh" ]; then
     bash "$dir/install.sh" || true
   else
     echo "claude-cloud-setup: download FAILED, so nothing was installed"
   fi
   true
   ```

2. **Environment variables**: add these two lines. chrome-devtools-axi does not read the image's `CHROME_PATH`, and Chrome will not start as root without `--no-sandbox`. The axi hook sets the same values, but these work even if the hook does not run. The hook also adds `--proxy-server` with the session's `HTTPS_PROXY`, because Chrome starts without the proxy variables.

   ```
   CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH=/usr/bin/google-chrome
   CHROME_DEVTOOLS_AXI_CHROME_ARGS=--no-sandbox
   ```

3. **Network access**: the default Limited level with Allow package managers checked reaches GitHub and the npm registry, which is all this needs.

You can also ask Claude in a cloud session that uses the environment to make these changes: it proposes them on a card that you accept.

The script tries `git clone` first. The cloud's GitHub proxy can refuse that for a repository the session did not attach, so it falls back to a tarball of `main` that a GitHub Action publishes on the `bundle` branch after every push, fetched from raw.githubusercontent.com. The clone has to stay where it is: the plugins load from `/opt/claude-cloud-setup`, not from a copy.

Each step of `install.sh` prints `done` or `FAILED` in the setup log. A failed step never stops the session from starting; the session starts without that piece.

## When changes arrive

Anthropic saves the machine after the setup script and reuses that saved copy for new sessions. It rebuilds it when the setup script changes, when the allowed hosts change, or after about two days. A push to this repository therefore reaches new sessions after the next rebuild, and a failed setup can stay saved for up to two days too. To rebuild sooner, change the version line in the setup script. Wait until the Publish bundle run for your push has finished, plus about five minutes for raw.githubusercontent.com's cache, or a rebuild that falls back to the bundle can save the previous version.

## Checking a new session

The cloud docs confirm that a `~/.claude/CLAUDE.md` written by a setup script loads. They do not say whether plugins, agents, skills and plugin hooks installed during setup load too, so check the first session:

- Run `/context` and look for `/root/.claude/CLAUDE.md` under memory files.
- Run `/pstack:reframe` with any short description.
- Ask Claude to run `claude plugin list`, `ls ~/.claude/agents ~/.claude/skills` and `chrome-devtools-axi open https://registry.npmjs.org/gh-axi`. Under Limited access other sites may be blocked, so use a host on the allowlist.

Not tested anywhere: a cloud proxy that needs a login or replaces TLS certificates. Chrome takes no login in `--proxy-server` and needs to trust such a certificate. If `localhost` pages open but outside pages do not, the proxy is the cause.

Expect little from `gh-axi` there: the proxy rejects its pull request, issue and dashboard commands because they use GraphQL, and REST calls work only for repositories attached to the session.

If the plugins do not load, the documented way to get plugins into cloud sessions is to add this repository as a marketplace at claude.ai/customize/plugins. Synced plugins also load in terminal sessions signed in to claude.ai, so turn off the local `pstack@pstack-local` first or pstack loads twice there.

## Tests

`.github/workflows/test.yml` runs `install.sh` as root on Ubuntu 24.04, the release cloud sessions use, with and without the `claude` CLI. It checks that both plugins load, then runs the axi hook the way a cloud session would and opens a page in Chrome.

## Updating pstack

pstack here is a copy of `~/.claude/local-marketplaces/pstack-local/pstack` from my machine, with two changes to `pstack/docs/harness/claude-code.md`: the user `Explore` agent has no Bash, and a note on cloud sessions. After changing the local copy, copy it over again, keep those two edits, and push.

Do not run `install.sh` on my machine. It would point the local `pstack-local` marketplace at this folder. To try it, set `CLAUDE_CONFIG_DIR`, `HOME` and `npm_config_prefix` to scratch folders first.
