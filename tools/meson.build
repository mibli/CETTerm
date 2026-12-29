# Build-machine validation tools are optional until their targets are requested.
runner = files('run-in-dir.sh')
lua_dir = source_root / 'bin'
stylua = find_program('stylua', native: true, required: false)
lua_ls = find_program('lua-language-server', native: true, required: false)
stylua_command = stylua.found() ? stylua.full_path() : 'stylua'
lua_ls_command = lua_ls.found() ? lua_ls.full_path() : 'lua-language-server'

run_target('check', command: [bash, runner, source_root,
  stylua_command, '--check', lua_dir])
run_target('format', command: [bash, runner, source_root,
  stylua_command, lua_dir])
run_target('lint', command: [bash, runner, source_root,
  lua_ls_command, '--check', lua_dir, '--checklevel=Warning',
  '--configpath=' + (source_root / '.luarc.json')])
