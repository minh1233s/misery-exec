
HOW TO USE

Install the dependencies and start the desktop editor:

```powershell
python -m pip install -r requirements.txt
python gui.py
```

Attach to a running `RobloxPlayerBeta.exe` from the GUI, paste Luau into the
editor, and hit execute. The command-line executor does the same work without
the window:

```powershell
python cli.py                 # auto-detects the newest Roblox process
python cli.py 12345           # attach to a specific PID
python cli.py --port 3222     # use a different local bridge port
python cli.py offsets         # dump current offsets as JSON
```

The bridge listens on `127.0.0.1` and accepts Lua source at `/execute`.

HANDLE-STRIP BYPASS

Protected clients (Byfron/Hyperion) strip the VM access rights off handles opened to `RobloxPlayerBeta.exe`, so a plain `OpenProcess` comes back without read/write. `Memory` now falls back to `misery/bypass.py` automatically:

1. Seed with any handle to the target (`PROCESS_QUERY_LIMITED_INFORMATION` still opens even when VM rights are stripped).
2. Read that handle's kernel object address out of the system handle table (`NtQuerySystemInformation` / `SystemExtendedHandleInformation`).
3. Find other processes holding handles to the same object address with VM read rights, and `DuplicateHandle` them into this process — the granted rights ride along with the duplicate.
4. If no seed handle is possible, a bounded blind-dup pass (max 128 candidates) verifies each duplicate by pid instead.

`Memory.open_method` records how the handle was obtained (`nt`, `k32`, or `dup:<holder pid>`). No driver is loaded; everything is ctypes.

https://discord.gg/S8njMa4kfP

EXTERNAL DECOMPILER

`decompile(script)` and `disassemble(script)` pull the script's RSB1 buffer from the live Roblox process, decode it in the external client, and POST the signed Luau bytecode to the Konstant endpoints. `getscriptsource(script)` is an alias for `decompile(script)`.

Endpoint overrides:
- `MISERY_DECOMPILE_URL`
- `MISERY_DISASSEMBLE_URL`
- `MISERY_DECOMPILE_TIMEOUT`
- `MISERY_DECOMPILE_AGENT`

SIGNER PROFILES

The signer is version-driven. Drop a `profile.json` into `misery/tables/profiles/<name>/` with the client's four `signature-*.bin` tables in the same folder:

```json
{
  "name": "0.999.0.9999999",
  "version": "0.999.0.9999999",
  "aliases": ["version-channelhash"],
  "key": "0x12345678",
  "marker": "01020304",
  "minimum_payload": 1024,
  "maximum_payload": 67108864,
  "trailer_size": 24,
  "native": {
    "key_rva": "0x6454adc",
    "load_entry": "4053565741544155415641574881ec400100"
  }
}
```

The four tables sitting next to `profile.json` are found automatically, so no
`"tables"` field is needed. A manifest elsewhere can point at its tables with
`"tables": {"path": "..."}` or fetch them with `"base_url": "https://..."`.

`MISERY_OFFSETS_OFFLINE` keeps offset loading local. Profile selection:

- attached client version / native key check wins automatically
- one installed profile is used directly
- `MISERY_SIGNER_PROFILE=<name|version|path>` pins a profile
- `MISERY_SIGNER_PROFILES_DIR=<folder>` adds another profile root
- `MISERY_SIGNER_MANIFEST_URL=<url>` adds remote profiles; their `base_url` tables are cached locally
- `MISERY_SIGNER_KEY`, `MISERY_SIGNER_MARKER`, and `MISERY_SIGNER_TABLES` define an inline environment profile

NUITKA BUILD

Build both native targets with the complete package, Qt runtime, signer tables, Lua resources, fonts, and icons embedded:

```powershell
python -m pip install -r requirements-build.txt
python build_nuitka.py
```

Outputs:
- `dist/nuitka/gui/gui.dist/misery.exe` — desktop executor
- `dist/nuitka/cli/cli.dist/misery-cli.exe` — command-line executor

Useful switches:
- `python build_nuitka.py --onefile` — one self-extracting executable per target (`dist/nuitka/gui/misery.exe`, `dist/nuitka/cli/misery-cli.exe`)
- `python build_nuitka.py --target gui` or `--target cli` — build one target
- `python build_nuitka.py --dry-run` — print the exact Nuitka commands
- `python build_nuitka.py --skip-smoke-test` — skip the compiled self-test
- `python build_nuitka.py --output-dir <path>` — place the build tree elsewhere
- `python build_nuitka.py --debug` — keep debug information and disable optimizations

Every completed build writes `dist/nuitka/build-manifest.json` with binary sizes, SHA-256 hashes, Python version, and Nuitka version. The compiled binaries also accept `--self-test` to validate bundled resources, the Luau compiler, the signer, and the Qt UI modules.

The build embeds the Lua payloads, the icon and font folders, the signer
profile manifest, and every signer table file (Nuitka skips `.bin` by default,
so the build passes `--include-package-data=misery:*.bin`).


