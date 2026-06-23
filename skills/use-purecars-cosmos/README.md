# use-cosmos

Read-only query tool for Kubical CosmosDB accounts across all domains (AutoMiner, Inventory, Accounts, Leads, etc.).

## Dependencies

- **Azure CLI** (`az`): `brew install azure-cli`
- **Python 3.9+**: Pre-installed by `setup-agent-tools.sh`
- **VPN**: PureCars Dev VPN must be connected (Cosmos accounts are firewall-restricted)

## Setup

1. Install Azure CLI if not present: `brew install azure-cli`
2. Authenticate: `az login`
3. Connect to PureCars Dev VPN

### Quick Verification

```bash
.agent/skills/use-cosmos/tools/list-containers --domain autominer --env qa --db shared
```

If this returns a list of containers, you're good to go. If you get a 403, check VPN. If you get an auth error, run `az login`.

## Domain Support

All Kubical domains with CosmosDB accounts are supported. List them:

```bash
python3 .agent/skills/use-cosmos/tools/cosmos.py domains
```

Naming convention: `{prefix}-pck8s` (prod) / `{prefix}-pck8s-qa` (qa).

## Recipe Modules

Domain-specific query recipes and data model documentation live in `recipes/`:

- `recipes/autominer.md` — AI conversations, OneKeel configs, handoff patterns

To add recipes for a new domain, create `recipes/{domain}.md` with containers, data model, and query patterns.

## Alternative: `az cosmosdb sql query`

For human users who prefer the native Azure CLI (no Python):

```bash
az cosmosdb sql query \
  --account-name auto-miner-pck8s-qa \
  --database-name shared \
  --container-name ai-conversations \
  --query-text "SELECT TOP 5 c.ConversationId, c.CreatedAt FROM c ORDER BY c.CreatedAt DESC" \
  --subscription 4f650a1c-8a42-4f01-af2a-7f9982fe5e5f \
  --partition-key-path "/TenantGuid"
```

Note: Output is verbose and not optimized for agent token budgets. The Python-based tools are preferred for Claude Code usage.
