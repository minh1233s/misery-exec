"""Build every misery target as native Windows binaries with Nuitka.

The default build creates a GUI executable and a console executable.  Both
contain the complete ``misery`` package, Qt runtime, signer tables, Lua
payloads, fonts, and icons.  The generated binaries are self-contained and
do not require Python on the target machine.
"""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DEFAULT_OUTPUT = ROOT / "dist" / "nuitka"
VERSION = "1.2.0"
EXE_SUFFIX = ".exe" if os.name == "nt" else ""

RUNTIME_MODULES = (
    "PySide6",
    "blake3",
    "cryptography",
    "lz4",
    "xxhash",
    "zstandard",
)


@dataclass(frozen=True)
class Target:
    name: str
    script: Path
    output_name: str
    console_mode: str


TARGETS = {
    "gui": Target(
        name="gui",
        script=ROOT / "gui.py",
        output_name="misery" + EXE_SUFFIX,
        console_mode="disable",
    ),
    "cli": Target(
        name="cli",
        script=ROOT / "cli.py",
        output_name="misery-cli" + EXE_SUFFIX,
        console_mode="force",
    ),
}


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Build the complete misery application with Nuitka"
    )
    parser.add_argument(
        "--target",
        choices=("all", "gui", "cli"),
        default="all",
        help="target to build (default: all)",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=DEFAULT_OUTPUT,
        help=f"output root (default: {DEFAULT_OUTPUT})",
    )
    parser.add_argument(
        "--onefile",
        action="store_true",
        help="create one self-extracting executable per target",
    )
    parser.add_argument(
        "--skip-smoke-test",
        action="store_true",
        help="do not run the compiled binaries' self-test",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="print Nuitka commands without building",
    )
    parser.add_argument(
        "--debug",
        action="store_true",
        help="disable Nuitka optimizations and retain debug information",
    )
    return parser


def _fail(message: str) -> None:
    raise SystemExit(f"[nuitka] {message}")


def _check_inputs() -> None:
    required = (
        ROOT / "gui.py",
        ROOT / "cli.py",
        ROOT / "misery" / "__init__.py",
        ROOT / "resources" / "init.lua",
        ROOT / "resources" / "en_us.lua",
        ROOT / "misery" / "icon" / "Misery.ico",
        ROOT / "misery" / "icon" / "montserrat.bold.ttf",
        ROOT / "misery" / "tables" / "signer_tables.bin",
        ROOT / "misery" / "tables" / "signer_profiles.json",
    )
    missing = [str(path.relative_to(ROOT)) for path in required if not path.is_file()]
    if missing:
        _fail("missing build inputs: " + ", ".join(missing))

    if importlib.util.find_spec("nuitka") is None:
        _fail("Nuitka is not installed; run: python -m pip install -r requirements-build.txt")

    unavailable = [
        module
        for module in RUNTIME_MODULES
        if importlib.util.find_spec(module) is None
    ]
    if unavailable:
        _fail(
            "missing runtime packages: "
            + ", ".join(unavailable)
            + "; run: python -m pip install -r requirements.txt"
        )


def _nuitka_version() -> str:
    result = subprocess.run(
        [sys.executable, "-m", "nuitka", "--version"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    output = (result.stdout or "") + (result.stderr or "")
    for line in output.splitlines():
        if line.lower().startswith("version:"):
            return line.split(":", 1)[1].strip()
    return output.strip().splitlines()[0] if output.strip() else "unknown"


def _base_command(target: Target, args, output_root: Path) -> list[str]:
    mode = "onefile" if args.onefile else "standalone"
    target_output = output_root / target.name
    command = [
        sys.executable,
        "-m",
        "nuitka",
        f"--mode={mode}",
        "--assume-yes-for-downloads",
        "--no-progressbar",
        "--remove-output",
        "--enable-plugin=pyside6",
        "--include-package=misery",
        "--include-package-data=misery",
        # Nuitka skips ".bin" as if it were code; the pattern puts the signer
        # tables (bundled blob and any per-profile table folders) back in.
        "--include-package-data=misery:*.bin",
        f"--include-data-dir={ROOT / 'resources'}=misery/resources",
        "--include-module=blake3",
        "--include-module=xxhash",
        "--include-module=zstandard",
        "--include-package=lz4",
        "--include-package=cryptography",
        "--company-name=misery",
        "--product-name=misery",
        f"--file-version={VERSION}",
        f"--product-version={VERSION}",
        "--file-description=misery external executor",
        f"--output-dir={target_output}",
        f"--output-filename={target.output_name}",
        f"--report={target_output / (target.name + '-compilation-report.xml')}",
    ]
    if os.name == "nt":
        command.extend(
            [
                f"--windows-console-mode={target.console_mode}",
                f"--windows-icon-from-ico={ROOT / 'misery' / 'icon' / 'Misery.ico'}",
            ]
        )
    if args.debug:
        command.append("--debug")
    command.append(str(target.script))
    return command


def _remove_path(path: Path) -> None:
    if path.is_symlink() or path.is_file():
        path.unlink()
    elif path.is_dir():
        # On Windows, file handles from previous builds may still be open.
        # Retry a few times with a short delay.
        for attempt in range(5):
            try:
                shutil.rmtree(path)
                return
            except PermissionError:
                if attempt == 4:
                    print(f"[nuitka] warning: could not remove {path} (locked), continuing anyway")
                    return
                time.sleep(1.0)


def _remove_previous_output(target: Target, args, output_root: Path) -> None:
    """Clear both build modes so a stale artifact never survives a rebuild."""
    target_output = output_root / target.name
    _remove_path(target_output / target.output_name)
    _remove_path(target_output / f"{target.script.stem}.dist")
    _remove_path(target_output / f"{target.script.stem}.onefile-build")
    _remove_path(target_output / f"{target.script.stem}.build")


def _built_binary(target: Target, args, output_root: Path) -> Path:
    """Locate the binary Nuitka produced for a target."""
    target_output = output_root / target.name
    if args.onefile:
        candidates = [
            target_output / target.output_name,
            target_output / (target.output_name + ".bin"),
        ]
    else:
        dist = target_output / f"{target.script.stem}.dist"
        candidates = [
            dist / target.output_name,
            dist / (target.output_name + ".bin"),
        ]
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    raise RuntimeError(
        "Nuitka did not produce " + " or ".join(str(item) for item in candidates)
    )


def _run(command: list[str]) -> None:
    printable = subprocess.list2cmdline(command)
    print(f"[nuitka] {printable}", flush=True)
    result = subprocess.run(command, cwd=ROOT, check=False)
    if result.returncode:
        raise SystemExit(result.returncode)


def _self_test(executable: Path) -> None:
    env = dict(os.environ)
    # A pinned, remote, or environment profile must not decide what the build
    # proves; the self-test clears those overrides on its own, and the host
    # environment stays untouched here.
    result = subprocess.run(
        [str(executable), "--self-test"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=180,
        env=env,
        check=False,
    )
    if result.returncode:
        details = (result.stdout or "") + (result.stderr or "")
        raise RuntimeError(
            f"self-test failed with exit code {result.returncode}: {details.strip()}"
        )


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _manifest_path(path: Path) -> str:
    try:
        return str(path.relative_to(ROOT))
    except ValueError:
        return str(path)


def _write_manifest(
    output_root: Path,
    args,
    version: str,
    built: list[tuple[Target, Path]],
) -> Path:
    path = output_root / "build-manifest.json"
    entries: dict[str, dict] = {}
    if path.is_file():
        try:
            previous = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            previous = {}
        for entry in previous.get("targets", []):
            if isinstance(entry, dict) and entry.get("name"):
                entries[str(entry["name"])] = entry

    for target, binary in built:
        entries[target.name] = {
            "name": target.name,
            "path": _manifest_path(binary),
            "bytes": binary.stat().st_size,
            "sha256": _sha256(binary),
        }

    manifest = {
        "built_at": datetime.now(timezone.utc).isoformat(),
        "mode": "onefile" if args.onefile else "standalone",
        "nuitka_version": version,
        "python": sys.version.split()[0],
        "targets": [entries[name] for name in sorted(entries)],
    }
    path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return path


def main(argv=None) -> int:
    args = _parser().parse_args(argv)
    output_root = args.output_dir.expanduser().resolve()
    selected = list(TARGETS.values()) if args.target == "all" else [TARGETS[args.target]]

    _check_inputs()
    version = _nuitka_version()
    print(f"[nuitka] compiler {version}; python {sys.version.split()[0]}")
    print(f"[nuitka] mode {'onefile' if args.onefile else 'standalone'}")

    commands = [_base_command(target, args, output_root) for target in selected]
    if args.dry_run:
        for command in commands:
            print(subprocess.list2cmdline(command))
        return 0

    output_root.mkdir(parents=True, exist_ok=True)
    manifest_path = output_root / "build-manifest.json"
    if manifest_path.is_file():
        manifest_path.unlink()
    built: list[tuple[Target, Path]] = []
    for target, command in zip(selected, commands):
        _remove_previous_output(target, args, output_root)
        (output_root / target.name).mkdir(parents=True, exist_ok=True)
        _run(command)
        binary = _built_binary(target, args, output_root)
        built.append((target, binary))

    if not args.skip_smoke_test:
        for target, binary in built:
            print(f"[nuitka] self-test {target.name}: {binary}", flush=True)
            _self_test(binary)
            print(f"[nuitka] self-test {target.name}: ok", flush=True)

    manifest = _write_manifest(output_root, args, version, built)
    print("[nuitka] build complete")
    for target, binary in built:
        print(f"[nuitka] {target.name}: {binary} ({binary.stat().st_size} bytes)")
    print(f"[nuitka] manifest: {manifest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
