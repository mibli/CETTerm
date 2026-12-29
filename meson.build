project('CETTerm',
  meson_version: '>=1.3.0',
  subproject_dir: 'external',
  default_options: ['cpp_std=c++20'],
)

source_root = meson.project_source_root()
bash = find_program('bash', native: true)
archive_script = files('tools/archive.sh')
mod_dir = 'bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm'
plugin_dir = 'red4ext/plugins/CETTerm'

plugin_option = get_option('build_plugin')
build_plugin = plugin_option.enabled() or (plugin_option.auto() and host_machine.system() == 'windows')
build_tests = get_option('build_tests')

if build_tests and meson.is_cross_build()
  error('Run exchange tests in a native host build.')
endif
if build_plugin or build_tests
  add_languages('cpp', native: false, required: true)
  cpp = meson.get_compiler('cpp')
  if build_plugin and (host_machine.system() != 'windows' or host_machine.cpu_family() != 'x86_64' or cpp.get_argument_syntax() != 'msvc')
    error('CETTerm requires Windows x86-64 and the Microsoft C++ ABI. Use meson/windows-msvc.ini on Linux.')
  endif
  exchange_sources = files('src/console/Exchange.cpp')
endif

custom_target('editor',
  input: files(mod_dir / 'init.lua', mod_dir / 'execution.lua', mod_dir / 'history.lua', mod_dir / 'config.lua'),
  output: 'CETTerm-editor.zip',
  command: [bash, archive_script, '-t', '@OUTPUT@',
    '-a', '@INPUT0@:' + (mod_dir / 'init.lua') + '+0644',
    '-a', '@INPUT1@:' + (mod_dir / 'execution.lua') + '+0644',
    '-a', '@INPUT2@:' + (mod_dir / 'history.lua') + '+0644',
    '-a', '@INPUT3@:' + (mod_dir / 'config.lua') + '+0644'],
  depend_files: archive_script,
  build_by_default: false)

parser = subproject('DumbLuaParser')
probe_sources = files(mod_dir / 'probe.lua', mod_dir / 'execution.lua', mod_dir / 'bridge.lua')
probe_sources += parser.get_variable('parser_files')
package_args = ['-a', '@INPUT0@:' + (mod_dir / 'init.lua') + '+0644',
  '-a', '@INPUT1@:' + (mod_dir / 'execution.lua') + '+0644',
  '-a', '@INPUT2@:' + (mod_dir / 'bridge.lua') + '+0644',
  '-a', '@INPUT3@:' + (mod_dir / 'dumbParser.lua') + '+0644',
  '-a', '@INPUT4@:' + (mod_dir / 'licenses/DumbLuaParser-LICENSE.txt') + '+0644']

if build_plugin
  sdk = subproject('red4ext-sdk')
  red4ext_dep = sdk.get_variable('red4ext_dep')
  red4ext_license = sdk.get_variable('red4ext_license')
  plugin = shared_module('CETTerm',
    exchange_sources + files('src/Plugin.cpp', 'src/red/Bindings.cpp', 'src/red/Probe.cpp'),
    dependencies: red4ext_dep,
    cpp_args: ['/W4', '/DWIN32_LEAN_AND_MEAN', '/DNOMINMAX'],
    name_prefix: '',
    install: false)
  alias_target('native', plugin)
  custom_target('package',
    input: probe_sources + [plugin] + red4ext_license,
    output: 'CETTerm-rtti-probe.zip',
    command: [bash, archive_script, '-t', '@OUTPUT@'] + package_args +
      ['-a', '@INPUT5@:' + (plugin_dir / 'CETTerm.dll') + '+0644',
       '-a', '@INPUT6@:' + (plugin_dir / 'licenses/RED4ext.SDK-LICENSE.md') + '+0644'],
    depend_files: archive_script,
    build_by_default: false)
else
  custom_target('package',
    input: probe_sources,
    output: 'CETTerm-probe.zip',
    command: [bash, archive_script, '-t', '@OUTPUT@'] + package_args,
    depend_files: archive_script,
    build_by_default: false)
endif

if build_tests
  exchange_test = executable('exchange-test',
    exchange_sources + files('tests/Exchange.cpp'),
    dependencies: dependency('threads'),
    install: false)
  test('Exchange', exchange_test)
endif

subdir('tools')
