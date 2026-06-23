<!-- machine-and-human-readable proof the kit was anonymized; consumed by vault-lint kit-health and the rescan sweep. -->

# AUDIT-MANIFEST — `{{SKILL_NAME}}` kit

Written at **ship time**, after the kit was extracted and scrubbed. This is the evidence that the
`starter/` tree carries no private identifiers. Every section below is asserted, not aspirational:
hit counts must be `0` or explicitly `waived: <reason>`, and the reconciliation table must close to
zero. If you cannot make a section true, the kit is **not shippable**.

## Files scanned
List every file the scrub/scan covered (the `starter/` tree). Anything not listed was not scanned.

```
<FILL>
starter/{{SKILL_NAME}}/SKILL.md
starter/{{SKILL_NAME}}/PORTING.md
starter/{{SKILL_NAME}}/tools/<tool-1>
starter/{{SKILL_NAME}}/tools/<tool-2>
starter/{{SKILL_NAME}}/templates/<…>
...
```

## Denylist
The denylist is the canonical list of real strings that must never appear in `starter/`.

- `version`: `{{DENYLIST_VERSION}}`
- `sha256`: `{{DENYLIST_SHA256}}`

## Per-pattern hit counts
Each scrub pattern and how many times it still matched inside `starter/` after scrubbing. Every count
**must be `0`** unless explicitly waived with a reason.

| pattern (name / regex)            | hits | status                  |
|-----------------------------------|------|-------------------------|
| `<FILL: e.g. cloud-domain regex>` | `0`  | clean                   |
| `<FILL: e.g. account-guid regex>` | `0`  | clean                   |
| `<FILL: e.g. internal-host regex>`| `0`  | `waived: <FILL reason>` |
| ...                               | ...  | ...                     |

## Placeholder inventory
Every `{{TOKEN}}` present in `starter/` and where it lives. This is the surface the porter must fill;
it cross-checks against `PORTING.md`.

| placeholder            | count | files                                  | documented in PORTING.md? |
|------------------------|-------|----------------------------------------|---------------------------|
| `{{TOKEN_1}}`          | `<n>` | `<files>`                              | yes / no                  |
| `{{TOKEN_2}}`          | `<n>` | `<files>`                              | yes / no                  |
| ...                    | ...   | ...                                    | ...                       |

## GROUND ↔ starter reconciliation
For every class of real identifier found in the source (GROUND), prove it is fully absent from
`starter/`. `count-in-starter` **must be `0`** for every row (or `waived` with a reason). This is the
core anonymization proof.

| real-identifier-class      | source file:line        | placeholder    | count-in-starter (assert 0) | waived? + reason     |
|----------------------------|-------------------------|----------------|-----------------------------|----------------------|
| `<FILL: e.g. cloud domain>`| `<FILL: src.ext:LN>`    | `{{TOKEN}}`    | `0`                         | —                    |
| `<FILL: e.g. team→board>`  | `<FILL: src.ext:LN>`    | `{{TOKEN}}`    | `0`                         | —                    |
| `<FILL: e.g. field id>`    | `<FILL: src.ext:LN>`    | `{{TOKEN}}`    | `0`                         | `waived: <reason>`   |
| ...                        | ...                     | ...            | `0`                         | ...                  |

## Provenance
```yaml
source_repo:          {{SOURCE_REPO}}
source_skill_path:    {{SOURCE_SKILL_PATH}}
source_commit_sha:    {{SOURCE_COMMIT_SHA}}
extracted_at:         {{EXTRACTED_AT}}        # ISO 8601
extract_skill_version: {{EXTRACT_SKILL_VERSION}}
```

## Per-file checksums
`sha256` of each shipped `starter/` file, for tamper-detection by the rescan sweep.

| file                                      | sha256              |
|-------------------------------------------|---------------------|
| `starter/{{SKILL_NAME}}/SKILL.md`         | `{{SHA256}}`        |
| `starter/{{SKILL_NAME}}/PORTING.md`       | `{{SHA256}}`        |
| `starter/{{SKILL_NAME}}/tools/<tool-1>`   | `{{SHA256}}`        |
| ...                                       | ...                 |

## Sign-off
A human attests the above is true and the kit is clean to redistribute.

```
signed-off-by: <FILL: name>   date: <FILL: YYYY-MM-DD>
```
