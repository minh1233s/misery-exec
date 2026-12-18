"""Command-line entry point for the pure-Python external executor."""

from __future__ import annotations

import argparse
import sys
import threading
import time
from pathlib import Path

from .bridge import Bridge
from .injector import Injector
from .memory import Memory, find_process_ids

DEFAULT_IMAGE = "RobloxPlayerBeta.exe"


def pick_pid(explicit: int | None) -> int:
    if explicit:
        return explicit
    pids = find_process_ids(DEFAULT_IMAGE)
    if not pids:
        raise SystemExit(f"{DEFAULT_IMAGE} is not running")
    # newest instance is the one the user is likely looking at
    return pids[-1]


def newest_log():
    import os
    local = os.environ.get("LOCALAPPDATA", "")
    if not local:
        return None
    log_dir = Path(local) / "Roblox" / "logs"
    if not log_dir.is_dir():
        return None
    try:
        logs = sorted(log_dir.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
    except OSError:
        return None
    return logs[0] if logs else None


def tail_log(stop: threading.Event, path):
    if not path:
        return
    try:
        fh = path.open("r", encoding="utf-8", errors="ignore")
    except OSError:
        return
    fh.seek(0, 2)
    while not stop.is_set():
        line = fh.readline()
        if line:
            line = line.rstrip("\n")
            if line:
                print(f"[roblox] {line}")
        else:
            time.sleep(0.2)
    fh.close()


def main(argv=None):
    ap = argparse.ArgumentParser(description="pure-Python external executor for Roblox")
    ap.add_argument("pid", nargs="?", type=int, help="RobloxPlayerBeta.exe PID (auto-detected if omitted)")
    ap.add_argument("--port", type=int, default=3111, help="local bridge port (default 3111)")
    ap.add_argument("--folder", default=None, help="CoreGui folder name")
    ap.add_argument("--timeout", type=float, default=180.0, help="injection timeout")
    ap.add_argument("--no-test", action="store_true", help="do not queue the print('hi') smoke test")
    ap.add_argument("--no-tail", action="store_true", help="do not echo the Roblox log")
    ap.add_argument("--gui", action="store_true", help="launch the desktop editor UI")
    args = ap.parse_args(argv)

    if args.gui:
        from .gui import run_gui

        return run_gui(port=args.port)

    pid = pick_pid(args.pid)
    # init.lua destroys any stale misery container before rebuilding, so a
    # stable name is safe and keeps the in-game tree readable.
    folder = args.folder or "misery"

    try:
        mem = Memory(pid)
    except OSError as exc:
        raise SystemExit(str(exc))

    print(f"[misery] attached to pid {pid}")
    print(f"[misery] base 0x{mem.base_addr:x}")
    print(f"[misery] bridge folder CoreGui/{folder}")

    injector = Injector(mem, pid, folder, args.port)
    bridge = Bridge(injector, port=args.port)
    try:
        bridge.start()
    except OSError as exc:
        raise SystemExit(f"could not start bridge on 127.0.0.1:{args.port}: {exc}")
    print(f"[misery] server http://127.0.0.1:{args.port}")

    stop = threading.Event()
    log_thread = None
    if not args.no_tail:
        path = newest_log()
        if path:
            print(f"[misery] tailing {path}")
            log_thread = threading.Thread(target=tail_log, args=(stop, path), daemon=True)
            log_thread.start()

    ok = injector.wait_and_inject(timeout=args.timeout)
    if not ok:
        print("[misery] injection failed (is the client in a game?)")
        bridge.stop()
        mem.close()
        return 1

    print("[misery] ready; POST Lua source to /execute to run it")
    if not args.no_test:
        bridge.enqueue('print("hi")')
        print("[misery] queued smoke test: print(\"hi\")")

    try:
        while True:
            time.sleep(1.0)
            if not injector.injected:
                continue
            game = injector.current_game(timeout=1.0)
            if not game:
                continue
            core_gui = game.find_first_child("CoreGui")
            if not core_gui:
                core_gui = game.find_first_child_of_class("CoreGui")
            if core_gui and not core_gui.find_first_child(folder):
                print("[misery] bridge folder disappeared; waiting for new game")
                injector.injected = False
                injector.wait_and_inject(timeout=300.0)
    except KeyboardInterrupt:
        print("\n[misery] shutting down")
    finally:
        stop.set()
        # Restore the locale first: that makes the menu re-require the payload,
        # which can rebuild the bridge folder.  Destroying afterwards removes
        # that rebuilt poller too, so nothing keeps hammering a dead server.
        injector.restore_locale()
        if injector.injected:
            time.sleep(0.5)
            bridge.destroy_folder()
        bridge.stop()
        mem.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
