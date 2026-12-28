"""Build the addon and run the Lua 5.1 suites against the extracted ZIP."""

import os
import tempfile
import zipfile
from pathlib import Path

from lupa.lua51 import LuaRuntime

from package import build


def main():
    root = Path(__file__).resolve().parents[1]
    if Path.cwd() != root:
        raise SystemExit("Run python tools/test.py from the repository root")
    tests = sorted((root / "tests").glob("*.lua"))
    if not tests:
        raise SystemExit("No tests found")
    archive = build()
    with tempfile.TemporaryDirectory() as tmp:
        with zipfile.ZipFile(archive) as source:
            source.extractall(tmp)
        os.chdir(tmp)
        try:
            for path in tests:
                print(f"Running {path.name}", flush=True)
                LuaRuntime().execute(path.read_text(encoding="utf-8"), name=path.name)
        finally:
            os.chdir(root)
    print(f"Passed {len(tests)} suites against {archive.name}")


if __name__ == "__main__":
    main()
