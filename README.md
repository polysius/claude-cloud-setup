# claude-cloud-setup

My Claude Code setup for cloud sessions at claude.ai/code. A cloud environment's setup script clones this repository and runs `install.sh` before Claude Code starts, so every new session in that environment has the same tools as my machine, whatever repository it opens.

## What a session gets

`install.sh` puts these into the session machine's `~/.claude` folder:

- `CLAUDE.md`: my global agent rules, with notes for the cloud (`home/CLAUDE.md`).
- The `checker` and `Explore` agents (`home/agents/`).
- The pstack model rule, `rules/pstack-models.md` (`home/rules/`).
- The `pstack` plugin (`pstack/`), a copy of pstack from [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack) with my local changes. It is MIT licensed (`pstack/LICENSE`). Commands keep the `pstack:` prefix, such as `/pstack:reframe`.
- The `axi` plugin (`axi/`). Its SessionStart hook installs `gh-axi` and `chrome-devtools-axi` if they are missing, then prints their status, as my local hooks do.

It also installs `gh-axi` and `chrome-devtools-axi` with `npm install -g`.

Both plugins come from this repository's marketplace, `pstack-local`, which has the same name as my local one. Plugin names therefore match between my machine and the cloud: `pstack@pstack-local` and `axi@pstack-local`. When the `claude` CLI is not available during setup, `install.sh` copies the plugins into `~/.claude/skills/` instead, and they load as `pstack@skills-dir` and `axi@skills-dir`.

Not carried over: the default and advisor model settings, gnhf, and the BuildPartner plugin.

## Setting up an environment

At claude.ai/code, open the environment selector, click the settings icon on the environment you use, and paste this into Setup script:

```bash
#!/bin/bash
# claude-cloud-setup, setup script v1. Edit this line to make new sessions pick up repository changes sooner.
dir=/opt/claude-cloud-setup
rm -rf "$dir" && mkdir -p "$dir"
git clone --depth 1 https://github.com/polysius/claude-cloud-setup.git "$dir" ||
  curl -fsSL https://codeload.github.com/polysius/claude-cloud-setup/tar.gz/refs/heads/main | tar -xz --strip-components=1 -C "$dir" ||
  true
bash "$dir/install.sh" || true
```

The environment's network access must reach GitHub and the npm registry. The default Limited level with package managers allowed covers both. Start new sessions in that environment.

The clone has to stay in place: the plugins load from `/opt/claude-cloud-setup`, not from a copy.

Each step reports `done` or `FAILED` in the setup log. A failed step never stops the session from starting; it starts without that piece.

## When changes arrive

Anthropic saves the machine after the setup script and reuses that saved copy for new sessions. It rebuilds it when the setup script changes, when the allowed hosts change, or after about two days. A push to this repository therefore reaches new sessions after the next rebuild. To get it sooner, change the version line in the setup script.

## Checking a new session

The cloud docs confirm that a setup script's `~/.claude/CLAUDE.md` loads. They do not say whether plugins, agents and rules installed during setup load too, so check the first session:

- `/context` lists `/root/.claude/CLAUDE.md` under memory files.
- `/plugin` shows `pstack` and `axi` as enabled.
- `/agents` shows `checker` and `Explore`.
- `gh-axi --help` and `chrome-devtools-axi --help` run.

## Updating pstack

pstack here is a copy of `~/.claude/local-marketplaces/pstack-local/pstack` from my machine, with two changes to `pstack/docs/harness/claude-code.md`: the user `Explore` agent has no Bash, and a note on cloud sessions. After changing the local copy, copy it over again, keep those two edits, and push.

Do not run `install.sh` on my machine. It would point the local `pstack-local` marketplace at this folder. To try it, set `CLAUDE_CONFIG_DIR` and `npm_config_prefix` to scratch folders first.
