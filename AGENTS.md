# PROJECT KNOWLEDGE BASE

**Generated:** 2026-01-10
**Branch:** main

## OVERVIEW
Hybrid AI Automation System: **TypeScript (Playwright)** for web orchestration + **Python (FLUX)** for generative AI. Includes **RobloxKingdom** Lua game project. Governed by **Conductor TDD** framework.

## STRUCTURE
```
./
├── scripts/          # Playwright automation (Naver uploader, orchestrator)
├── conductor/        # TDD workflow, tracks, style guides
├── prompts/          # CoT prompts for content optimization
├── data/             # Auth states, persistent storage
└── RobloxKingdom/    # Roblox game (Lua/Knit framework)
```

## WHERE TO LOOK

| Task | Location | Notes |
|------|----------|-------|
| TDD workflow | `conductor/workflow.md` | RED→GREEN→REFACTOR cycle |
| Web automation | `scripts/archeo_system.ts` | Main orchestration |
| Style guides | `conductor/code_styleguides/` | Language-specific |
| Roblox game | `RobloxKingdom/` | Knit framework, Rojo project |
| Track status | `conductor/tracks.md` | Task progress |

## CONVENTIONS (TDD Strict)

- **Phase Enforcement**: `🔴 RED → 🟢 GREEN → 🔵 REFACTOR → ✋ Quality Gate`
- **Commits**: `type(track_id): emoji description` (e.g., `feat(T1): 🟢 Add uploader`)
- **Separation**: Browser logic (TS) ↔ AI modeling (Python) decoupled
- **Quality Gate**: Coverage ≥80%, Lint, Type check, Security scan

## ANTI-PATTERNS

| Pattern | Why Forbidden |
|---------|---------------|
| Code First | Implement before failing test in RED phase |
| Implicit State | Hardcoding credentials (use `data/` or `.env`) |
| Platform Bloat | Mixing Playwright into Python AI scripts |
| Skipping Gates | Completing task without Quality Gate verification |
| `any` types | Use explicit interfaces for browser/data objects |

## COMMANDS

```bash
# Test
npm test                    # All tests
npm run test:unit           # Unit only
npm run test:coverage       # Coverage report

# Lint/Format
npm run lint && npm run format

# Conductor
/conductor-newTrack         # Create new track
/conductor-implement        # TDD implementation
/conductor-status           # Progress check
/tdd                        # Activate TDD mode
```

## TECH STACK

| Domain | Technology |
|--------|------------|
| Language | TypeScript 5.x, Python, Lua |
| Runtime | Node.js 20.x LTS |
| Browser | Playwright |
| Test | Jest/Vitest, Playwright |
| Roblox | Rojo, Knit, ProfileService |
