# Remote chat (optional)
Talk to Claude Code from Discord when away from the terminal. One bot for the machine; each project gets its own session and Discord channel. Per machine, not per project: `--chat on` runs it, or `packages/remote-chat/setup.sh` from a clone (new machine, container rebuild, config change).

**Once per machine** (setup prints each step):
1. Discord Developer Portal: New Application → Bot → Reset Token; turn on Message Content Intent. Why: the bot can't read message text without it.
2. Make a private server (just you), invite the bot with this link (fill the app id from General Information): `https://discord.com/oauth2/authorize?client_id=<app id>&scope=bot&permissions=101456`. Why: Manage Channels lets it create one channel per project; a shared server lets it DM you.
3. `packages/remote-chat/setup.sh`: installs `bun`, `tmux`, the plugin, `claude-chat`; asks for the token (hidden).
4. `claude-chat --dm`, DM the bot (a direct message, not a server channel), `/discord:access pair <code>`, then `/discord:access policy allowlist`. Why: only your account can reach it.

**Per project:** nothing to set up.
```bash
claude-chat [dir]        # session chat-<project> in dir; creates #<project> on first run; attaches if running
claude-chat --dm         # general DM session
claude-chat --list       # running chat sessions
claude-chat --stop [dir] # stop one (--stop --dm for the DM session)
packages/remote-chat/setup.sh --check # report machine state; exit 1 if something is missing
```
- Routing: each project session gets its own plugin state (`~/.claude/channels/discord-<project>/`) that opts in only its channel and your user id, DMs off. Why: all sessions share one bot; each answers only its channel, so no double replies.
- Name = git top-level dir name, lowercased. A second dir with the same name is refused while the first runs.
- Ctrl+B then D detaches; the session keeps running. Each session ≈ 300 MB: run only the projects in use.
- Tokens: `~/.claude/channels/discord/.env` (mode 600), linked into project states. Never in this repo or the chat.
- Not end-to-end encrypted: Discord can read messages. Don't send secrets, account data or trades.
- Reconfigure: copy keys from `packages/remote-chat/config.sh` to `~/.config/agentbase/machine.conf` (`CHANNELS`, `SESSION`, `BIN_DIR`, `DISCORD_GUILD_ID`, `DISCORD_CATEGORY`), re-run `packages/remote-chat/setup.sh`.
- New chat app: one line in `packages/remote-chat/channels.tsv`. `signal` is listed without a plugin (todo until one exists). Per-project channels are Discord only.
- Survive rebuilds: mount `~/.claude` as a dev container volume, or re-run `setup.sh` and re-pair after each rebuild.
