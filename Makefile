MOD := bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm
LUA ?= luajit

.PHONY: package test check lint format clean

package:
	bash tools/package.sh

test:
	$(LUA) tests/execution.lua
	$(LUA) tests/history.lua

check: test lint
	stylua --check $(MOD) tests

lint:
	lua-language-server --check "$(CURDIR)/$(MOD)" --checklevel=Warning --configpath="$(CURDIR)/.luarc.json"

format:
	stylua $(MOD) tests

clean:
	rm -f dist/[0-9]*.[0-9]*.[0-9]*/CETTerm.zip
