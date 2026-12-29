# Project Rules & Code Style

## Working Style

- **KISS First:** Treat CETTerm as a community passion project. Prefer small, direct
  changes over speculative abstractions, unnecessary wrappers, or deep inheritance.
- Document only what is needed: boundary contracts, non-obvious engine behavior,
  build instructions, and decisions that affect upstream adoption.

## Upstream CET & Architectural Boundaries

- CETTerm extends Cyber Engine Tweaks (CET). Preserve the upstream source layout,
  naming, formatting, build inputs, and dependency revisions wherever practical.
- Establish an unmodified, identifiable CET baseline before applying CETTerm
  changes. Keep upstream imports, build adaptation, refactoring, and feature
  changes in distinct commits. Preserve upstream license and attribution files.
- Keep upstream-facing changes small and easy to adopt when CET is updated.
  Do not reformat, rename, or restructure unrelated upstream code.
- Reuse CET's existing console command execution, Lua VM, scripting lifecycle,
  output, logging, and history. Do not duplicate these facilities.
- Keep native transport independent of CET, Lua, and REDengine internals.
  Integrate it through a narrow console-facing boundary; keep the existing
  in-game console functional.
- Prefer composition or extraction of an existing shared operation when that
  minimizes changes. Do not introduce an inheritance hierarchy or a public
  abstraction solely for hypothetical future transports.
- Use root `src/` for C++ and root `bin/` and `r6/` for game-relative runtime
  files when needed. Preserve upstream directories such as `vendor/` and
  `scripts/`; introduce other directories only when they serve a concrete need.

## State, Concurrency & Lifecycle

- Confine CET, Lua, and live engine access to verified execution contexts.
  Transport I/O must not directly invoke Lua or game APIs from background threads.
- Never block an engine or CET execution context on transport I/O. Do not hold
  transport locks across CET calls or consumer callbacks.
- Prefer existing CET callbacks and lifecycle events over new polling loops.
  Invalidate pending work on reset or shutdown before destroying resources.
- Exchange owned values across thread boundaries; do not transfer borrowed Lua
  values or engine object pointers.
- Retain upstream engine-integration mechanisms as part of the baseline. Do not
  add raw offsets, signature scanning, undocumented layouts, or new low-level
  hooks for CETTerm without prior architectural review.
- Keep command execution local by default; review transport access and trust
  boundaries before exposing any command endpoint.

## Implementation and Review Workflow

- Discuss architectural decisions, affected interfaces, method signatures,
  responsibilities, and data ownership with the project owner before committing.
  A full implementation diff is not required unless requested.
- Changes to AGENTS.md require a full proposed diff and explicit approval before
  committing.
- ChatGPT web agents should use the GitHub integration to publish commits and
  branch updates instead of `git push`.
- Prefer small, focused commits. No speculative legacy adapters or compatibility
  shims during development. Preserve existing upstream behavior unless explicitly
  changing it.
- Temporary diagnostic changes must be marked `[Temporary]` and must not silently
  become production dependencies. Discuss costly workarounds before adopting them.

## Naming, Code Clarity & Documentation

- Follow upstream CET's CODE_GUIDELINES.md, header conventions, and formatting
  when adapting or extending CET code. Do not impose SkinShaker conventions on it.
- Prefer descriptive names, concrete domain concepts, and plain functions where
  an object has no meaningful state. Avoid catch-all modules and junk-drawer names.
- Keep dependencies one-way; group files by domain or integration boundary
  rather than technical role. Avoid speculative generalization: extract shared
  contracts when there is a concrete need.
- Review header interfaces and ownership before implementing substantial changes.
  Document thread expectations and non-obvious side effects on new boundaries.
- Explain why non-obvious logic exists rather than repeating the code.

## Testing

- Unit test established, human-confirmed pure logic and mockable boundaries only.
  Do not mock out deep CET or REDengine internals or introduce tests that require
  a running game. Verify engine integration in-game instead.
- Do not unit test build, distribution, or packaging scripts. Keep such scripts
  small and verify their actual outputs.

## Build & Tooling

- Prefer Linux-first local cross-compilation with Meson, Ninja, clang-cl,
  lld-link, and xwin for the Windows x86-64 Microsoft C++ ABI.
- Retain upstream build files and dependency metadata as reference during build
  adaptation. Reuse SkinShaker's generic tooling and existing SDK cache where
  appropriate, not its project-specific dependencies or build structure.
- Retain CET's required dependencies and pinned versions from the selected baseline.
  Add new dependencies only when justified. If Meson needs a separate dependency
  directory, prefer `external/` without moving upstream `vendor/`.
- Use concise Bash scripts for procedural tasks. Introduce Python only when it
  materially reduces complexity.
- Verify builds locally. CI, if introduced, runs on pull requests rather than
  routine commits.
- Format, lint, and analyze CETTerm changes using relevant tools (clang-format,
  clang-tidy, StyLua, lua-language-server, redscript-cli). Avoid broad formatting
  or unrelated lint fixes to upstream sources.
- Preserve the upstream CET version and baseline identity. Agree on a CETTerm
  revision suffix and version generation before changing release metadata.
