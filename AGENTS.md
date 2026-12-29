# Project Rules & Code Style

## Working Style

- **KISS First:** Treat CETTerm as a community passion project. Prefer small, direct
  changes over speculative abstractions, unnecessary wrappers, or deep inheritance.
- Document only what is needed: boundary contracts, non-obvious engine behavior,
  build instructions, and decisions that affect upstream adoption.

## CET Integration & Architectural Boundaries

- CETTerm extends an installed, unmodified Cyber Engine Tweaks (CET); it is not
  a fork or a replacement for CET. Pin upstream references under `external/`
  when needed. Do not import CET wholesale into CETTerm's source tree.
- Prefer supported CET mod interfaces and reuse its Lua VM, exposed game APIs,
  and scripting lifecycle. Verify command/API compatibility with the original
  console; do not unnecessarily restrict the supported CET API surface.
- CETTerm owns its command evaluation context, multiline editor, results,
  output, and history. It need not execute in sandbox 0 or reproduce CET's
  private state. Do not synchronize Lua globals between sandboxes.
- Optional output forwarding may use CET's existing logger. Do not consume CET
  log files as a command result transport or attempt to correlate their entries.
- History is owned by CETTerm. Optionally import CET's persisted history at
  startup and export compatible commands after CET releases ownership. Never
  edit its persistent state while CET is running. Preserve original multiline
  input; use Lua-aware serialization for single-line export and skip commands
  that cannot be safely converted. Do not optimize or rename user code.
- Keep native transport independent of CET, Lua, and REDengine internals.
  Exchange owned requests and results through a narrow integration boundary.
  The original CET console must remain functional independently.
- Prefer composition and concrete shared operations. Do not introduce an
  inheritance hierarchy or abstraction solely for hypothetical future consumers.
- Use root `src/` for C++ and root `bin/` and `r6/` for game-relative runtime
  files when needed. Keep external source and dependencies under `external/`.
- Preserve copyright notices and applicable licenses for adopted code. Record
  its origin and pinned revision; include required notices in distributions.

## State, Concurrency & Lifecycle

- Confine CET, Lua, and live engine access to verified execution contexts.
  Transport I/O must not directly invoke Lua or game APIs from background threads.
- Never block an engine or CET execution context on transport I/O. Do not hold
  transport locks across CET calls or consumer callbacks.
- Prefer existing CET callbacks and lifecycle events over new polling loops.
  Invalidate pending work on reset or shutdown before destroying resources.
- Exchange owned values across thread boundaries; do not transfer borrowed Lua
  values or engine object pointers.
- Do not use raw offsets, signature scanning, undocumented layouts, or private
  CET hooks without prior architectural review.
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

- Preserve upstream conventions in any adopted CET code. Keep new CETTerm
  source consistent, descriptive, and independently maintainable.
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
- Reuse SkinShaker's generic tooling and existing xwin cache where appropriate,
  not its project-specific dependencies or build structure.
- Add dependencies only when justified and pin them. Use `external/` for third-party
  source; package only what CETTerm requires. CET is an installation prerequisite,
  not a bundled build target.
- Use concise Bash scripts for procedural tasks. Introduce Python only when it
  materially reduces complexity.
- Verify builds locally. CI, if introduced, runs on pull requests rather than
  routine commits.
- Format, lint, and analyze CETTerm changes using relevant tools (clang-format,
  clang-tidy, StyLua, lua-language-server, redscript-cli). Avoid broad formatting
  or unrelated lint fixes to upstream sources.
- Record the targeted CET version for compatibility. Agree on a CETTerm revision
  suffix and version generation before changing release metadata.
