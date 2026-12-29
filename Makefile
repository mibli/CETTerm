MOD := bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm
SOURCES := $(addprefix $(MOD)/,init.lua config.lua execution.lua history.lua)
ARCHIVE := dist/CETTerm.zip
LUA ?= luajit

.PHONY: package test check lint format clean

package: $(ARCHIVE)

$(ARCHIVE): $(SOURCES) Makefile
	mkdir -p dist
	zip -qX - $(SOURCES) > $@.tmp
	mv $@.tmp $@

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
	rm -f $(ARCHIVE) $(ARCHIVE).tmp
