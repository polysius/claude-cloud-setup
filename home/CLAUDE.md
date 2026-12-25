<!-- installed by claude-cloud-setup -->
# Agent rules

These are the owner's global agent rules. The claude-cloud-setup repository installs them as `~/.claude/CLAUDE.md` in cloud sessions, so those sessions follow them too. A repository's own CLAUDE.md adds to them.

## Agent toolkit rules

### GitHub: `gh-axi`
- Use `gh-axi` instead of plain `gh` for all GitHub work: repos, PRs, issues, releases, workflows, API calls.
- Run `gh-axi --help` (or `gh-axi <command> --help`) for usage. `gh-axi` with no arguments shows a dashboard.
- In cloud sessions the setup script installs it, and the `axi` plugin installs it at session start if it is missing. If it is still missing or a command fails, use the session's own GitHub tools or `gh api` instead and say so. The cloud proxy rejects `gh` subcommands that use GraphQL, such as `gh pr` and `gh issue`.

### Browser automation: `chrome-devtools-axi`
- Use `chrome-devtools-axi` for browser automation: opening pages, snapshots, screenshots, clicking, filling forms, console and network inspection, Lighthouse and performance traces.
- Typical flow: `chrome-devtools-axi open <url>`, then `snapshot`, then `click @<uid>` / `fill @<uid> <text>`.
- It is installed the same way in cloud sessions, where the image ships Chrome for Testing at `CHROME_PATH`. chrome-devtools-axi does not read `CHROME_PATH`, and Chrome will not start as root without `--no-sandbox`. Chrome also starts without the proxy variables. If it cannot start Chrome or load pages, run it with `CHROME_DEVTOOLS_AXI_EXECUTABLE_PATH="$CHROME_PATH"` and `CHROME_DEVTOOLS_AXI_CHROME_ARGS="--no-sandbox --proxy-server=$HTTPS_PROXY"`. If it still fails, say so and go on without it.

### Continuous / long-running work: `gnhf`
- Use `gnhf` for continuous, iterative or long-running agent work (for example, overnight tasks). It is installed on the owner's machine only, not in cloud sessions.
- Example: `gnhf --agent claude --max-run-time 2h --worktree "<objective>"`.
- Always set a bound: `--max-iterations`, `--max-tokens`, `--max-run-time` or `--stop-when`.

### Writing code: readability first
- Readable code comes before everything else: before cleverness, brevity and micro-optimization.
- Follow the established best practices and conventions of the language, framework and project.
- Write relatable code that a new teammate can follow on first read: clear names, small focused functions, plain control flow, and comments that explain why rather than what.

### Pull request descriptions
- Describe what changed and why, in plain language.
- Do not include an "Intent" section.
- Do not include a "Generated with Claude Code" line or any other note that an AI or LLM wrote the change or the description.
- Do not use emoji.
- Use few or no adverbs.
- Do not use dashes as punctuation. Prefer short paragraphs to long dash bullet lists.
- Do not end with a pipeline or validation report section.

## Model team: Sonnet builds, Opus advises and checks, Haiku searches

Where the session offers the advisor tool, consult the advisor before you commit to an approach, when the same error comes back twice, and before you say a task is done. Run the `checker` agent before you call any task done. Send search and docs lookup to the `Explore` agent. If a subagent must write code, give it model sonnet, never haiku. For a small task that fits in this session, skip subagents and do it yourself.

## pstack

pstack is installed as the `pstack` plugin, as on the owner's machine, so its commands keep the `pstack:` prefix, such as `/pstack:reframe`. Its per-role model choices are in `~/.claude/rules/pstack-models.md`. pstack calls `/deslop` before commits; it is installed as a user skill.

A repository can carry its own copy of pstack in `.claude/` and turn this plugin off. There, the repository's CLAUDE.md wins over this section.
