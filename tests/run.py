"""Runs tests/test_*.lua against the addon outside the game (Lua 5.1 via lupa)."""
import glob
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, ".deps"))
from lupa.lua51 import LuaRuntime  # noqa: E402

HELPERS = r"""
NS, TESTS = {}, {}
function test(name, fn) TESTS[#TESTS + 1] = { name, fn } end
function eq(got, want)
  if got ~= want then
    error("expected " .. string.format("%q", tostring(want)) .. ", got " .. string.format("%q", tostring(got)), 2)
  end
end
function fails(pattern, result, err)
  if result then error("expected a refusal, got " .. tostring(result), 2) end
  if not tostring(err):find(pattern, 1, true) then
    error("error '" .. tostring(err) .. "' lacks '" .. pattern .. "'", 2)
  end
end
"""


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def addon_files():
    toc = os.path.join(ROOT, "SpellSmith", "SpellSmith.toc")
    if not os.path.exists(toc):
        return []
    lines = [line.strip() for line in read(toc).splitlines()]
    return [os.path.join(ROOT, "SpellSmith", l) for l in lines if l and not l.startswith("#")]


def main():
    passed = failed = 0
    for test_file in sorted(glob.glob(os.path.join(ROOT, "tests", "test_*.lua"))):
        lua = LuaRuntime()
        lua.execute(HELPERS)
        stubs = os.path.join(ROOT, "tests", "stubs.lua")
        if os.path.exists(stubs):
            lua.execute(read(stubs))
        load = lua.eval(
            "function(source, name) local f = assert(loadstring(source, name)); f('SpellSmith', NS) end"
        )
        for path in addon_files():
            # The window needs widget fakes, so only its own test loads it.
            if path.endswith("UI.lua") and not test_file.endswith("test_ui.lua"):
                continue
            if os.path.exists(path):
                load(read(path), "@" + os.path.basename(path))
        lua.execute(read(test_file))
        run = lua.eval("function(i) return pcall(TESTS[i][2]) end")
        for i in range(1, lua.eval("#TESTS") + 1):
            lua.execute("if Reset then Reset() end")
            result = run(i)
            ok = result[0] if isinstance(result, tuple) else result
            if ok:
                passed += 1
            else:
                failed += 1
                print(f"FAIL {os.path.basename(test_file)}: {lua.eval(f'TESTS[{i}][1]')}: {result[1]}")
    print(f"{passed} passed, {failed} failed")
    return 1 if failed or not passed else 0


if __name__ == "__main__":
    sys.exit(main())
