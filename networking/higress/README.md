# Higress

This directory contains the Higress configuration that exposes OpenCode Go and OpenRouter (free models only) through an OpenAI-compatible API on the LAN. Cilium provides the external gateway and TLS termination; Higress forwards requests to the providers and manages provider-token selection and failover.

```text
LAN client
  -> Cilium lan-gateway (`llm.drmarchent.com`)
  -> Higress gateway Service
  -> model-router (provider header + model rewrite)
  -> transformer (maps session header -> `x-opencode-session` for OpenCode backends)
  -> provider HTTPRoute (exact header match `x-higress-llm-provider`)
       -> McpBridge DNS registry (`opencode-{go,zen}.dns` / `openrouter.dns`)
  -> Higress AI Proxy (rewrites to `https://opencode.ai/inference/go/openai/v1`, `https://opencode.ai/zen/v1` / `https://openrouter.ai/api/v1`)
  -> OpenCode Go (`https://opencode.ai`) / OpenRouter (`https://openrouter.ai`)
```

Provider routing uses Gateway API HTTPRoutes whose `backendRefs` point at the
McpBridge DNS-registry pseudo-services via `group: networking.higress.io` and
`kind: Service` (`opencode-go.dns` / `opencode-zen.dns` / `openrouter.dns`), so
the ai-proxy rewrite is sent straight to the provider over TLS — no loopback
through the gateway. Upstream TLS and SNI come from the McpBridge registry
definitions (`protocol: https`, `sni`), not from Ingress annotations. This
requires Higress >= 2.2.5 (the HTTPRoute custom Service backend fix); Gateway API
`Hostname` backends remain unsupported by Higress.

## Provider credentials

One or more OpenCode Go credentials are supplied through Vault and synchronized with ESO. Higress references the resulting Kubernetes Secret without storing the raw values in Git.

```text
Vault path: kubernetes-homelab/higress/opencode-go

Fields:
  api-token-1 .. api-token-N   (one per configured key)
```

The credentials are configured through the `opencode_go_api_keys` variable (an ordered list) in the age-encrypted `terraform/secrets.env.age` file (`TF_VAR_opencode_go_api_keys`). The list length must match `opencode_go_api_token_count` in `terraform/01-templates`, which drives how many `api-token-N` references are rendered. All values must be supplied before the Higress resources synchronize.

Higress rotates between the credentials and pulls one out of rotation on auth failures, `429`s or configured upstream failures.

### OpenRouter (free models)

A single OpenRouter credential is supplied through Vault and synchronized with ESO:

```text
Vault path: kubernetes-homelab/higress/openrouter

Fields:
  api-key
```

Configured through the `openrouter_api_key` variable in the age-encrypted `terraform/secrets.env.age` file (`TF_VAR_openrouter_api_key`). Set it before the Higress resources synchronize.

OpenRouter models are exposed with the `or/` prefix and filtered by the model-aggregator to only list models whose id ends in `:free` (e.g. `or/meta-llama/llama-3.3-70b-instruct:free`). The filter only affects the `/v1/models` listing — a client that already knows a paid `or/<model>` id can still route to it.

## Session headers & affinity

OpenCode Go/Zen require a per-conversation `x-opencode-session` header — native OpenCode clients send it, and OpenCode Go returns `503` without it. OpenRouter uses the same concept natively as `x-session-id` for sticky routing and session grouping in its Logs view.

The gateway unifies both on the client-facing `X-Session-Id` header:

- [`transformer-session-header.yaml`](./resources/wasmplugins/transformer-session-header.yaml) maps `X-Session-Id` (and OpenCode's native `x-session-affinity`) onto `x-opencode-session` for the `opencode-go.dns` / `opencode-zen.dns` backends only. OpenRouter traffic passes through untouched — OpenRouter reads `x-session-id` directly.
- Open WebUI sends `X-Session-Id: <chat-uuid>` on every request via the `OPENAI_API_CONFIGS` connection header (see [`applications/open-webui/helm/values.yaml`](../../applications/open-webui/helm/values.yaml)). The chat id is stable for the life of a conversation (a new chat gets a new id), so Go/Zen sees one consistent session and OpenRouter groups the whole chat under it.
- ai-statistics keys its telemetry on `x-session-id`, so the same value drives the dashboards.

The session value is client-created and opaque; the gateway only relays or maps it and never generates one.

### Account affinity (deferred)

OpenCode Go cached reads are ~30x cheaper than cold input. However this setup uses multiple `apiTokens` from separate accounts, so Higress picks one at random per request and nothing pins a session to a single credential. Consecutive requests often land on different credentials with cold caches, so you pay the full input rate more often than you should.

Provider-level session affinity is not in Higress yet, but it's on the way: [3840](https://github.com/higress-group/higress/issues/3840) (open; PRs [3921](https://github.com/higress-group/higress/pull/3921) and [4128](https://github.com/higress-group/higress/pull/4128) also relevant). Once available, the configured apiTokens can be pinned per session (e.g. hash on `x-opencode-session`) so a conversation stays on one warm account.

## Deployment

Run the `terraform/02-vault-secrets` workspace (`../tf apply`) after setting the provider credentials. Argo CD then deploys the `higress-helm` and `higress-resources` Applications in order. The resources include the Higress gateway, OpenCode Go and OpenRouter provider bridges, LAN route, ExternalSecrets and AI Proxy WasmPlugins.


## API

The gateway accepts either header for authentication (`x-api-key` matches the `domain-admin` consumer; `Authorization: Bearer <key>` matches the `domain-admin-bearer` consumer in [`resources/wasmplugins/key-auth.yaml`](./resources/wasmplugins/key-auth.yaml)):

```bash
curl https://llm.drmarchent.com/v1/models \
  -H "Authorization: Bearer $HIGRESS_API_KEY"
```

Send a Chat Completions request:

```bash
curl https://llm.drmarchent.com/v1/chat/completions \
  -H "Authorization: Bearer $HIGRESS_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{
    "model": "go/deepseek-v4-flash",
    "messages": [{"role": "user", "content": "Say hello in one sentence."}],
    "stream": false
  }'
```

## OpenCode client

Point [OpenCode](https://opencode.ai) at this gateway by registering Higress as a custom OpenAI-compatible provider. The [`opencode-models-discovery`](https://github.com/yuhp/opencode-models-discovery) plugin queries `/v1/models` at startup and merges the live list into the model picker, so the `models` block does not need to be maintained by hand.

Export the key once per shell (or stash it in your secrets manager):

```bash
echo 'export HIGRESS_API_KEY=<your-api-key>' >> ~/.bashrc
source ~/.bashrc
```

Add the provider and plugin to `~/.config/opencode/opencode.jsonc`:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",

  "plugin": ["opencode-models-discovery@latest"],

  "provider": {
    "higress": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Higress (homelab)",
      "options": {
        "baseURL": "https://llm.drmarchent.com/v1",
        "apiKey": "{env:HIGRESS_API_KEY}",
        "modelsDiscovery": {
          "enabled": true
        }
      }
    }
  },

  "mcp": {
    "searxng": {
      "type": "remote",
      "url": "https://llm.drmarchent.com/mcp/servers/searxng",
      "headers": { "Authorization": "Bearer {env:HIGRESS_API_KEY}" },
      "oauth": false,
      "enabled": true
    }
  }
}
```

## MCP portal

Every MCP server is exposed as its own endpoint at `https://llm.drmarchent.com/mcp/servers/<name>` — one client entry per server, no aggregated `/mcp` endpoint.

| Server | Endpoint | Upstream | Protocol |
|---|---|---|---|
| `searxng` | `/mcp/servers/searxng` | `http://searxng-mcp.searxng.svc.cluster.local:3000/mcp` | `legacy` |

```text
OpenCode -> llm.drmarchent.com/mcp/servers/<name> (Bearer key)
  -> Higress gateway (key-auth FAIL_CLOSE; LLM plugins no-op on MCP JSON-RPC)
  -> HTTPRoute mcp-<name> (backendRef `<name>-mcp.dns`)
  -> wasm mcp-server matchRule (`type: mcp-proxy`)
  -> upstream MCP server
```

`tools/list` is proxied dynamically from the upstream, so no static tool metadata needs to be maintained.

### Adding a server

[`resources/mcp/servers/<name>/`](./resources/mcp/servers) is a Kustomize Component. Adding a server = copy an existing component directory and add one line to the `components:` list in [`resources/kustomization.yaml`](./resources/kustomization.yaml). Each component owns:

- `http-route.yaml` — HTTPRoute `mcp-<name>` serving `/mcp/servers/<name>` on both hosts.
- `patch-mcp-server.yaml` — JSON6902 append of the `mcp-proxy` matchRule to the shared [`mcp-server` WasmPlugin](./resources/mcp/base/mcp-server.yaml).
- `patch-mcpbridge.yaml` — JSON6902 append of the `<name>-mcp` DNS registry to the `default` McpBridge.

Notes:

- Only the McpBridge named `default` in `higress-system` is reconciled, so registries must be appended (JSON6902) to it — the same file also carries the LLM provider registries.
- The backend is reached through a `McpBridge` dns registry (`<name>-mcp.dns`) rather than an ExternalName Service: Higress 2.2.x no longer builds Envoy clusters for `ExternalName` backends, so a direct ExternalName Ingress backend fails with `503 cluster_not_found`. Registry-backed clusters are always pushed to the gateway, even with `PILOT_FILTER_GATEWAY_CLUSTER_CONFIG` enabled.
- `matchRules.ingress` must contain the Envoy route name. For HTTPRoutes in the Higress system namespace (as here), the route name is the bare HTTPRoute name (`mcp-searxng`) — the `namespace/name` form only applies to routes outside the system namespace. Keep the HTTPRoute name in sync with the WasmPlugin rule.
- The HTTPRoute `backendRef` port must match the McpBridge registry port (`3000` for `searxng-mcp`, `8000` for `memory-service-mcp`).
- `protocolStrategy` describes the upstream protocol generation. Use `legacy` (`2024-11-05` / `2025-03-26` / `2025-06-18`) unless the upstream only speaks `modern` (`2026-07-28`) and every client does too: modern -> legacy bridging is supported, legacy downstream -> modern-only upstream is not. `transport: http` is required with `modern`.
- Auth reuses the domain-level `key-auth` plugin. Wasm plugin images are tag-pinned and tracked by Renovate (`mcp-server:2.0.2`).
