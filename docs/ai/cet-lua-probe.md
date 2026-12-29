# CET Lua integration probe [Temporary]

## Scope

Source reference: CET v1.40.0 (`b96096cba5f31f6d941d7204c8a0fe02a5ab2660`).
Runtime validation: user-provided 2026-12-29 game logs, CET v1.39.2 [HEAD], Lua 5.1
(CET's LuaJIT-compatible language version), Game version 3.0.88.65183.
The host fixture check also ran under Lua 5.3. No CET internals, native transport,
history mutation, or arbitrary external input are involved in this probe.

## Runtime evidence

- CET reported `Mod CETTerm loaded!` and the probe ran during initialization.
- The probe was rerun from the original CET console with
  `GetMod("CETTerm").run()`, with the same results.
- The probe's public Lua `print` output appeared in the original console and
  shared scripting.log. CETTerm.log was empty, as expected for this logger.
  This confirms output forwarding is possible, not that every native log event
  is capturable or that log-file tailing is suitable for response transport.
- The first onUpdate was observed. After the user closed and reopened the CET
  overlay, the probe reported `onUpdate observed after overlay close`.
  This establishes delivery after the close event, not continuous delivery during
  all loading, pause, or shutdown states.
- The user log reported thread ID 460 for onInit, and 360 for initial mod
  loading, onUpdate, and a manual run. These are observed IDs for one session,
  not a guarantee of thread affinity across all CET callbacks.

## Compared API visibility

The mod probe and original console (sandbox 0) reported the following types:

| API | Mod sandbox | Sandbox 0 |
| --- | --- | --- |
| Game | userdata | userdata |
| TweakDB | userdata | userdata |
| GameOptions | table | table |
| GetMod | function | function |
| NewObject | function | function |
| GetSingleton | function | function |
| Override | function | function |
| Observe | function | function |
| ObserveBefore | function | function |
| ObserveAfter | function | function |
| ImGui | table | table |
| print | function | function |
| loadstring | function | nil |

All 12 shared API types match. The mod also exposes sandboxed loadstring.
Type visibility is not proof of exhaustive behavioral parity; variables and
functions defined interactively in the two environments are not synchronized.

## DumbLuaParser

Dependency: 2.3.0, commit `7adf5b3a06ed5e7a336df3d7682c300a183196b7`.
The parser loaded in the actual CET mod sandbox without modification.

| Fixed fixture | Equivalent evaluated value | Single line after serialization |
| --- | --- | --- |
| Line comment | yes | yes |
| Indented long string | yes | yes |
| Escaped whitespace | yes | yes |

Original and compact text were evaluated only for the fixed, harmless probe
fixtures. The production history adapter must preserve original commands and
must not execute user input merely to validate or serialize it. Failed or
multiline conversions must not be blindly exported. No history was written.

## Reflection and optional completion

In the original console, the user ran:

```lua
local d = DumpType("PlayerPuppet", false); print(type(d)); print(pcall(function() return d.functions end))
print(tostring(DumpType("PlayerPuppet", false)):sub(1, 600))
```

The first command printed `userdata` and `true nil`. The latter produced
a textual descriptor containing class name and method signatures, including
`IsPlayer() => (Bool)` and `GetPS() => (handle:PlayerPuppetPS)`.
Thus the tested structured member is not exposed, but the diagnostic text
contains useful return-type information. The source reference is
[CET v1.39.2 Type.cpp](https://github.com/maximegmd/CyberEngineTweaks/blob/v1.39.2/src/reverse/Type.cpp)
and the descriptor binding in
[Scripting.cpp](https://github.com/maximegmd/CyberEngineTweaks/blob/v1.39.2/src/scripting/Scripting.cpp).

Completion is an optional future feature, independent of transport and execution.
Resolve candidates using metadata and statically known or existing safe values;
never invoke a candidate or user/game function, evaluate arbitrary expressions,
or instantiate objects merely to obtain completions. Match declared return
types for chains; if information is unavailable, stop and let users explicitly
create or obtain the objects in their own commands. Prefer authoritative
structured RTTI metadata over parsing diagnostic text or maintaining game lists.

## Decision and remaining work

Proceed with an installed, unmodified CET and its public mod interfaces;
sandbox 0 access and private hooks are not needed for the observed use cases.
Own command results and persistence independently. CET output forwarding and
history import/export are optional; do not tail its logs or edit its live
persistent state. Native transport, request/result ownership, and production
execution policy are not implemented or validated yet. No RTTI completion
interface is implemented. No third-party Nexus mod code was copied.
