#!/usr/bin/env bash
# Runs every test suite and the syntax check. Usage: tests/all.sh [lua-executable]
set -e
LUA="${1:-lua}"
cd "$(dirname "$0")/.."
"$LUA" tests/run.lua Core.lua Logic.lua Saved.lua tests/test_saved.lua
"$LUA" tests/run.lua Core.lua Logic.lua tests/test_logic.lua
"$LUA" tests/run.lua Core.lua Logic.lua Scanner.lua tests/test_scanner.lua
"$LUA" tests/run.lua Core.lua Quest.lua tests/test_quest.lua
"$LUA" tests/run.lua Core.lua Alerts.lua tests/test_alerts.lua
"$LUA" tests/run.lua Core.lua Locale.lua Logic.lua Saved.lua Options.lua tests/test_options.lua
"$LUA" tests/run.lua Core.lua Locale.lua Saved.lua Logic.lua Alerts.lua Init.lua tests/test_init.lua
"$LUA" tests/run.lua Core.lua Locale.lua Window.lua tests/test_window.lua
"$LUA" tests/run.lua Libs/LibStub/LibStub.lua Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua Libs/AceConfig-3.0/AceConfigRegistry-3.0/AceConfigRegistry-3.0.lua Core.lua Locale.lua Logic.lua Saved.lua Options.lua tests/test_options_valid.lua
"$LUA" tests/syntax.lua *.lua tests/*.lua
