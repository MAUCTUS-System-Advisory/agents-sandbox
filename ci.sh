#!/usr/bin/env bash
# Local checks for the sandbox. Exit 0 = pass.
# The agent runner runs the copy of this file on main, from the repo root, on the
# exact commits it will push, inside the throwaway container (python3 only, no installs).
# Run it yourself the same way: ./ci.sh from the repo root.
set -euo pipefail

python3 - <<'PY'
import os, sys, unittest

# 1. Every .py file compiles (no __pycache__ written).
bad = 0
for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if not d.startswith(".") and d != "__pycache__"]
    for name in files:
        if name.endswith(".py"):
            path = os.path.join(root, name)
            try:
                with open(path, encoding="utf-8") as fh:
                    compile(fh.read(), path, "exec")
            except (SyntaxError, UnicodeDecodeError) as exc:
                print(f"syntax: {path}: {exc}")
                bad += 1
if bad:
    sys.exit(1)
print("syntax: ok")

# 2. The tests run, and there is at least one.
sys.dont_write_bytecode = True
suite = unittest.defaultTestLoader.discover("tests", top_level_dir=".")
if suite.countTestCases() == 0:
    print("tests: none found under tests/")
    sys.exit(1)
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
PY
