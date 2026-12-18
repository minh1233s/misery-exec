"""Command-line entry point used by the Nuitka build."""

from __future__ import annotations

import sys

from misery.main import main


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
