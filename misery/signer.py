"""Pure-Python port of lfdyn/RobloxBytecodeSigner.

Source: https://github.com/lfdyn/RobloxBytecodeSigner

The Roblox client validates a 24-byte trailer appended to Luau bytecode:

    signature[16] | (signature ^ key)[0:4] | (signature ^ marker)[0:4]

where ``signature`` is a 128-bit preimage of a 96-bit BLAKE3 digest of the
bytecode under a quadratic map over GF(2).  The tables that define the map are
the four ``signature-*.bin`` files from the upstream package; this repo ships
them concatenated as ``tables/signer_tables.bin``.  Both layouts are accepted.

Version profiles are resolved at runtime by :mod:`misery.signer_profiles`; the
same solver signs every client build for which a profile and tables exist.
Everything here is plain Python integer/bit arithmetic; there is no native code
beyond the optional ``blake3`` dependency.
"""

from __future__ import annotations

import hashlib
import os
import pickle
import random
import tempfile
from pathlib import Path

from . import signer_profiles as profiles

try:
    import blake3 as _blake3
except Exception:  # pragma: no cover - fallback is slower but dependency free
    _blake3 = None

PROFILE_VERSION = profiles.LEGACY_VERSION
PROFILE_KEY = profiles.LEGACY_KEY
PROFILE_MARKER = profiles.LEGACY_MARKER
PROFILE_NATIVE_VERIFY = profiles.LEGACY_NATIVE["verify_rva"]
PROFILE_NATIVE_DESTROY_STRING = profiles.LEGACY_NATIVE["destroy_string_rva"]
PROFILE_NATIVE_KEY = profiles.LEGACY_NATIVE["key_rva"]
PROFILE_NATIVE_LOAD_ENTRY = profiles.LEGACY_NATIVE["load_entry"]
TRAILER_SIZE = 24
MINIMUM_PAYLOAD = 1024
MAXIMUM_PAYLOAD = 64 * 1024 * 1024

_CONSTANT_OFFSET = 0
_LINEAR_A_OFFSET = 16
_LINEAR_B_OFFSET = 16 + 65536
_QUADRATIC_OFFSET = 16 + 65536 + 65536
_EXPECTED_TABLE_SIZE = profiles.EXPECTED_TABLE_SIZE

_MASK64 = (1 << 64) - 1
_MASK96 = (1 << 96) - 1
_MASK128 = (1 << 128) - 1


def _table_bytes(profile=None) -> bytes:
    """Return validated signing tables for the selected profile."""
    return profiles.table_bytes(profile)


def _parse_entry(data: bytes, offset: int) -> int:
    """Decode one 16-byte table entry into a 96-bit integer."""
    low = int.from_bytes(data[offset : offset + 8], "little")
    high = int.from_bytes(data[offset + 8 : offset + 12], "little")
    return low | (high << 64)


def _parse_table(data: bytes, offset: int, count: int) -> list[int]:
    return [_parse_entry(data, offset + i * 16) for i in range(count)]


def _bits_to_bytes(value: int) -> bytes:
    return value.to_bytes(16, "little")


def _pair_index(left: int, right: int) -> int:
    return left + 15 * right - right * (right + 1) // 2 - 1


class _Basis:
    __slots__ = ("rows", "count")

    def __init__(self) -> None:
        self.rows = [0] * 128
        self.count = 0

    def copy(self) -> "_Basis":
        other = _Basis()
        other.rows = self.rows.copy()
        other.count = self.count
        return other

    def insert(self, value: int) -> None:
        while value:
            pivot = value.bit_length() - 1
            row = self.rows[pivot]
            if not row:
                self.rows[pivot] = value
                self.count += 1
                return
            value ^= row

    def reduce(self, value: int) -> int:
        rows = self.rows
        for pivot in range(127, -1, -1):
            if (value >> pivot) & 1:
                value ^= rows[pivot]
        return value

    def kernel(self) -> list[int]:
        result: list[int] = []
        rows = self.rows
        for free in range(128):
            if rows[free]:
                continue
            value = 1 << free
            for pivot in range(128):
                row = rows[pivot]
                if row and ((row & value).bit_count() & 1):
                    value |= 1 << pivot
            result.append(value)
        return result


class _Layer:
    __slots__ = ("previous", "images", "directions")

    def __init__(self, previous: _Basis) -> None:
        self.previous = previous
        self.images = [0] * 96
        self.directions = [0] * 96


class Solver:
    def __init__(
        self,
        tables_path: Path | None = None,
        profile: profiles.SignerProfile | None = None,
    ) -> None:
        if tables_path is not None:
            if profile is None:
                profile = profiles.SignerProfile(
                    name=str(tables_path),
                    version=profiles.LEGACY_VERSION,
                    key=profiles.LEGACY_KEY,
                    marker=profiles.LEGACY_MARKER,
                    tables_path=tables_path,
                    source="explicit",
                )
            data = profiles.table_bytes(profile)
        else:
            data = _table_bytes(profile)
        self.profile = profile or profiles.active_profile()
        self.m_constant = _parse_entry(data, _CONSTANT_OFFSET)
        self.m_linear_a = _parse_table(data, _LINEAR_A_OFFSET, 4096)
        self.m_linear_b = _parse_table(data, _LINEAR_B_OFFSET, 4096)
        self.m_table = _parse_table(data, _QUADRATIC_OFFSET, 245760)

        self.m_linear = [0] * 128
        self.m_quadratic = [0] * (128 * 128)
        self.m_layers: list[_Layer] = []
        self._finalize_init()

    def __getstate__(self) -> dict:
        state = self.__dict__.copy()
        state.pop("profile", None)
        return state

    def __setstate__(self, state: dict) -> None:
        self.__dict__.update(state)
        self.profile = None

    def _byte_term(self, index: int, value: int) -> int:
        if not value:
            return 0
        i = index * 256 + value
        return self.m_linear_a[i] ^ self.m_linear_b[i]

    def _finalize_init(self) -> None:
        for left in range(128):
            self.m_linear[left] = self._byte_term(left // 8, 1 << (left % 8))
            for right in range(left):
                if left // 8 == right // 8:
                    coefficient = (
                        self._byte_term(
                            left // 8,
                            (1 << (left % 8)) | (1 << (right % 8)),
                        )
                        ^ self.m_linear[left]
                        ^ self.m_linear[right]
                    )
                else:
                    coefficient = self.m_table[
                        (_pair_index(left // 8, right // 8) * 8 + 7 - left % 8) * 256
                        + (1 << (right % 8))
                    ]
                self.m_quadratic[left * 128 + right] = coefficient
                self.m_quadratic[right * 128 + left] = coefficient

        rng = random.Random(0xA17E)
        for _ in range(64):
            value = rng.getrandbits(128)
            if self.evaluate(value) != self.polynomial(value):
                raise RuntimeError("signer tables do not match the quadratic model")
        self._prepare()

    def evaluate(self, value: int) -> int:
        """Evaluate the byte-oriented quadratic map used for verification."""
        raw = _bits_to_bytes(value)
        result = self.m_constant
        m_table = self.m_table
        for left in range(16):
            result ^= self._byte_term(left, raw[left])
            if not raw[left]:
                continue
            for right in range(left):
                right_value = raw[right]
                if not right_value:
                    continue
                base = _pair_index(left, right) * 8 * 256
                for bit in range(8):
                    if raw[left] & (128 >> bit):
                        result ^= m_table[base + bit * 256 + right_value]
        return result

    def polynomial(self, value: int) -> int:
        """Evaluate the equivalent 128-bit polynomial representation."""
        result = self.m_constant
        quadratic = self.m_quadratic
        linear = self.m_linear
        for left in range(128):
            if not (value >> left) & 1:
                continue
            result ^= linear[left]
            for right in range(left):
                if (value >> right) & 1:
                    result ^= quadratic[left * 128 + right]
        return result

    def _prepare(self) -> None:
        images = _Basis()
        for _step in range(16):
            if images.count >= 96:
                break

            projected = [
                images.reduce(coefficient) for coefficient in self.m_quadratic
            ]

            equations = _Basis()
            # upstream builds one row per output bit, indexed by input bits
            for output in range(96):
                for left in range(128):
                    row = 0
                    base = left * 128
                    for right in range(128):
                        if (projected[base + right] >> output) & 1:
                            row |= 1 << right
                    equations.insert(row)

            kernel = equations.kernel()
            expanded = images.copy()
            current = _Layer(images.copy())
            for direction in kernel:
                image = self.polynomial(direction) ^ self.m_constant
                expanded.insert(image)
                image = images.reduce(image)
                while image:
                    pivot = image.bit_length() - 1
                    if not current.images[pivot]:
                        current.images[pivot] = image
                        current.directions[pivot] = direction
                        break
                    image ^= current.images[pivot]
                    direction ^= current.directions[pivot]

            if expanded.count <= images.count:
                raise RuntimeError(
                    "signer table structure does not admit the expected inversion"
                )
            self.m_layers.append(current)
            images = expanded

        if images.count != 96:
            raise RuntimeError("incomplete signature image")

    def solve(self, target: int) -> int:
        if target >> 96:
            raise ValueError("signature target exceeds 96 bits")
        value = 0
        for layer in reversed(self.m_layers):
            remaining = layer.previous.reduce(target ^ self.polynomial(value))
            for pivot in range(95, -1, -1):
                if (remaining >> pivot) & 1:
                    remaining ^= layer.images[pivot]
                    value ^= layer.directions[pivot]
            if remaining:
                raise RuntimeError("signature target is outside the layer image")
        if self.evaluate(value) != target:
            raise RuntimeError("signature preimage verification failed")
        return value & _MASK128


_SOLVERS: dict[str, Solver] = {}
_SOLVER_CACHE_DIR = (
    Path(os.environ.get("LOCALAPPDATA") or Path.home())
    / "misery" / "cache" / "signers"
)
_SOLVER_CACHE_VERSION = 3

_ALLOWED_PICKLE_CLASSES = {
    "Solver": Solver,
    "_Layer": _Layer,
    "_Basis": _Basis,
}


class _SolverUnpickler(pickle.Unpickler):
    """Only allow our own solver classes out of the cache file."""

    def find_class(self, module, name):
        if module == __name__:
            cls = _ALLOWED_PICKLE_CLASSES.get(name)
            if cls is not None:
                return cls
        raise pickle.UnpicklingError(f"unexpected pickle class {module}.{name}")


def tables_sha256(profile=None) -> str:
    """SHA-256 of one profile's signer tables."""
    return profiles.tables_sha256(profile)


def _cache_path(profile: profiles.SignerProfile) -> Path:
    safe = "".join(
        ch if ch.isalnum() or ch in "._-" else "_" for ch in profile.identity
    )[:96]
    digest = tables_sha256(profile)[:16]
    return _SOLVER_CACHE_DIR / f"{safe}_{digest}.pkl"


def _load_solver_cache(profile: profiles.SignerProfile) -> Solver | None:
    path = _cache_path(profile)
    try:
        with path.open("rb") as fh:
            cached = _SolverUnpickler(fh).load()
    except Exception:
        return None
    if not isinstance(cached, dict):
        return None
    if cached.get("version") != _SOLVER_CACHE_VERSION:
        return None
    if cached.get("tables_sha256") != tables_sha256(profile):
        return None
    sol = cached.get("solver")
    return sol if isinstance(sol, Solver) else None


def _store_solver_cache(sol: Solver, profile: profiles.SignerProfile) -> None:
    try:
        payload = {
            "version": _SOLVER_CACHE_VERSION,
            "tables_sha256": tables_sha256(profile),
            "solver": sol,
        }
        path = _cache_path(profile)
        path.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(
            prefix=".signer_solver_", suffix=".tmp",
            dir=str(path.parent),
        )
        try:
            with os.fdopen(fd, "wb") as fh:
                pickle.dump(payload, fh, protocol=pickle.HIGHEST_PROTOCOL)
            os.replace(tmp, path)
        except Exception:
            try:
                os.unlink(tmp)
            except OSError:
                pass
            raise
    except Exception:
        # a read-only install should still work, just slower on first launch
        pass


def solver(profile=None) -> Solver:
    """Return the cached solver for one profile."""
    selected = profile or profiles.active_profile()
    key = f"{selected.identity}|{tables_sha256(selected)}"
    found = _SOLVERS.get(key)
    if found is None:
        found = _load_solver_cache(selected)
        if found is None:
            found = Solver(profile=selected)
            _store_solver_cache(found, selected)
        _SOLVERS[key] = found
    return found


def _blake3_digest(data: bytes) -> bytes:
    if _blake3 is not None:
        return _blake3.blake3(data).digest()
    return _blake3_pure(data)


def digest(data: bytes) -> int:
    """The 96-bit target the signature must map to."""
    raw = _blake3_digest(data)
    return int.from_bytes(raw[4:16], "little")


def _trailer_fits(
    bytecode: bytes, profile: profiles.SignerProfile
) -> tuple[bytes, int] | None:
    size = profile.trailer_size
    if (
        len(bytecode) < profile.minimum_payload + size
        or len(bytecode) > profile.maximum_payload + size
        or not bytecode[0]
    ):
        return None
    body, trailer = bytecode[:-size], bytecode[-size:]
    signature = int.from_bytes(trailer[:16], "little")
    key = profile.key.to_bytes(4, "little")
    for index in range(4):
        if trailer[16 + index] ^ trailer[index] != key[index]:
            return None
        if trailer[20 + index] ^ trailer[index] != profile.marker[index]:
            return None
    return body, signature


def sign(
    bytecode: bytes,
    model: Solver | None = None,
    profile: profiles.SignerProfile | None = None,
) -> bytes:
    """Return ``bytecode`` with the selected client's signature trailer."""
    if not bytecode:
        raise ValueError("bytecode is empty")
    if not bytecode[0]:
        raise ValueError("bytecode is a compiler error chunk")

    chosen = profile or (model.profile if model is not None else None) or (
        profiles.active_profile()
    )
    if len(bytecode) > chosen.maximum_payload:
        raise ValueError("bytecode exceeds maximum payload size")

    body = bytearray(bytecode)
    if len(body) < chosen.minimum_payload:
        body.extend(b"\x00" * (chosen.minimum_payload - len(body)))

    target = digest(bytes(body))
    signature = (model or solver(chosen)).solve(target)
    trailer = bytearray(_bits_to_bytes(signature))
    key = chosen.key.to_bytes(4, "little")
    for index in range(4):
        trailer.append(trailer[index] ^ key[index])
    for index in range(4):
        trailer.append(trailer[index] ^ chosen.marker[index])
    body.extend(trailer)
    result = bytes(body)
    if not verify(result, model or solver(chosen), chosen):
        raise RuntimeError("signed bytecode failed local verification")
    return result


def verify(
    bytecode: bytes,
    model: Solver | None = None,
    profile: profiles.SignerProfile | None = None,
) -> bool:
    """Verify against one profile, or identify the profile from the trailer."""
    if not bytecode or len(bytecode) < 24:
        return False

    if model is not None or profile is not None:
        chosen = profile or (model.profile if model is not None else None)
        if chosen is None:
            return False
        parsed = _trailer_fits(bytecode, chosen)
        if parsed is None:
            return False
        body, signature = parsed
        return (model or solver(chosen)).evaluate(signature) == digest(body)

    candidates: list[profiles.SignerProfile] = []
    try:
        candidates.append(profiles.active_profile())
    except profiles.SignerProfileError:
        pass
    for candidate in profiles.profiles():
        if candidate.identity not in {item.identity for item in candidates}:
            candidates.append(candidate)

    for candidate in candidates:
        parsed = _trailer_fits(bytecode, candidate)
        if parsed is None:
            continue
        body, signature = parsed
        if solver(candidate).evaluate(signature) == digest(body):
            return True
    return False


class Signer:
    """Direct mirror of the upstream ``Testing::Signer`` surface."""

    def __init__(
        self,
        tables_path: Path | None = None,
        profile: profiles.SignerProfile | None = None,
    ) -> None:
        if profile is None and tables_path is not None:
            self.profile = profiles.SignerProfile(
                name=str(tables_path),
                version=profiles.LEGACY_VERSION,
                key=profiles.LEGACY_KEY,
                marker=profiles.LEGACY_MARKER,
                tables_path=tables_path,
                source="explicit",
            )
        else:
            self.profile = profile or profiles.active_profile()
        self.model = solver(self.profile)

    def sign(self, bytecode: bytes) -> bytes:
        return sign(bytecode, self.model, self.profile)

    def verify(self, bytecode: bytes) -> bool:
        return verify(bytecode, self.model, self.profile)

    def Solve(self, target: bytes | bytearray | int) -> bytes:
        value = (
            int.from_bytes(target, "little")
            if isinstance(target, (bytes, bytearray))
            else target
        )
        return _bits_to_bytes(self.model.solve(value))

    def Evaluate(self, signature: bytes | bytearray | int) -> bytes:
        value = (
            int.from_bytes(signature, "little")
            if isinstance(signature, (bytes, bytearray))
            else signature
        )
        return self.model.evaluate(value).to_bytes(12, "little")

    solve = Solve
    evaluate = Evaluate

    def Sign(self, bytecode: bytes) -> bytes:
        return self.sign(bytecode)

    def Verify(self, bytecode: bytes) -> bool:
        return self.verify(bytecode)


def active_signer_profile() -> profiles.SignerProfile:
    return profiles.active_profile()


def available_profiles() -> tuple[profiles.SignerProfile, ...]:
    return profiles.profiles()


def refresh_signer_profiles(
    include_remote: bool = True,
) -> tuple[profiles.SignerProfile, ...]:
    profiles.clear_active_profile()
    return profiles.refresh_profiles(include_remote)


def set_active_signer_profile(profile) -> profiles.SignerProfile:
    return profiles.set_active_profile(profile)


def set_client_context(process=None, version=None) -> profiles.SignerProfile | None:
    return profiles.set_client_context(process, version)


__all__ = (
    "MAXIMUM_PAYLOAD",
    "MINIMUM_PAYLOAD",
    "PROFILE_KEY",
    "PROFILE_MARKER",
    "PROFILE_VERSION",
    "Signer",
    "Solver",
    "TRAILER_SIZE",
    "active_signer_profile",
    "available_profiles",
    "digest",
    "refresh_signer_profiles",
    "set_active_signer_profile",
    "set_client_context",
    "sign",
    "solver",
    "tables_sha256",
    "verify",
)


# ---------------------------------------------------------------------------
# Pure-Python BLAKE3 (only used when the `blake3` wheel is unavailable).
# ---------------------------------------------------------------------------

_IV = (
    0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A,
    0x510E527F, 0x9B05688C, 0x1F83D9AB, 0x5BE0CD19,
)
_MSG_PERMUTATION = (2, 6, 3, 10, 7, 0, 4, 13, 1, 11, 12, 5, 9, 14, 15, 8)
_CHUNK_START = 1
_CHUNK_END = 2
_PARENT = 4
_ROOT = 8


def _rotr32(x: int, n: int) -> int:
    return ((x >> n) | (x << (32 - n))) & 0xFFFFFFFF


def _g(state: list[int], a: int, b: int, c: int, d: int, mx: int, my: int) -> None:
    state[a] = (state[a] + state[b] + mx) & 0xFFFFFFFF
    state[d] = _rotr32(state[d] ^ state[a], 16)
    state[c] = (state[c] + state[d]) & 0xFFFFFFFF
    state[b] = _rotr32(state[b] ^ state[c], 12)
    state[a] = (state[a] + state[b] + my) & 0xFFFFFFFF
    state[d] = _rotr32(state[d] ^ state[a], 8)
    state[c] = (state[c] + state[d]) & 0xFFFFFFFF
    state[b] = _rotr32(state[b] ^ state[c], 7)


def _round(state: list[int], message: list[int]) -> None:
    _g(state, 0, 4, 8, 12, message[0], message[1])
    _g(state, 1, 5, 9, 13, message[2], message[3])
    _g(state, 2, 6, 10, 14, message[4], message[5])
    _g(state, 3, 7, 11, 15, message[6], message[7])
    _g(state, 0, 5, 10, 15, message[8], message[9])
    _g(state, 1, 6, 11, 12, message[10], message[11])
    _g(state, 2, 7, 8, 13, message[12], message[13])
    _g(state, 3, 4, 9, 14, message[14], message[15])


def _permute(message: list[int]) -> list[int]:
    return [message[i] for i in _MSG_PERMUTATION]


def _compress(
    chaining_value: list[int],
    block_words: list[int],
    counter: int,
    block_len: int,
    flags: int,
) -> list[int]:
    state = list(chaining_value) + _IV[:4] + [
        counter & 0xFFFFFFFF,
        (counter >> 32) & 0xFFFFFFFF,
        block_len,
        flags,
    ]
    message = list(block_words)
    for index in range(7):
        _round(state, message)
        if index != 6:
            message = _permute(message)
    for index in range(8):
        state[index] ^= state[index + 8]
        state[index + 8] ^= chaining_value[index]
    return state


def _words_from_block(block: bytes) -> list[int]:
    return [int.from_bytes(block[i * 4 : i * 4 + 4], "little") for i in range(16)]


def _chunk_state(chunk: bytes, counter: int) -> list[int]:
    state = list(_IV)
    blocks = [chunk[i : i + 64] for i in range(0, len(chunk), 64)] or [b""]
    for index, block in enumerate(blocks):
        last = index == len(blocks) - 1
        flags = (_CHUNK_START if index == 0 else 0) | (_CHUNK_END if last else 0)
        state = _compress(
            state, _words_from_block(block.ljust(64, b"\x00")), counter, len(block), flags
        )[:8]
    return state


def _parent_state(left: list[int], right: list[int]) -> list[int]:
    block = b"".join(x.to_bytes(4, "little") for x in left + right)
    return _compress(list(_IV), _words_from_block(block), 0, 64, _PARENT)[:8]


def _blake3_pure(data: bytes) -> bytes:
    if not data:
        chunks = [b""]
    else:
        chunks = [data[i : i + 1024] for i in range(0, len(data), 1024)]
    states = [_chunk_state(chunk, index) for index, chunk in enumerate(chunks)]
    while len(states) > 1:
        merged: list[list[int]] = []
        for index in range(0, len(states), 2):
            if index + 1 < len(states):
                merged.append(_parent_state(states[index], states[index + 1]))
            else:
                merged.append(states[index])
        states = merged
    root = _compress(
        states[0],
        _words_from_block(b"\x00" * 64),
        0,
        0,
        _ROOT | _CHUNK_END,
    )
    return b"".join(x.to_bytes(4, "little") for x in root[:8])
