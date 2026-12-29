# CETTerm

A companion to an installed, unmodified Cyber Engine Tweaks. This initial
scaffold is a **[Temporary] Lua experiment**, not a functional terminal.

Target reference: CET v1.40.0 (`b96096cba5f31f6d941d7204c8a0fe02a5ab2660`).
No CET source, SDK, native DLL, transport, or history mutation is included.

## Local build

Requires Meson 1.3+, Ninja, Bash, Git (for development), and zip. The current
Lua-only probe requires no C++ compiler. Cross files and the generic archive
assembler are reused from the SkinShaker-C77 `feat-meson` branch; the compiler
cache override points to the existing xwin cache. No new dependency is required
for cross-compilation until a real native source target is added.

```sh
meson setup build/host
meson compile -C build/host package
```

The output is `build/host/CETTerm-probe.zip`. For the future Windows C++ build
configuration, use:

```sh
meson setup build/windows \
  --cross-file meson/windows-msvc.ini \
  --cross-file meson/container-xwin.ini
```

The second cross file is optional; without it the first uses `.tools/xwin`.
The current scaffold intentionally does not declare a C++ language or a native
target yet. No install or build step modifies the game.

## Validation

```sh
meson compile -C build/host check
meson compile -C build/host lint
meson compile -C build/host format
```

These targets require StyLua or lua-language-server. Formatting targets only
CETTerm's Lua, never the imported parser.

## In-game experiment

1. Extract the probe ZIP into the Cyberpunk installation directory, with CET
   already installed.
2. Launch the game or reload CET mods. Open the original CET console and inspect
   messages prefixed `[CETTerm probe]`.
3. Compare API types in the original console by entering:

   ```lua
   print(type(Game), type(TweakDB), type(GameOptions), type(GetMod), type(NewObject), type(GetSingleton), type(Override), type(Observe), type(ObserveBefore), type(ObserveAfter), type(ImGui), type(print), type(loadstring))
   ```

   The probe prints the same API types by name in its own sandbox. The
   presence/type of each API is preliminary evidence, not proof of full parity.
4. Verify that the probe's output arrives in the original CET console, and that
   DumbLuaParser loads. Each fixed fixture is evaluated before and after compact
   serialization. Only equal results with a single-line representation are
   considered export candidates. No CET history is changed.
5. Close the overlay and reopen it. The probe reports if an update occurred
   after the close event. Optionally rerun the probe from the CET console with
   `GetMod("CETTerm").run()`.

The fixed fixtures cover line comments, indentation and multiline string values,
and escaped whitespace. No user-supplied commands, network access, native
threads or persistent state changes are part of the probe.

Remove the CETTerm mod directory to uninstall this experiment.

## Third-party code

DumbLuaParser 2.3.0 is copied unchanged under `external/DumbLuaParser/`; see
its UPSTREAM.md and MIT license. The package carries its license alongside the
Lua file. No license for CETTerm's own source is selected by this scaffold.
