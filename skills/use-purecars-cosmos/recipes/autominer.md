# AutoMiner Recipe Module

Domain: `autominer` | Account: `auto-miner-pck8s[-qa]` | Database: `shared`

## Containers

| Container | Partition Key | Description |
|-----------|--------------|-------------|
| `ai-conversations` | `/TenantGuid` | AI conversation history |
| `onekeel-configs` | `/AccountId` | OneKeel dealer config (`id` = `partition-key` = AccountId) |

## Data Model: `ai-conversations`

```
ConversationDocument
  TenantGuid          : guid (partition key)
  ConversationId      : guid (also the document id)
  Channel             : int enum (see below)
  PrimaryAgent        : int enum (see below)
  IsTestConversation  : bool
  IsDemoUser          : bool
  HasFeedback         : bool
  AdfExternalLeadId   : string?
  CreatedAt           : datetime
  _ts                 : unix timestamp
  ConversationDetails:
    Subject           : string?
    Recipient         : string?
    RecipientAddress  : string?
    Channel           : int enum
  Turns[]:
    TurnId            : guid
    Timestamp         : datetime
    Direction         : int enum (0=Unknown, 1=Customer, 2=Ai)
    IsDemoUser        : bool
    Variants[]:
      Timestamp       : datetime
      Body            : string (the message text)
      AgentSource     : int enum
      AppVersion      : string?
      AiAgentSourceModel : string?
      FormattedSegments[] : string[]?
      ToolCalls[]:
        Id            : string
        Name          : string (e.g., "DealerTools_PublishHandoff")
        Arguments     : string (JSON)
        Result        : string (JSON)
      Details{}       : dict (keys: Channel_*, Lead_*, Campaign_*, Action_Type, Lead_Type)
  Goals[]:
    Id                : guid
    AgentSource       : int enum
    GoalName          : string ("HandoffRequested", "OptOutRequested")
    Timestamp         : datetime
    SchemaVersion     : int?
    Details{}         : dict (keys below)
      handoff.reason.summary  : string
      handoff.reason.code     : string
      intent.primary          : string
      sentiment.label         : string
```

## Enum Values (stored as integers in Cosmos)

| Enum | Values |
|------|--------|
| `ConversationChannel` | None=0, Email=1, Sms=2 |
| `AiAgentSource` | None=0, OneKeel=1, PureBot=2, PureBotVariant=3 |
| `ConversationTurnDirection` | Unknown=0, Customer=1, Ai=2 |
| `HandoffReasonCode` | UNKNOWN=0, SALES_INTENT=1, SERVICE_INTENT=2, WALK_IN_EXPECTED=3, REQUESTED_HUMAN=100, NEGATIVE_FEEDBACK=500, HARASSMENT_ABUSE=501, SELF_HARM_RISK=502, THREAT_TO_OTHERS=503, LEGAL_ESCALATION=504 |
| `GoalNames` | HandoffRequested, OptOutRequested |

## Query Recipes

### 1. Handoff queries

**Filter approach** — `ARRAY_CONTAINS` with partial match (`true` flag is required):
```sql
WHERE ARRAY_CONTAINS(c.Goals, {"GoalName": "HandoffRequested"}, true)
```

**JOIN approach** — when you need goal details (reason codes, agent source):
```sql
FROM c JOIN g IN c.Goals WHERE g.GoalName = "HandoffRequested"
```
Use `CONTAINS(g.GoalName, "Handoff")` for fuzzy matching.

### 2. Search turn body text

```bash
.agent/skills/use-cosmos/tools/query --domain autominer --env qa --container ai-conversations --top 10 \
  --sql "SELECT c.ConversationId, c.TenantGuid, c.CreatedAt, v.Body
         FROM c JOIN t IN c.Turns JOIN v IN t.Variants
         WHERE CONTAINS(LOWER(v.Body), \"trade-in\")"
```

Note: JOINs in Cosmos are intra-document. This flattens output — each matching variant becomes a row.

### 3. Tool call introspection

Find conversations where a specific tool was called:

```bash
.agent/skills/use-cosmos/tools/query --domain autominer --env qa --container ai-conversations --top 10 \
  --sql "SELECT c.ConversationId, c.TenantGuid, c.CreatedAt, tc.Name, tc.Arguments
         FROM c JOIN t IN c.Turns JOIN v IN t.Variants JOIN tc IN v.ToolCalls
         WHERE CONTAINS(tc.Name, \"Handoff\")"
```

### 4. Conversations with exactly N goals of a type (subquery count)

Use a subquery in WHERE to count filtered array elements. Works for any goal type or array field.

```bash
# Conversations with exactly 2 handoffs
.agent/skills/use-cosmos/tools/query --domain autominer --env qa --container ai-conversations --top 10 \
  --sql "SELECT c.ConversationId, c.TenantGuid, c.CreatedAt, c.Channel, c.PrimaryAgent,
                ARRAY_LENGTH(c.Goals) AS GoalCount
         FROM c
         WHERE (SELECT VALUE COUNT(1) FROM g IN c.Goals WHERE g.GoalName = \"HandoffRequested\") = 2
         ORDER BY c.CreatedAt DESC"
```

Change `= 2` to `>= 3` for "3 or more", etc. This pattern also works for counting tool calls, turns by direction, or any nested array with a filter condition.
