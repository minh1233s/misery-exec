"""Command-line entry point used by the Nuitka build."""

from __future__ import annotations

import sys

from misery.main import main


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "offsets":
        from misery import offsets
        offsets.ensure_loaded()
        fmt = "json"
        if len(sys.argv) > 2 and sys.argv[2] == "--minh":
            fmt = "minh"
        if fmt == "minh":
            print(offsets.dump_minh_format())
        else:
            print(offsets.dump_json())
        raise SystemExit(0)
    raise SystemExit(main(sys.argv[1:]))
