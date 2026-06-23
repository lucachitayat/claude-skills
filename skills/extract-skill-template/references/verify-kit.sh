#!/usr/bin/env bash
# verify-kit.sh — VERIFY/dry-run gate (item S7) for the extract-skill-template skill.
#
# Validates that a genericized "kit" is portable and leak-free before it ships:
# unfilled placeholders, leaked org identifiers, undocumented placeholders,
# inline secrets, shell/python syntax, PORTING completeness, dangling handoffs.
#
# Fail-closed: any FAIL check makes the whole run exit non-zero.
#
# Usage: ./verify-kit.sh --kit <kit-dir> [--denylist <path>] [--smoke]

set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

KIT=""
DENYLIST=""
WAIVERS=""
SMOKE=0
MODE="ship"   # ship = extraction-time (placeholders expected); port = after filling (none may remain)

USAGE="Usage: ./verify-kit.sh --kit <kit-dir> [--denylist <path>] [--waivers <path>] [--smoke] [--port]"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --kit)      KIT="$2"; shift 2 ;;
        --denylist) DENYLIST="$2"; shift 2 ;;
        --waivers)  WAIVERS="$2"; shift 2 ;;
        --smoke)    SMOKE=1; shift ;;
        --port)     MODE="port"; shift ;;
        *) echo "$USAGE"; exit 2 ;;
    esac
done

if [ -z "$KIT" ]; then
    echo "[verify-kit] ERROR: --kit <kit-dir> is required"
    exit 2
fi
if [ ! -d "$KIT" ]; then
    echo "[verify-kit] ERROR: kit dir not found: $KIT"
    exit 2
fi

STARTER="$KIT/starter"
VERBATIM="$KIT/verbatim"
PORTING="$KIT/PORTING.md"
[ -z "$DENYLIST" ] && DENYLIST="$SCRIPT_DIR/denylist.txt"
# Waivers: a kit-local .verify-waivers (one ERE per line, # comments) lists hit
# lines that are documented intentional KEEPs (e.g. a global SDK GUID that is the
# same for every org). Matching denylist/secret hits render as WAIVED, not FAILED,
# so a correctly-anonymized kit reaches 0 failed and the gate stays meaningful.
# Each waiver MUST have a corresponding reason in AUDIT-MANIFEST.md.
[ -z "$WAIVERS" ] && [ -f "$KIT/.verify-waivers" ] && WAIVERS="$KIT/.verify-waivers"
WAIVER_PATTERNS=""
if [ -n "$WAIVERS" ] && [ -f "$WAIVERS" ]; then
    WAIVER_PATTERNS="$(grep -vE '^[[:space:]]*#|^[[:space:]]*$' "$WAIVERS" || true)"
fi

PASSED=0
FAILED=0
WARNINGS=0

pass()  { PASSED=$((PASSED + 1)); echo "[PASS] $1"; }
fail()  { FAILED=$((FAILED + 1)); echo "[FAIL] $1"; }
warn()  { WARNINGS=$((WARNINGS + 1)); echo "[WARN] $1"; }

if [ ! -d "$STARTER" ]; then
    fail "kit is missing required starter/ directory"
fi
if [ ! -f "$PORTING" ]; then
    fail "kit is missing required PORTING.md"
fi

# ---------------------------------------------------------------------------
# Check 1: Placeholder presence (mode-aware).
#   ship  — a starter SHOULD contain {{PLACEHOLDER}} tokens; report the count.
#           Documentation of each token is enforced by Check 3 (orphans).
#   port  — after filling for a new instance, NO unfilled "{{" may remain.
# ---------------------------------------------------------------------------
if [ -d "$STARTER" ]; then
    ph_count="$( { grep -rohIE '{{[A-Z0-9_]+}}' "$STARTER" 2>/dev/null || true; } | sort -u | sed '/^$/d' | wc -l | tr -d ' ')"
    raw_hits="$(grep -rnI '{{' "$STARTER" 2>/dev/null || true)"
    if [ "$MODE" = port ]; then
        if [ -n "$raw_hits" ]; then
            fail "port mode: unfilled placeholders ('{{') remain in starter/:"
            echo "$raw_hits" | sed 's/^/         /'
        else
            pass "port mode: no unfilled '{{' placeholders remain"
        fi
    else
        pass "ship mode: starter has ${ph_count} documented placeholder token(s) (presence expected)"
    fi
fi

# ---------------------------------------------------------------------------
# Check 1b: GROUND ledger present (ship mode) — recon/GROUND ran THIS extraction.
#   This is the binding lever: a kit cannot pass VERIFY (→ cannot SHIP) without a
#   fresh GROUND-LEDGER.md. A handoff that pastes prior-session findings CANNOT
#   waive it — the ledger must be produced this run. Critically, this is the ONLY
#   gate for `logic`/`prose-assumption` surface (the denylist below covers TOKEN
#   leaks only), so skipping GROUND ships logic mis-genericization undetected.
# ---------------------------------------------------------------------------
if [ "$MODE" != port ]; then
    LEDGER="$KIT/GROUND-LEDGER.md"
    if [ ! -s "$LEDGER" ]; then
        fail "GROUND ledger missing/empty ($LEDGER) — recon/GROUND was not run this extraction; a handoff cannot waive it"
    elif ! grep -qiE 'token|logic|prose' "$LEDGER"; then
        fail "GROUND ledger present but lacks the token|logic|prose-assumption classification — re-run GROUND against live code"
    else
        pass "GROUND ledger present with surface classification (recon ran this extraction)"
    fi
fi

# ---------------------------------------------------------------------------
# Check 2: Positive denylist scan — leaked org identifiers (the core fix).
# ---------------------------------------------------------------------------
if [ -d "$STARTER" ]; then
    if [ ! -f "$DENYLIST" ]; then
        fail "denylist not found: $DENYLIST"
    else
        # Strip comments and blank lines from the denylist before feeding patterns.
        dl_hits="$(grep -rnIiE -f <(grep -vE '^[[:space:]]*#|^[[:space:]]*$' "$DENYLIST") "$STARTER" 2>/dev/null || true)"
        dl_real="$dl_hits"; dl_waived=""
        if [ -n "$dl_hits" ] && [ -n "$WAIVER_PATTERNS" ]; then
            dl_waived="$(printf '%s\n' "$dl_hits" | grep -iEf <(printf '%s\n' "$WAIVER_PATTERNS") || true)"
            dl_real="$(printf '%s\n' "$dl_hits" | grep -ivEf <(printf '%s\n' "$WAIVER_PATTERNS") || true)"
        fi
        if [ -n "$dl_real" ]; then
            fail "denylisted org identifier(s) leaked into starter/:"
            echo "$dl_real" | sed 's/^/         /'
        else
            pass "no (non-waived) denylisted org identifiers in starter/"
        fi
        if [ -n "$dl_waived" ]; then
            warn "$(printf '%s\n' "$dl_waived" | grep -c .) denylist hit(s) WAIVED per .verify-waivers (see AUDIT-MANIFEST)"
        fi
    fi
fi

# ---------------------------------------------------------------------------
# Check 3: PORTING placeholder reconciliation — no orphan placeholders.
#   Every {{TOKEN}} used in starter/ must be documented in PORTING.md.
# ---------------------------------------------------------------------------
if [ -d "$STARTER" ] && [ -f "$PORTING" ]; then
    starter_tokens="$(grep -rohIE '{{[A-Z0-9_]*}}' "$STARTER" 2>/dev/null | sort -u || true)"
    porting_tokens="$(grep -ohE '{{[A-Z0-9_]*}}' "$PORTING" 2>/dev/null | sort -u || true)"
    orphans="$(comm -23 <(printf '%s\n' "$starter_tokens" | sed '/^$/d') \
                        <(printf '%s\n' "$porting_tokens" | sed '/^$/d') || true)"
    if [ -n "$orphans" ]; then
        fail "starter/ placeholder(s) not documented in PORTING.md (orphans):"
        echo "$orphans" | sed 's/^/         /'
    else
        pass "all starter/ placeholders are documented in PORTING.md"
    fi
fi

# ---------------------------------------------------------------------------
# Check 4: Inline-secret scan over starter/ AND verbatim/ (if present),
#   plus a hard fail on any committed .env (not .env.example) file.
# ---------------------------------------------------------------------------
SECRET_RE='[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}|eyJ[A-Za-z0-9_-]+|gh[pousr]_[A-Za-z0-9]+|xox[a-zA-Z]-[A-Za-z0-9-]+'
secret_targets=()
[ -d "$STARTER" ]  && secret_targets+=("$STARTER")
[ -d "$VERBATIM" ] && secret_targets+=("$VERBATIM")

if [ ${#secret_targets[@]} -gt 0 ]; then
    sec_hits="$(grep -rnoIE "$SECRET_RE" "${secret_targets[@]}" 2>/dev/null || true)"
    sec_real="$sec_hits"; sec_waived=""
    if [ -n "$sec_hits" ] && [ -n "$WAIVER_PATTERNS" ]; then
        sec_waived="$(printf '%s\n' "$sec_hits" | grep -iEf <(printf '%s\n' "$WAIVER_PATTERNS") || true)"
        sec_real="$(printf '%s\n' "$sec_hits" | grep -ivEf <(printf '%s\n' "$WAIVER_PATTERNS") || true)"
    fi
    [ -n "$sec_waived" ] && warn "$(printf '%s\n' "$sec_waived" | grep -c .) inline-secret hit(s) WAIVED per .verify-waivers (see AUDIT-MANIFEST)"
    if [ -n "$sec_real" ]; then
        fail "inline secret(s) detected (GUID/JWT/gh-token/slack-token):"
        echo "$sec_real" | sed 's/^/         /'
    else
        pass "no inline secrets in starter/ + verbatim/"
    fi
fi

# Any real .env file anywhere in the kit is a hard fail (.env.example is fine).
env_files="$(find "$KIT" -type f -name '.env*' ! -name '.env.example' 2>/dev/null || true)"
if [ -n "$env_files" ]; then
    fail "committed .env file(s) present in kit:"
    echo "$env_files" | sed 's/^/         /'
else
    pass "no committed .env files in kit"
fi

# ---------------------------------------------------------------------------
# Check 5: Syntax gate — bash -n for shell, py_compile for python.
#   Skip (WARN) if the relevant interpreter is missing.
# ---------------------------------------------------------------------------
if [ -d "$STARTER" ]; then
    have_bash=1; command -v bash >/dev/null 2>&1 || have_bash=0
    have_py=1;   command -v python3 >/dev/null 2>&1 || have_py=0
    syntax_fail=0; checked=0

    while IFS= read -r f; do
        [ -z "$f" ] && continue
        first_line="$(head -n1 "$f" 2>/dev/null || true)"
        kind=""
        case "$f" in *.sh) kind=sh ;; *.py) kind=py ;; esac
        [ -z "$kind" ] && [[ "$first_line" =~ ^#\!.*sh ]] && kind=sh
        [ -z "$kind" ] && [[ "$first_line" =~ ^#\!.*python ]] && kind=py

        if [ "$kind" = sh ]; then
            if [ "$have_bash" -eq 0 ]; then warn "skipped shell syntax check (bash missing): $f"
            elif err="$(bash -n "$f" 2>&1)"; then checked=$((checked + 1))
            else fail "shell syntax error in $f"; echo "$err" | sed 's/^/         /'; syntax_fail=1; fi
        elif [ "$kind" = py ]; then
            if [ "$have_py" -eq 0 ]; then warn "skipped python syntax check (python3 missing): $f"
            elif err="$(python3 -m py_compile "$f" 2>&1)"; then checked=$((checked + 1))
            else fail "python syntax error in $f"; echo "$err" | sed 's/^/         /'; syntax_fail=1; fi
        fi
    done < <(find "$STARTER" -type f 2>/dev/null)

    if [ "$syntax_fail" -eq 0 ] && [ "$checked" -gt 0 ]; then
        pass "syntax OK ($checked shell/python file(s))"
    elif [ "$syntax_fail" -eq 0 ]; then
        warn "no shell/python files found to syntax-check"
    fi
fi

# ---------------------------------------------------------------------------
# Check 6: PORTING completeness — must have Caveats + Provenance/honesty.
# ---------------------------------------------------------------------------
if [ -f "$PORTING" ]; then
    porting_ok=1
    if ! grep -qi 'caveat' "$PORTING"; then
        fail "PORTING.md lacks a Caveats section"
        porting_ok=0
    fi
    if ! grep -qiE 'provenance|honest' "$PORTING"; then
        fail "PORTING.md lacks a Provenance/honesty section"
        porting_ok=0
    fi
    [ "$porting_ok" -eq 1 ] && pass "PORTING.md has Caveats + Provenance/honesty sections"
fi

# ---------------------------------------------------------------------------
# Check 7: Dangling handoff — WARN-list /use-* or /TAM-* skill references.
# ---------------------------------------------------------------------------
if [ -d "$STARTER" ]; then
    handoffs="$(grep -rnoIE '/(use|TAM)-[a-zA-Z-]+' "$STARTER" 2>/dev/null | sort -u || true)"
    if [ -n "$handoffs" ]; then
        warn "dangling skill handoff reference(s) in starter/ (decide inline/stub/bundle):"
        echo "$handoffs" | sed 's/^/         /'
    fi
fi

# ---------------------------------------------------------------------------
# Check 8 (optional): --smoke — suggest a stdlib-only smoke command.
#   Never executes network/auth tools; only prints a suggestion.
# ---------------------------------------------------------------------------
if [ "$SMOKE" -eq 1 ]; then
    EX_DIR="$KIT/templates/examples"
    if [ -d "$EX_DIR" ]; then
        tool="$(find "$STARTER" -type f \( -name '*.py' -o -name '*.sh' \) 2>/dev/null | head -n1 || true)"
        if [ -n "$tool" ]; then
            echo "[SMOKE] examples present; suggested dry-run (review before executing):"
            case "$tool" in
                *.py) echo "         python3 \"$tool\" --help   # using fixtures under $EX_DIR" ;;
                *)    echo "         bash \"$tool\" --help       # using fixtures under $EX_DIR" ;;
            esac
        else
            echo "[SMOKE] examples dir present but no stdlib-only tool found to suggest"
        fi
    else
        echo "[SMOKE] no templates/examples/ dir — nothing to smoke-test"
    fi
fi

# ---------------------------------------------------------------------------
# Final summary — fail-closed.
# ---------------------------------------------------------------------------
echo "verify-kit: ${PASSED} passed, ${FAILED} failed, ${WARNINGS} warnings"

if [ "$FAILED" -gt 0 ]; then
    exit 1
fi
exit 0
