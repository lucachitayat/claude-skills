#!/usr/bin/env python3
"""CosmosDB read-only query tool for Kubical domains.

Uses the CosmosDB REST API with HMAC-SHA256 authentication.
Requires: az CLI (logged in), VPN connection, Python 3.9+.
"""

import argparse
import base64
import hashlib
import hmac
import json
import subprocess
import sys
import urllib.parse
import urllib.request
from datetime import datetime, timezone

# Subscriptions shared across all domains
SUBSCRIPTIONS = {
    "qa": "4f650a1c-8a42-4f01-af2a-7f9982fe5e5f",
    "prod": "3a0ed571-0aa5-4871-8323-e0eee7cda431",
}

# Domain → account prefix mapping. Convention:
#   account: {prefix}-pck8s (prod) / {prefix}-pck8s-qa (qa)
#   resource group: {prefix}-pck8s
#   database: "shared" unless overridden
DOMAINS = {
    "autominer":    {"prefix": "auto-miner"},
    "inventory":    {"prefix": "inventory"},
    "accounts":     {"prefix": "accounts"},
    "leads":        {"prefix": "leads"},
    "budgets":      {"prefix": "budgets"},
    "video":        {"prefix": "video"},
    "audiences":    {"prefix": "audiences"},
    "interconnect": {"prefix": "interconnect"},
    "reports":      {"prefix": "reports", "database": "reports"},
    "feedbuilder":  {"prefix": "feedbuilder"},
    "branding":     {"prefix": "branding"},
    "incentives":   {"prefix": "incentives"},
    "tier2":        {"prefix": "tier2"},
    "margins":      {"prefix": "margins"},
    "media":        {"prefix": "media"},
    "taxonomy":     {"prefix": "taxonomy"},
    "valuereport":  {"prefix": "valuereport"},
    "location":     {"prefix": "location"},
    "gold":         {"prefix": "gold"},
}

DEFAULT_DOMAIN = "autominer"

API_VERSION = "2018-12-31"

_cached_keys: dict[str, str] = {}


def _resolve_account(domain: str, env: str) -> dict:
    """Resolve domain + env to account name, resource group, subscription."""
    cfg = DOMAINS.get(domain)
    if not cfg:
        known = ", ".join(sorted(DOMAINS.keys()))
        print(f"ERROR: Unknown domain '{domain}'. Known domains: {known}", file=sys.stderr)
        sys.exit(1)

    prefix = cfg["prefix"]
    account_name = f"{prefix}-pck8s-{env}" if env != "prod" else f"{prefix}-pck8s"
    return {
        "name": account_name,
        "resource_group": f"{prefix}-pck8s",
        "subscription": SUBSCRIPTIONS[env],
        "default_database": cfg.get("database", "shared"),
    }


def _cache_key(domain: str, env: str) -> str:
    return f"{domain}:{env}"


def _get_readonly_key(domain: str, env: str) -> str:
    """Fetch the read-only master key for the given domain/env, with caching."""
    ck = _cache_key(domain, env)
    if ck in _cached_keys:
        return _cached_keys[ck]

    account = _resolve_account(domain, env)
    try:
        result = subprocess.run(
            [
                "az", "cosmosdb", "keys", "list",
                "--name", account["name"],
                "--resource-group", account["resource_group"],
                "--subscription", account["subscription"],
                "--query", "primaryReadonlyMasterKey",
                "-o", "tsv",
            ],
            capture_output=True,
            text=True,
            timeout=15,
        )
    except FileNotFoundError:
        print("ERROR: Azure CLI not installed. Run: brew install azure-cli", file=sys.stderr)
        sys.exit(1)
    except subprocess.TimeoutExpired:
        print("ERROR: Azure API timeout. Check credentials and network.", file=sys.stderr)
        sys.exit(1)

    if result.returncode != 0:
        stderr = result.stderr.strip()
        if "az login" in stderr.lower() or "please run" in stderr.lower():
            print("ERROR: Auth failed. Run `az login` and ensure you have Cosmos DB Account Reader role.", file=sys.stderr)
        else:
            print(f"ERROR: Failed to fetch CosmosDB key for {account['name']}: {stderr}", file=sys.stderr)
        sys.exit(1)

    key = result.stdout.strip()
    if not key:
        print(f"ERROR: Empty key returned for {account['name']}. Check az login status and permissions.", file=sys.stderr)
        sys.exit(1)

    _cached_keys[ck] = key
    return key


def _sign_request(key: str, verb: str, resource_type: str, resource_id: str, date: str) -> str:
    """Generate HMAC-SHA256 authorization header for CosmosDB REST API."""
    payload = f"{verb}\n{resource_type}\n{resource_id}\n{date.lower()}\n\n"
    key_bytes = base64.b64decode(key)
    sig = base64.b64encode(
        hmac.new(key_bytes, payload.encode("utf-8"), hashlib.sha256).digest()
    ).decode("utf-8")
    return urllib.parse.quote(f"type=master&ver=1.0&sig={sig}")


def _make_request(domain: str, env: str, verb: str, resource_type: str, resource_id: str, url: str,
                  data: bytes | None = None, extra_headers: dict | None = None,
                  retry_on_401: bool = True) -> dict:
    """Execute an authenticated request against the CosmosDB REST API."""
    key = _get_readonly_key(domain, env)
    now = datetime.now(timezone.utc).strftime("%a, %d %b %Y %H:%M:%S GMT")
    auth = _sign_request(key, verb, resource_type, resource_id, now)

    headers = {
        "Authorization": auth,
        "x-ms-date": now,
        "x-ms-version": API_VERSION,
    }
    if extra_headers:
        headers.update(extra_headers)

    req = urllib.request.Request(url, data=data, headers=headers, method=verb.upper())

    try:
        with urllib.request.urlopen(req) as resp:
            body = json.loads(resp.read().decode("utf-8"))
            continuation = resp.headers.get("x-ms-continuation")
            if continuation:
                body["_continuation"] = continuation
            return body
    except urllib.error.HTTPError as e:
        error_body = e.read().decode("utf-8")
        if e.code == 401 and retry_on_401:
            _cached_keys.pop(_cache_key(domain, env), None)
            return _make_request(domain, env, verb, resource_type, resource_id, url,
                                 data=data, extra_headers=extra_headers, retry_on_401=False)
        if e.code == 403:
            print("ERROR: Cosmos returned 403 Forbidden. VPN is likely not connected.", file=sys.stderr)
            print("Connect to the PureCars Dev VPN and retry.", file=sys.stderr)
            sys.exit(1)
        if e.code == 401:
            print("ERROR: Auth failed (401). Run `az login` and ensure Cosmos DB Account Reader role.", file=sys.stderr)
            sys.exit(1)
        if e.code == 400:
            try:
                err = json.loads(error_body)
                print(f"ERROR: Bad request (400) — {err.get('message', error_body)}", file=sys.stderr)
            except json.JSONDecodeError:
                print(f"ERROR: Bad request (400) — {error_body}", file=sys.stderr)
            sys.exit(1)
        print(f"ERROR: HTTP {e.code} — {error_body}", file=sys.stderr)
        sys.exit(1)
    except urllib.error.URLError as e:
        print(f"ERROR: Cannot reach Cosmos endpoint. Verify VPN is connected. ({e.reason})", file=sys.stderr)
        sys.exit(1)


def _get_partition_key_ranges(domain: str, env: str, db: str, container: str) -> list[str]:
    """Fetch partition key ranges for a container (needed for cross-partition queries)."""
    account = _resolve_account(domain, env)
    resource_id = f"dbs/{db}/colls/{container}"
    url = f"https://{account['name']}.documents.azure.com/{resource_id}/pkranges"

    result = _make_request(domain, env, "get", "pkranges", resource_id, url)
    return [r["id"] for r in result.get("PartitionKeyRanges", [])]


def _execute_query(domain: str, env: str, db: str, container: str, sql: str,
                   partition_key: str | None = None,
                   continuation_token: str | None = None,
                   top: int | None = None) -> tuple[list, str | None]:
    """Execute a query, handling cross-partition fan-out when needed."""
    account = _resolve_account(domain, env)
    resource_id = f"dbs/{db}/colls/{container}"
    url = f"https://{account['name']}.documents.azure.com/{resource_id}/docs"

    query_body = {"query": sql}
    data = json.dumps(query_body).encode("utf-8")

    extra_headers = {
        "Content-Type": "application/query+json",
        "x-ms-documentdb-isquery": "True",
        "x-ms-documentdb-query-enablecrosspartition": "True",
    }

    if partition_key:
        extra_headers["x-ms-documentdb-partitionkey"] = json.dumps([partition_key])
        if continuation_token:
            extra_headers["x-ms-continuation"] = continuation_token
        result = _make_request(domain, env, "post", "docs", resource_id, url,
                               data=data, extra_headers=extra_headers)
        return result.get("Documents", []), result.get("_continuation")

    # Cross-partition: fan out across partition key ranges
    pk_ranges = _get_partition_key_ranges(domain, env, db, container)
    all_docs: list = []

    for pk_range_id in pk_ranges:
        range_headers = dict(extra_headers)
        range_headers["x-ms-documentdb-partitionkeyrangeid"] = pk_range_id

        range_continuation: str | None = None
        while True:
            page_headers = dict(range_headers)
            if range_continuation:
                page_headers["x-ms-continuation"] = range_continuation

            result = _make_request(domain, env, "post", "docs", resource_id, url,
                                   data=data, extra_headers=page_headers)
            all_docs.extend(result.get("Documents", []))
            range_continuation = result.get("_continuation")

            if not range_continuation:
                break

            if top and len(all_docs) >= top:
                break

        if top and len(all_docs) >= top:
            break

    return all_docs, None


def _resolve_db(args: argparse.Namespace) -> str:
    """Resolve the database name: explicit --db wins, otherwise domain default."""
    if hasattr(args, "db") and args.db:
        return args.db
    account = _resolve_account(args.domain, args.env)
    return account["default_database"]


def cmd_query(args: argparse.Namespace) -> None:
    """Execute a SQL query against a CosmosDB container."""
    db = _resolve_db(args)
    sql = args.sql
    if args.top and "TOP " not in sql.upper().split("FROM")[0]:
        sql = sql.replace("SELECT ", f"SELECT TOP {args.top} ", 1)

    docs, continuation = _execute_query(
        domain=args.domain,
        env=args.env,
        db=db,
        container=args.container,
        sql=sql,
        partition_key=args.partition_key,
        continuation_token=args.continuation_token,
        top=args.top,
    )

    if args.count_only:
        if docs and isinstance(docs[0], (int, float)):
            print(sum(d for d in docs if isinstance(d, (int, float))))
        else:
            print(len(docs))
        return

    if args.top and len(docs) > args.top:
        docs = docs[:args.top]

    print(json.dumps(docs, indent=2, default=str))

    if continuation:
        print(f"\n[CONTINUATION TOKEN: {continuation}]", file=sys.stderr)
        print("Pass --continuation-token to get next page.", file=sys.stderr)


def cmd_get(args: argparse.Namespace) -> None:
    """Fetch a single document by ID and partition key."""
    db = _resolve_db(args)
    sql = f'SELECT * FROM c WHERE c.id = "{args.id}"'

    docs, _ = _execute_query(
        domain=args.domain,
        env=args.env,
        db=db,
        container=args.container,
        sql=sql,
        partition_key=args.partition_key,
    )

    if not docs:
        print("No document found.", file=sys.stderr)
        sys.exit(0)

    print(json.dumps(docs[0], indent=2, default=str))


def cmd_list_dbs(args: argparse.Namespace) -> None:
    """List all databases in the account."""
    account = _resolve_account(args.domain, args.env)
    url = f"https://{account['name']}.documents.azure.com/dbs"

    result = _make_request(args.domain, args.env, "get", "dbs", "", url)

    databases = result.get("Databases", [])
    for db in databases:
        print(db["id"])


def cmd_list_containers(args: argparse.Namespace) -> None:
    """List all containers in a database."""
    db = _resolve_db(args)
    account = _resolve_account(args.domain, args.env)
    resource_id = f"dbs/{db}"
    url = f"https://{account['name']}.documents.azure.com/{resource_id}/colls"

    result = _make_request(args.domain, args.env, "get", "colls", resource_id, url)

    containers = result.get("DocumentCollections", [])
    for coll in containers:
        pk = coll.get("partitionKey", {}).get("paths", ["N/A"])
        print(f"{coll['id']:<40} partition: {', '.join(pk)}")


def cmd_domains(args: argparse.Namespace) -> None:
    """List all known domains."""
    for name, cfg in sorted(DOMAINS.items()):
        db = cfg.get("database", "shared")
        prefix = cfg["prefix"]
        marker = " (default)" if name == DEFAULT_DOMAIN else ""
        print(f"{name:<16} account: {prefix}-pck8s[-qa]  db: {db}{marker}")


def main() -> None:
    parser = argparse.ArgumentParser(description="CosmosDB read-only query tool")
    parser.add_argument("--domain", default=DEFAULT_DOMAIN,
                        help=f"Kubical domain (default: {DEFAULT_DOMAIN}). Use 'domains' subcommand to list all.")
    parser.add_argument("--env", choices=["qa", "prod"], default=None,
                        help="Environment: qa or prod (REQUIRED — no default, must be explicit)")
    subparsers = parser.add_subparsers(dest="command", required=True)

    # query subcommand
    p_query = subparsers.add_parser("query", help="Run a SQL query")
    p_query.add_argument("--db", default=None, help="Database name (default: domain's default)")
    p_query.add_argument("--container", required=True, help="Container name")
    p_query.add_argument("--sql", required=True, help="SQL query string")
    p_query.add_argument("--top", type=int, help="Limit results (prepends TOP N)")
    p_query.add_argument("--partition-key", help="Partition key value for scoped query")
    p_query.add_argument("--count-only", action="store_true", help="Print only the count")
    p_query.add_argument("--continuation-token", help="Continuation token for pagination")

    # get subcommand
    p_get = subparsers.add_parser("get", help="Get a single document by ID")
    p_get.add_argument("--db", default=None, help="Database name (default: domain's default)")
    p_get.add_argument("--container", required=True, help="Container name")
    p_get.add_argument("--id", required=True, help="Document ID")
    p_get.add_argument("--partition-key", help="Partition key value")

    # list-dbs subcommand
    subparsers.add_parser("list-dbs", help="List databases")

    # list-containers subcommand
    p_lc = subparsers.add_parser("list-containers", help="List containers in a database")
    p_lc.add_argument("--db", default=None, help="Database name (default: domain's default)")

    # domains subcommand
    subparsers.add_parser("domains", help="List all known domains")

    args = parser.parse_args()

    # 'domains' subcommand doesn't need env
    if args.command == "domains":
        cmd_domains(args)
        return

    # Require --env for all other commands
    if args.env is None:
        print("ERROR: --env is required. Specify --env qa or --env prod.", file=sys.stderr)
        sys.exit(1)

    account = _resolve_account(args.domain, args.env)
    print(f"[{args.domain}] {account['name']} ({args.env})", file=sys.stderr)

    if args.env == "prod":
        print("WARNING: Querying PRODUCTION -- results may contain PII.", file=sys.stderr)

    cmd_map = {
        "query": cmd_query,
        "get": cmd_get,
        "list-dbs": cmd_list_dbs,
        "list-containers": cmd_list_containers,
    }
    cmd_map[args.command](args)


if __name__ == "__main__":
    main()
