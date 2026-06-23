---
name: use-purecars-cosmos
description: Query Azure CosmosDB read-only across 19 Kubical domains (AutoMiner, Inventory, Accounts, Leads, Budgets). Use when querying PureCars CosmosDB, --domain/--env routing, domain recipe lookup. Skip generic DB skills or any write/update/delete.
version: 2026-05-19
allowed-tools: Bash(python3 *), Bash(~/.claude/skills/use-purecars-cosmos/tools/*)
---

# CosmosDB Read-Only Query Tool

Query any Kubical domain's CosmosDB data from the CLI. Read-only — no writes, updates, or deletes.

> **IMPORTANT — Domain & Environment Scoping**
>
> Before running any query, you MUST:
> 1. **Confirm the domain** with the user. Default is `autominer`, but if the user is working in a different domain (Inventory, Accounts, Leads, etc.), use `--domain <name>`.
> 2. **Ask the user for the environment**: `qa` or `prod`. There is no default — `--env` is required. Always confirm before querying prod.
>
> **Recipe modules** exist for specific domains (see `recipes/` directory). If a recipe module exists for the active domain, read it for data model reference and pre-built query patterns. If no recipe module exists, use `list-containers` to discover the schema.
>
> Available recipe modules:
> - `recipes/autominer.md` — AI conversations, OneKeel configs, handoff patterns
>
> If no recipe module exists for the requested domain, warn the user:
> _"No recipe module exists for the {domain} domain. I can query it generically using list-containers to discover the schema, but I don't have pre-built recipes or data model documentation. Would you like to proceed?"_

## CLI Availability

Before using this skill, verify prerequisites:

```bash
command -v az &> /dev/null && command -v python3 &> /dev/null && echo "OK" || echo "MISSING"
```

**If `az` is not available**: Install with `brew install azure-cli`, then `az login`.
**If `python3` is not available**: Install Python 3.9+ (should be pre-installed by `setup-agent-tools.sh`).

## Prerequisites

1. **Azure CLI authenticated**: `az login` (Azure AD, recommended)
2. **VPN connected**: All Cosmos accounts are firewall-restricted to PureCars Dev VPN
3. **Permissions**: Cosmos DB Account Reader role on the target resource group

## Supported Domains

All domains follow the naming convention `{prefix}-pck8s` (prod) / `{prefix}-pck8s-qa` (qa).

List all domains:
```bash
python3 ~/.claude/skills/use-purecars-cosmos/tools/cosmos.py domains
```

| Domain | Prefix | Default DB | Has Recipe Module |
|--------|--------|-----------|-------------------|
| `autominer` | auto-miner | shared | Yes |
| `inventory` | inventory | shared | No |
| `accounts` | accounts | shared | No |
| `leads` | leads | shared | No |
| `budgets` | budgets | shared | No |
| `video` | video | shared | No |
| `audiences` | audiences | shared | No |
| `interconnect` | interconnect | shared | No |
| `reports` | reports | reports | No |
| `feedbuilder` | feedbuilder | shared | No |
| `branding` | branding | shared | No |
| `incentives` | incentives | shared | No |
| `tier2` | tier2 | shared | No |
| `margins` | margins | shared | No |
| `media` | media | shared | No |
| `taxonomy` | taxonomy | shared | No |
| `valuereport` | valuereport | shared | No |
| `location` | location | shared | No |
| `gold` | gold | shared | No |

## Tools Reference

### `tools/query` — Run SQL queries

```bash
~/.claude/skills/use-purecars-cosmos/tools/query \
  --domain autominer --env qa \
  --container ai-conversations \
  --sql "SELECT c.ConversationId, c.CreatedAt FROM c" \
  --top 10
```

| Flag | Required | Description |
|------|----------|-------------|
| `--env` | **Yes** | `qa` or `prod` — must be explicit |
| `--container` | Yes | Container name |
| `--sql` | Yes | CosmosDB SQL query |
| `--domain` | No | Kubical domain (default: autominer) |
| `--db` | No | Database name (default: domain's default) |
| `--top` | No | Limit results (always set this!) |
| `--partition-key` | No | Partition key value for efficient scoped queries |
| `--count-only` | No | Print only the count |
| `--continuation-token` | No | Token for paginated results |

### `tools/get-document` — Fetch single doc by `--id` + `--partition-key`

### `tools/list-containers` — Discover databases/containers. Use as starting point for domains without a recipe module.

## Token Management

Documents can be very large. To manage output size:

1. **Always use `--top N`** — no default limit, so set it explicitly
2. **Use field projections** — `SELECT c.Id, c.CreatedAt` instead of `SELECT *`
3. **Use count queries first** — understand the data volume before fetching documents
4. **Use `get-document` for deep dives** — find interesting docs with a lightweight query, then fetch the full doc by ID
5. **Provide `--partition-key`** when possible — avoids expensive cross-partition fan-out

## Quirks and Gotchas

- **Enum values are integers**, not strings. Check the domain's recipe module for enum mappings.
- **Cross-partition queries are slow**. Always provide `--partition-key` when you know it.
- **`_ts` vs application timestamps**: `_ts` is Cosmos-managed (last modified). Application fields like `CreatedAt` are set by code.
- **JOINs are intra-document**. `JOIN t IN c.Items` joins within a single document, not across documents. This flattens the output.
- **Continuation tokens**. If you get a `[CONTINUATION TOKEN: ...]` message, pass it with `--continuation-token` to get the next page.
- **Goal/Details keys use dots**. Query with `g.Details["handoff.reason.code"]` in SQL.

## Recipe Discovery

Only offer to add a recipe when you had to use a Cosmos-specific technique that isn't derivable from the data model alone (e.g., `ARRAY_CONTAINS` partial match flag, deep nested JOINs, subqueries in WHERE). Must be reusable, not a one-off. If no recipe module exists for the domain, offer to create one.
