# shellcheck shell=bash
# Machine defaults for setup.sh. Override per machine in ~/.config/agentbase/machine.conf (same keys, never committed).
CHANNELS="discord"        # space-separated names from channels.tsv
SESSION="claude"          # tmux session name of the DM session (claude-chat --dm)
BIN_DIR="$HOME/.local/bin" # where the claude-chat launcher goes
DISCORD_GUILD_ID=""       # server for per-project channels; empty = the bot's only server
DISCORD_CATEGORY=""       # category for per-project channels; empty = none
