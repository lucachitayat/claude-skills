export const meta = {
  name: 'recon-sweep',
  description: 'Fan out recon subagents over a question, refine on coverage gaps, merge into one synthesized envelope',
  phases: [
    { title: 'Plan',       detail: 'decompose the question into non-overlapping sub-scopes' },
    { title: 'Gather',     detail: 'parallel recon dispatch per sub-scope (schema-validated envelopes)' },
    { title: 'Refine',     detail: 're-dispatch recon on coverage gaps until covered or budget' },
    { title: 'Synthesize', detail: 'merge claims, annotate conflicts, one final envelope' },
  ],
}

// Shared recon envelope (mirrors references/output-envelope.md). schema => validated object back.
const ENVELOPE = {
  type: 'object',
  additionalProperties: true,
  properties: {
    mode: { type: 'string' },
    query: { type: 'string' },
    claims: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: true,
        properties: {
          text: { type: 'string' },
          confidence: { type: 'number' },
          support: { type: 'string' },
          sources: { type: 'array', items: { type: 'object', additionalProperties: true } },
        },
        required: ['text'],
      },
    },
    coverage: {
      type: 'object', additionalProperties: true,
      properties: {
        searched: { type: 'array', items: { type: 'string' } },
        covered:  { type: 'array', items: { type: 'string' } },
        gaps:     { type: 'array', items: { type: 'string' } },
      },
      required: ['gaps'],
    },
    conflicts: { type: 'array', items: { type: 'object', additionalProperties: true } },
    errors:    { type: 'array', items: { type: 'object', additionalProperties: true } },
  },
  required: ['mode', 'claims', 'coverage'],
}

const PLAN = {
  type: 'object', additionalProperties: true,
  properties: {
    mode: { type: 'string', description: 'code|files|web|research|vault|git' },
    subqueries: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: true,
        properties: { scope: { type: 'string' }, question: { type: 'string' } },
        required: ['question'],
      },
    },
  },
  required: ['mode', 'subqueries'],
}

// args: an object { question, mode, context, maxRounds }, OR a string — a plain question, OR a
// JSON-encoded object (some hosts stringify args before injecting them, so parse defensively).
let input = args || {}
if (typeof input === 'string') {
  const s = input.trim()
  if (s.startsWith('{')) { try { input = JSON.parse(s) } catch { input = { question: input } } }
  else { input = { question: input } }
}
const question = input.question || ''
const ctx = input.context || ''
// Depth presets scale effort to the research need: pass depth: 'quick' | 'normal' | 'deep'.
// Explicit maxRounds / refineWidth / maxRecons override the preset.
const DEPTHS = { quick: { rounds: 1, width: 2, cap: 4 }, normal: { rounds: 2, width: 2, cap: 8 }, deep: { rounds: 4, width: 3, cap: 16 } }
const depth = DEPTHS[input.depth] || DEPTHS.normal
const maxRounds = input.maxRounds || depth.rounds
const refineWidth = input.refineWidth || depth.width
const maxRecons = input.maxRecons || depth.cap
if (!question) { log('recon-sweep: no question provided (pass args: "<question>")'); return { error: 'no question' } }

const reconPrompt = (mode, q, scope) =>
  `MODE: ${mode}\nQUESTION: ${q}\n` +
  `CONTEXT: ${ctx}${scope ? `\nSCOPE: ${scope}` : ''}\n` +
  `BOUNDARIES: stay within this sub-scope; report anything out-of-scope you notice in coverage.gaps. Return the recon envelope.`

// ---- Plan -------------------------------------------------------------
phase('Plan')
const plan = await agent(
  `Decompose this research question into 2-5 NON-OVERLAPPING sub-scopes (avoid the narrow-decomposition trap — cover the whole question). Pick the single best recon mode for it.\n\nQUESTION: ${question}\nCONTEXT: ${ctx}`,
  { schema: PLAN, label: 'plan', phase: 'Plan' },
)
const mode = (input.mode || plan.mode || 'research').trim()
let targets = (plan.subqueries || []).map(s => ({ q: s.question, scope: s.scope || '' }))
if (targets.length === 0) targets = [{ q: question, scope: '' }]

// ---- Gather + Refine --------------------------------------------------
const allClaims = []
const seen = new Set()
const seenGaps = new Set()
// Dedup on locator when present; else on FULL text (don't collapse distinct claims sharing an 80-char prefix).
const key = c => {
  const loc = (c.sources && c.sources[0] && c.sources[0].locator) || ''
  return loc ? `${loc}::${(c.text || '').slice(0, 80)}` : `nolocator::${c.text || ''}`
}
const lowBudget = () => budget.total && budget.remaining() < 60_000
let actualRounds = 0
let reconCount = 0

for (let round = 0; round < maxRounds; round++) {
  if (targets.length === 0) break
  actualRounds++
  reconCount += targets.length
  const phaseName = round === 0 ? 'Gather' : 'Refine'
  log(`${phaseName} round ${round + 1}: ${targets.length} recon dispatch(es) (${reconCount}/${maxRecons} total)`)
  const envelopes = (await parallel(
    targets.map((t, i) => () =>
      agent(reconPrompt(mode, t.q, t.scope), {
        agentType: 'recon', schema: ENVELOPE,
        label: `recon:${mode}:${round + 1}.${i + 1}`, phase: phaseName,
      })),
  )).filter(Boolean)

  for (const env of envelopes) {
    for (const c of (env.claims || [])) {
      const k = key(c)
      if (!seen.has(k)) { seen.add(k); allClaims.push(c) }
    }
  }
  // collect fresh gaps → next round's targets
  const freshGaps = []
  for (const env of envelopes) {
    for (const g of ((env.coverage && env.coverage.gaps) || [])) {
      if (g && !seenGaps.has(g)) { seenGaps.add(g); freshGaps.push(g) }
    }
  }
  if (freshGaps.length === 0 || lowBudget() || reconCount >= maxRecons) {
    log(freshGaps.length === 0 ? 'coverage gaps empty — stopping'
        : reconCount >= maxRecons ? `recon cap (${maxRecons}) reached — stopping` : 'budget low — stopping')
    break
  }
  // Refine NARROWLY: at most refineWidth gaps/round, never exceeding the total recon cap. (Materiality-
  // judging each gap via an extra agent is a v2 nicety; deterministic caps bound effort now.)
  const room = Math.max(0, maxRecons - reconCount)
  targets = freshGaps.slice(0, Math.min(refineWidth, room)).map(g => ({ q: `Investigate this coverage gap from a prior recon round and report findings on it: ${g}`, scope: 'gap-driven follow-up' }))
}

// ---- Synthesize -------------------------------------------------------
// Intentionally a plain agent() (no agentType): this is a MERGE/RESHAPE of already-gathered claims,
// NOT a lens gather. The prompt forbids new gathering; the ENVELOPE schema guards the output shape.
phase('Synthesize')
log(`synthesizing ${allClaims.length} merged claims`)
const synthesis = await agent(
  `Merge the recon claims below into ONE final recon envelope answering the question. Do NOT gather new information or read files — only reshape/dedupe what is provided. Keep each claim's sources (claim-source mapping); where claims disagree, record a conflicts entry with attribution rather than dropping one; order by confidence (most decision-bearing first, one-line recap last). Set coverage.gaps to whatever the merged claims leave genuinely uncovered.\n\nQUESTION: ${question}\nMODE: ${mode}\nCLAIMS (JSON): ${JSON.stringify(allClaims).slice(0, 120_000)}`,
  { schema: ENVELOPE, label: 'synthesis', phase: 'Synthesize' },
)

return { question, mode, depth: input.depth || 'normal', rounds_run: actualRounds, max_rounds: maxRounds, recon_dispatches: reconCount, merged_claim_count: allClaims.length, envelope: synthesis }
