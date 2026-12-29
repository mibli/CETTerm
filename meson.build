project('CETTerm',
  meson_version: '>=1.3.0',
  subproject_dir: 'external',
)

source_root = meson.project_source_root()
bash = find_program('bash', native: true)
archive_script = files('tools/archive.sh')
mod_dir = 'bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm'

# A Lua-only experiment: don't require a C++ toolchain before we have a native target.
probe_sources = files(mod_dir / 'init.lua',
  'external/DumbLuaParser/dumbParser.lua',
  'external/DumbLuaParser/LICENSE.txt')
custom_target('package',
  input: probe_sources,
  output: 'CETTerm-probe.zip',
  command: [bash, archive_script, '-t', '@OUTPUT@',
    '-a', '@INPUT0@:' + (mod_dir / 'init.lua') + '+0644',
    '-a', '@INPUT1@:' + (mod_dir / 'dumbParser.lua') + '+0644',
    '-a', '@INPUT2@:' + (mod_dir / 'licenses/DumbLuaParser-LICENSE.txt') + '+0644'],
  depend_files: archive_script,
  build_by_default: false,
)

subdir('tools')
