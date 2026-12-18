"""misery desktop client launcher.

Run ``python gui.py`` from the project root, or ``python -m misery.gui``.
The actual window lives in :mod:`misery.ui.app`.
"""

from __future__ import annotations

import sys
from pathlib import Path

_ROOT = Path(__file__).resolve().parent
if str(_ROOT) not in sys.path:
    sys.path.insert(0, str(_ROOT))

from misery.ui.app import MainWindow, Session, run_gui  # noqa: E402

__all__ = ["MainWindow", "Session", "run_gui"]


if __name__ == "__main__":
    if "--self-test" in sys.argv:
        from misery.main import self_test

        raise SystemExit(self_test())
    raise SystemExit(run_gui())
