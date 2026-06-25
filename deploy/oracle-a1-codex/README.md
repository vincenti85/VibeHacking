# Oracle A1 — claude-code-router: OpenRouter → Codex (OAuth)

This folder switches the API provider used by **claude-code-router (CCR)** on the
Oracle Cloud **Ampere A1** server from **OpenRouter** to **OpenAI Codex**, and
authenticates with **OAuth (`auth`)** instead of a static OpenRouter API key.

> The change applies to the CCR config that lives **on the A1 host**
> (`~/.claude-code-router/config.json`). This repository only ships the new
> config and an apply script — it cannot reach your server, so you run the
> apply step there yourself (over SSH).

## Files

| File | Purpose |
|------|---------|
| `config.json`   | New CCR config. Provider `codex` with `requires_openai_auth: true` (OAuth via `~/.codex/auth.json`). The old `openrouter` provider is kept commented out for rollback. |
| `apply-on-a1.sh`| Backs up the current config, ensures a Codex OAuth login exists, installs the new config, and restarts CCR. |

## What changed vs. the old OpenRouter setup

- **Provider:** `openrouter` (`https://openrouter.ai/api/v1/...`, `api_key: sk-or-...`)
  → `codex` (`https://chatgpt.com/backend-api/codex/responses`, `transformer.use: ["codex"]`).
- **Auth:** static OpenRouter API key → **OAuth**. `requires_openai_auth: true`
  makes CCR forward the Codex OAuth credentials from `~/.codex/auth.json`
  (written by `codex login`), so no API key is stored in the config.
- **Routing:** `default` / `background` / `think` / `longContext` / `webSearch`
  all point at the codex provider (`gpt-5-codex` / `gpt-5`).

## Apply (run on the Oracle A1 host)

```bash
# 1) copy this folder to the A1 server, e.g.
scp -r deploy/oracle-a1-codex ubuntu@<A1_HOST>:~/

# 2) on the A1 host:
ssh ubuntu@<A1_HOST>
cd ~/oracle-a1-codex
bash apply-on-a1.sh        # backs up old config, does `codex login`, installs, restarts
```

The script runs `codex login` if `~/.codex/auth.json` is missing — complete the
OAuth flow in the browser it prints. Then it installs `config.json` and runs
`ccr restart`.

## Before you apply — set these values in `config.json`

- `APIKEY` — gateway key protecting the local CCR endpoint. Set a strong value
  (the config binds `HOST: 0.0.0.0`, so also firewall the CCR port on the A1).
- `api_base_url` — confirm the Codex endpoint your CCR version expects. Use the
  ChatGPT backend (shown) for a **ChatGPT/Codex subscription OAuth** login; use
  `https://api.openai.com/v1` if you instead authenticate with a
  `platform.openai.com` API key.
- `models` — adjust to the Codex models available on your account
  (e.g. `gpt-5-codex`, `gpt-5`).

> Field names for the Codex provider (`transformer.use: ["codex"]`,
> `requires_openai_auth`) follow the upstream claude-code-router Codex support.
> Pin them against the CCR version installed on the A1 host
> (`ccr -v`) — confirm with `ccr status` after restart and check logs if a model
> 404s.

## Verify

```bash
ccr status                       # provider should show as codex
tail -f ~/.claude-code-router/*.log
```

## Rollback

```bash
cp ~/.claude-code-router/config.json.openrouter.bak.* ~/.claude-code-router/config.json
ccr restart
```
