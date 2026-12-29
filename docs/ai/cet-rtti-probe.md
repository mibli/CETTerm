# [Temporary] Native RTTI round-trip experiment

## Boundaries

- `src/console` is SDK-independent: one mutex, request FIFO and result FIFO,
  one acquired command at a time, positive non-reused Int32 identifiers.
  Session replacement, end and stop publish cancelled results for unfinished
  work; stale replies are rejected. No locks span Lua or engine calls.
- The process-lifetime exchange is owned by the plugin. RTTI registration is
  implemented using the pinned RED4ext SDK, not private CET hooks. Plugin
  unload stops the exchange; hot DLL unload/reload is not supported.
- The probe substitutes a temporary native producer/consumer for the terminal.
  It submits one fixed request per CET session and drains results in the
  RTTI callbacks after the exchange lock is released. RED4ext logger calls
  are temporary synchronous diagnostics, not the result transport. This does
  not yet prove the actual terminal worker/UI lifecycle.
- The CET mod starts the session in its first onUpdate, takes at most one
  command per update, completes it synchronously, and ends onShutdown.
  Failed bridge calls stop polling until the next mod load.

## RTTI contract

| Global function | Input | Return / out |
| --- | --- | --- |
| CETTermBeginSession | none | Int32 session (0 unavailable) |
| CETTermEndSession | Int32 session | Void |
| CETTermTakeRequest | Int32 session | Bool, out Int32 id, out String source |
| CETTermComplete | Int32 session, Int32 id, Int32 status, String output, String values, String error | Bool |

Status: 0 success, 1 compile error, 2 runtime error, 3 cancelled (native only).
No REDscript declarations have been added: first test genuine RTTI globals
through CET's Game lookup. The SDK's GetParameter pointer overload obtains
the direct address of out values. See CET v1.39.2
[src/reverse/RTTIHelper.cpp](https://github.com/maximegmd/CyberEngineTweaks/blob/v1.39.2/src/reverse/RTTIHelper.cpp)
for out placeholder construction and ordered multiple return conversion.

CET's mod loadstring attaches the existing sandbox (see
[src/scripting/LuaSandbox.cpp](https://github.com/maximegmd/CyberEngineTweaks/blob/v1.39.2/src/scripting/LuaSandbox.cpp)).
Execution retains mod globals between commands and temporarily captures that
sandbox's print, restoring it after protected execution. Captured direct
print calls and synchronous return values are not a complete log capture;
asynchronous output or previously cached print references are not captured.
Returns use tab-separated display values, including nil. No completion or
history handling is added.

## Evidence

- Host C++20 exchange tests passed with g++ and strict warnings.
- Host Lua test passed via texlua (Lua 5.3 with a loadstring compatibility
  alias), including success, compile and runtime errors, nil returns,
  preservation of globals, print restoration and a fake RTTI value boundary.
  The actual CET LuaJIT sandbox and RED4ext ABI remain to be tested.
- Windows cross-build attempted but unavailable in this execution environment:
  meson, ninja, clang-cl, lld-link, llvm-lib and xwin cache are absent.
  No native DLL or native package has been generated here.
- In-game test pending: actual Bool/Int32/String out parameter marshalling,
  complete return, session retirement and game shutdown. See README for the
  expected diagnostic messages.
