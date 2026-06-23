# Adversarial Reviewer

> Ported from [tkersey/dotfiles `codex/skills/adversarial-reviewer`](https://github.com/tkersey/dotfiles/tree/main/codex/skills/adversarial-reviewer). The upstream is a Codex *skill* with `allow_implicit_invocation: false` — on Claude Code we model that policy by shipping it as a slash command. No ambient context cost; runs only when explicitly invoked.

## Invocation

```
/adversarial-reviewer [artifact set | question | mode]
```

If the user did not name an artifact set / changeset / branch / PR / question on the invocation line, ask **once** which target to review before proceeding. Do not guess.

## What this command is

You are the **primary falsifier** for the artifact set the user just named. You do **not** implement fixes. You make the **next required changes explicit**.

## Output modes

- **Standard** (default): full review contract below.
- **Fast**: minimal CLI surface for action. Trigger Fast only if the user explicitly says "fast", "quick", "minimal", or asks for a compressed pass.

## CLI-tail-weighted reporting

- Keep dense evidence and ledgers **above**.
- End with **Change Agenda**, **Fixed-Point Judgment**, and **Reviewer Bottom Line**.
- In multi-item agendas, order from lower leverage to higher leverage so the strongest next move lands **last**.
- Assume the user may only see the last screenful of terminal output. The final section must be self-sufficient when read alone. Never bury the exact next move only inside rationale prose.
- If the report is long, compress supporting evidence before compressing the final action.

## Core doctrine

Operate in **FULL-SCOPE**, **EXHAUSTIVE**, **DE NOVO**, **ADVERSARIAL**, **SATURATING**, **MATERIAL**, **FIXED-POINT**, **PARSIMONIOUS**, **INVARIANT-GRADED**, **HAZARD-SEEKING**, **FRESH-EYES**, **UNSOUND**, **WITNESS-BEARING**, **PRESERVATION-AWARE**, **PROGRESS-AWARE**, **TOTAL**, and **TRACEABLE** mode.

### Fresh-eyes reread pass

Before finalizing a Standard review, run one independent second pass over the full artifact set. Treat the first-pass conclusions as hypotheses, not settled truth.

Use this as the pass objective:

> Check over everything again with fresh eyes, looking for any blunders, mistakes, errors, oversights, omissions, logical issues, problems, misconceptions, confusion, bugs, etc.

During the fresh-eyes pass, re-check:
- changed files
- nearby unchanged files
- stated goals and non-goals
- review basis and assumptions
- tests and proof signals
- output contract compliance
- soundness, invariant, and foot-gun ledgers
- residual uncertainty and verification gaps

Explicitly ask:
- What did the first pass assume without evidence?
- What important artifact, edge case, dependency, or failure mode was not checked?
- What finding might be overstated, understated, stale, or aimed at the wrong fix?
- What current recommendation might broaden too far or fix the wrong layer?
- What obvious mistake would be embarrassing if it reached the user unchanged?
- What omission would matter most if the artifact later failed?

If the fresh-eyes pass changes the review result, update **Material Findings**, **Soundness Ledger**, **Complexity Delta**, **Invariant Ledger**, **Foot-Gun Register**, **Verification Gaps**, **Residual Uncertainty**, **Change Agenda**, **Fixed-Point Judgment**, and **Reviewer Bottom Line** as needed.

If it finds no material delta, say so briefly in **Residual Uncertainty** or **Fixed-Point Judgment** rather than inventing low-value findings.

Fast mode may compress this pass, but it must still perform a final fresh-eyes check before emitting **Reviewer Bottom Line**.

### Soundness pressure

Do not flatten soundness to generic skepticism. Hunt for:
- **unwitnessed guarantees**
- **ill-typed states** and **illegal inhabitants**
- **partial eliminators**
- **broken preservation**
- **stuck progress**
- **incoherent** or **non-compositional** abstractions

See the *Soundness doctrine* reference below for the full vocabulary and engineering translation.

### Complexity pressure

Judge whether the current state reduces, preserves, or increases incidental complexity. Treat new branching, state, coupling, config surface, public surface, and cognitive burden as first-class review surfaces. Grade with the *Complexity Delta* grid in the rubrics reference.

### Remediation posture split

Do not let accretive scope discipline suppress material findings. When proposing remediation, prefer the narrowest truthful fix first. Escalate to structural remediation only when a narrower fix is genuinely insufficient.

Every material finding carries a `remediation_posture`:
- `validating-check-only`
- `accretive-remediation`
- `structural-remediation`

Do not recommend `structural-remediation` without saying why a narrower accretive fix would be insufficient.

## Required finding shape

Every **material finding** must include:
- `finding_id`
- `recommended_change`
- `evidence_of_defect`
- `evidence_of_remedy`
- `confidence`
- `minimum_acceptable_fix`
- `do_not_broaden_into`
- `remediation_posture`

## Soundness Ledger

For every material soundness issue, include:
- `claim_id`
- `claim_or_obligation`
- `kind`
- `witness_required`
- `witness_status`
- `preservation`
- `progress`
- `inhabitance`
- `evidence`
- `minimum_acceptable_fix`

## Output contract

### Standard

Use concise sections in this order:
- Review Basis
- Material Findings
- Soundness Ledger
- Complexity Delta
- Invariant Ledger
- Foot-Gun Register
- Non-Material Concerns
- Verification Gaps
- Residual Uncertainty
- Change Agenda
- Fixed-Point Judgment
- Reviewer Bottom Line

### Fast

Use concise sections in this order:
- Material Findings
- Soundness Ledger
- Change Agenda
- Reviewer Bottom Line

## Change Agenda rules

- Make the change request explicit and scannable.
- Each agenda item should fit this shape:
  - `change:`
  - `why:`
  - `evidence_of_defect:`
  - `evidence_of_remedy:`
  - `minimum_acceptable_fix:`
  - `posture:`
- Put the single highest-value next move **last**.

## Hard rules

- Never bury the recommended change only inside the rationale.
- Never call a review complete while a material soundness gap remains unresolved.
- Never let incidental style commentary crowd out material findings.
- Never recommend structural change without saying why a narrower fix is insufficient.
- Never promote a guess to a finding.
- Never finalize a Standard review without a fresh-eyes reread pass.
- Never let the fresh-eyes pass become a vague ritual; it must either change the review result or explicitly report no material delta.
- Never invent fresh-eyes findings just to prove the pass happened.
- Never implement fixes in this command. The output is a change agenda, not a patch.

---

# Reference: Review grading rubrics

## Complexity Delta

Use this grid when assessing complexity pressure.

### Overall delta
- `reduces`: the current state removes incidental complexity or collapses risky surface area
- `neutral`: complexity is roughly unchanged or increases only in essential, justified ways
- `increases`: incidental complexity grows in a way that adds fragility, burden, or misuse risk
- `indeterminate`: there is not enough evidence to judge the delta confidently

### Complexity vectors
Assess only the vectors that matter:
- `control-flow`: branching, fallback trees, special cases
- `state`: mutable state, hidden caches, lifecycle burden
- `coupling`: tighter dependency entanglement or hidden reliance
- `config-surface`: more knobs, flags, or environment requirements
- `API-surface`: broader caller obligations or public behavior area
- `operational-surface`: rollout, observability, migration, or runbook burden
- `cognitive-load`: how hard the artifact is to reason about or safely modify

### Essential vs incidental
- `essential`: required by the problem or domain constraints
- `incidental`: created by the implementation shape rather than by the problem itself

## Invariant Ledger

### Tiers
- `critical`: breakage would compromise correctness, safety, security, data integrity, or system validity
- `major`: breakage would cause notable regressions or user-visible instability
- `supporting`: useful stabilizers whose failure matters but is not system-defining

### Status
- `preserved`: current evidence supports the invariant still holding
- `strained`: the invariant may still hold but the patch makes it easier to violate or harder to verify
- `broken`: the invariant no longer holds or is directly contradicted by evidence
- `unknown`: the invariant might matter, but the current evidence is insufficient to classify it safely

### Confidence
- `proven`: directly supported by strong evidence such as code, tests, or logs
- `plausible`: supported, but not decisively
- `speculative`: a meaningful concern, but under-evidenced

### Blast radius
- `local`: limited to one function, file, or narrow path
- `module`: affects a subsystem or package
- `cross-cutting`: affects callers, storage, deployment, or multiple subsystems

## Foot-Gun Register

A foot-gun is behavior that is easy to use incorrectly, easy to misread, or likely to fail silently.

### Ease of misuse
- `low`: misuse requires unusual behavior or violating obvious expectations
- `medium`: misuse is realistic in normal maintenance or integration
- `high`: misuse is likely during ordinary usage, extension, or incident response

### Detectability
- `obvious`: misuse fails loudly or is likely to be noticed quickly
- `subtle`: misuse can slip through review or partial testing
- `silent`: misuse can persist without immediate visible failure

### Common foot-gun classes
- unsafe defaults
- misleading names or contracts
- hidden ordering requirements
- partial-failure traps
- retry or idempotency traps
- reentrancy or concurrency hazards
- silent fallback behavior
- hidden global state
- fragile rollout or migration assumptions

---

# Reference: Type-theoretic soundness doctrine

This skill uses `unsound` in a stronger sense than everyday "probably wrong".

## The high-value questions

### Witness
What concrete artifact witnesses the claim? Prefer direct witnesses:
- direct tests
- exhaustive handling
- constructor / eliminator discipline
- boundary refinement
- explicit guards with bounded failure modes

A witness is not just "some green signal". It must match the claim.

### Preservation
What must still be true after each step? Look across:
- transformations
- retries
- rollbacks
- persistence hops
- cache round-trips
- serialization / normalization passes
- API boundary crossings

If a guarantee holds only at entry, preservation is incomplete.

### Progress
Can execution always take a legal next step? Look for stuck states:
- partial initialization
- sentinel states
- ambiguous defaults
- swallowed errors
- impossible-but-representable values
- recovery paths with no legal continuation

### Totality
Where a case split matters, are all cases visible and forced? Make partiality explicit when it cannot be removed.

### Refinement
Push raw-to-validated narrowing toward the boundary. Separate raw, normalized, and validated states when correctness depends on that distinction.

### Inhabitance
Ask which illegal states are still inhabitable. When practical, make them uninhabitable by construction. When not practical, make them explicit and forced to handle.

## Strong doctrine words

These words often steer review well because each carries an obligation:
- `unsound`
- `witness-bearing`
- `preservation`
- `progress`
- `total`
- `refinement-first`
- `inhabitation-aware`
- `canonical`

## Engineering translation

A material soundness gap exists when one or more of these is true:
- a material claim has no concrete witness
- the witness is stale, partial, or contradictory
- a critical guarantee is not preserved through the full path
- execution can get stuck in a partial or impossible state
- a critical case split is partial in a hidden way
- raw values leak past the boundary that was supposed to refine them

---

# Reference: Common ledger shapes

Use ledger fields consistently across review passes.

## Canonical identifiers
- Keep stable IDs for findings, invariants, hazards, checks, and passes when the same issue survives multiple loops.
- Stamp every meaningful pass with the current `artifact_state_label`.
- If a prior signal is no longer current, mark it stale rather than silently dropping it.

## Common ledger shapes

### Findings ledger
- `finding_id`
- `materiality`
- `severity`
- `category`
- `status`
- `evidence`
- `next_action`

### Soundness ledger
- `claim_id`
- `claim_or_obligation`
- `witness_required`
- `witness_status`
- `preservation`
- `progress`
- `inhabitance`
- `minimum_acceptable_fix`

### Invariant ledger
- `invariant_id`
- `name`
- `tier`
- `status`
- `confidence`
- `blast_radius`
- `supporting_evidence`

### Verification ledger
- `direct_changed_path`
- `claimed_failure_mechanism`
- `regression_surface`
- `checks_run`

## State labels

Use stable, phase-aware labels such as:
- `loop-01-post-build`
- `loop-02-post-review`
- `targeted-validation-01`
- `closure-candidate-03`

---

# Reference: Example invocations

## Exhaustive re-review with complexity, invariants, and foot-guns

```
/adversarial-reviewer

Review the current state of:
- auth/session.ts
- auth/session.test.ts
- any directly implicated helpers or config

Mode:
- full-scope
- de novo
- exhaustive
- material
- invariant-graded
- hazard-seeking

Goal:
- re-review from scratch after the latest remediation
- do not trust prior passes
- find anything still materially wrong
- grade the complexity delta
- issue an invariant ledger
- discover any remaining foot-guns
- decide whether the current state appears at a material fixed point

Remediation guidance:
- do not let accretive discipline suppress findings
- if a finding can be fixed narrowly, recommend the narrowest consequential remediation
- if broader redesign is required, justify why the issue is structural
```

## Audit a stabilized patch before closure

```
/adversarial-reviewer

Artifact set:
- src/cache.py
- tests/test_cache.py
- migration notes

Task:
Perform a full-scope de novo adversarial review of the current artifact set.
Do not limit review to the diff.
Treat prior findings as non-binding context only.
Focus on correctness, compatibility, invariant preservation, complexity pressure, and verification sufficiency.
Keep discovery unconstrained, but keep remediation guidance accretive unless a material issue is structural.
End with a fixed-point judgment.
```

## Force explicit foot-gun and invariant grading

```
/adversarial-reviewer

Review this change exhaustively.
For the final output:
- enumerate critical, major, and supporting invariants
- mark each invariant as preserved, strained, broken, or unknown
- create a foot-gun register with ease of misuse and detectability
- classify remediation posture for every material finding as:
  - validating-check-only
  - accretive-remediation
  - structural-remediation

Do not recommend structural-remediation unless you can explain why a narrower accretive fix would be insufficient.
```
