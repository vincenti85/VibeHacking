#!/usr/bin/env bash
#
# apply-on-a1.sh — Switch claude-code-router on the Oracle A1 server from the
# OpenRouter provider to OpenAI Codex with OAuth (auth) authentication.
#
# Run this ON the Oracle Cloud Ampere A1 host (not from this repo's CI/agent).
# Usage:  bash apply-on-a1.sh
#
set -euo pipefail

CCR_DIR="${HOME}/.claude-code-router"
CONFIG_SRC="$(cd "$(dirname "$0")" && pwd)/config.json"
CONFIG_DST="${CCR_DIR}/config.json"

echo "==> claude-code-router config: ${CONFIG_DST}"
mkdir -p "${CCR_DIR}"

# 1) Back up the current (openrouter) config so we can roll back.
if [[ -f "${CONFIG_DST}" ]]; then
  ts="$(date +%Y%m%d-%H%M%S)"
  cp "${CONFIG_DST}" "${CONFIG_DST}.openrouter.bak.${ts}"
  echo "    backed up existing config -> ${CONFIG_DST}.openrouter.bak.${ts}"
fi

# 2) Ensure a Codex OAuth login exists (auth-based authentication).
#    `codex login` writes the OAuth token to ~/.codex/auth.json, which
#    claude-code-router forwards because requires_openai_auth=true.
if [[ ! -f "${HOME}/.codex/auth.json" ]]; then
  echo "==> No ~/.codex/auth.json found. Logging in to Codex (OAuth)..."
  if command -v codex >/dev/null 2>&1; then
    codex login
  else
    echo "!!! 'codex' CLI not installed. Install it, then run: codex login" >&2
    echo "    npm i -g @openai/codex   # or your platform's package" >&2
    exit 1
  fi
else
  echo "==> Found existing Codex OAuth credentials: ~/.codex/auth.json"
fi

# 3) Install the new codex config.
cp "${CONFIG_SRC}" "${CONFIG_DST}"
echo "==> Installed codex config."

# 4) Restart the router so it picks up the new provider.
if command -v ccr >/dev/null 2>&1; then
  ccr restart || ccr start
  echo "==> ccr restarted."
  ccr status || true
else
  echo "!!! 'ccr' (claude-code-router) not found on PATH." >&2
  echo "    Install: npm i -g @musistudio/claude-code-router, then: ccr restart" >&2
  exit 1
fi

echo
echo "Done. Provider is now 'codex' (OAuth). Verify with:  ccr status"
echo "Rollback: restore the .openrouter.bak.* file to ${CONFIG_DST} and run 'ccr restart'."
