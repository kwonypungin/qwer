# AGENTS.md - scripts/

## OVERVIEW
Core TypeScript automation logic for Playwright-based Naver Blog uploading and archaeological data processing. This module handles browser automation, session management, and content optimization.

## STRUCTURE
- `archeo_system.ts`: Orchestrates the complete discovery-to-upload cycle.
- `naver_uploader.ts`: Low-level Playwright implementation for Naver Blog interaction.
- `test_run.ts`: Entry point for testing automation flows.

## WHERE TO LOOK
- `ArcheoAutomationSystem`: Main coordinator class in `archeo_system.ts`.
- `NaverArcheoUploader`: Browser automation core (Warning: Currently duplicated).
- `./data/`: Directory for persistent session storage (auth states).

## CONVENTIONS
- **Async/Await**: All browser operations MUST use async/await. Ensure proper Promise handling.
- **Type Safety**: Use strict interfaces for discovery data and blog posts.
- **Session Management**: Utilize `storageState` for persistent authentication.
- **Selector Stability**: Prefer robust CSS selectors or ARIA roles for Playwright.

## ANTI-PATTERNS
- **No console.log**: Use a proper logging utility or `debug` module for internal state.
- **No Duplication**: Do NOT duplicate `NaverArcheoUploader`. Centralize core logic.
- **No any types**: Avoid `any` for `browser` or `data` objects. Define explicit types/interfaces.
- **Hardcoded Paths**: Avoid hardcoding `./data/` paths; use configuration or environment variables.
- **Implicit Waits**: Use `waitForSelector` or `waitForURL` instead of static timeouts.
