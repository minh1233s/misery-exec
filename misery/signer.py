"""Pure-Python port of misery's Roblox bytecode signer.

The Roblox client validates a 24-byte trailer appended to Luau bytecode:

    signature[16] | (signature ^ key)[0:4] | (signature ^ marker)[0:4]

where ``signature`` is a 128-bit preimage of a 96-bit digest of the bytecode
under a quadratic map over GF(2).  The tables that define the map live in
``tables/signer_tables.bin`` (converted from the client's tables).

Everything here is plain Python integer/bit arithmetic; there is no native
code involved beyond the optional ``blake3`` package dependency.
"""

from __future__ import annotations

import hashlib
import io
import os
import pickle
import struct
import tempfile
from pathlib import Path

from .resources import package_path

try:
    import blake3 as _blake3
except Exception:  # pragma: no cover - fallback is slower but dependency free
    _blake3 = None

PROFILE_KEY = 0x74171870
PROFILE_MARKER = bytes((0x32, 0xC4, 0x6A, 0x01))
TRAILER_SIZE = 24
MINIMUM_PAYLOAD = 0
MAXIMUM_PAYLOAD = 64 * 1024 * 1024

_TABLES_PATH = (
    package_path("tables/signer_tables.bin")
    or (Path(__file__).resolve().parent / "tables" / "signer_tables.bin")
)

_CONSTANT_OFFSET = 0
_LINEAR_A_OFFSET = 16
_LINEAR_B_OFFSET = 16 + 65536
_QUADRATIC_OFFSET = 16 + 65536 + 65536

_MASK64 = (1 << 64) - 1
_MASK96 = (1 << 96) - 1
_MASK128 = (1 << 128) - 1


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
    def __init__(self, tables_path: Path = _TABLES_PATH) -> None:
        data = tables_path.read_bytes()
        if len(data) < _QUADRATIC_OFFSET + 245760 * 16:
            raise ValueError("signer table blob is truncated")

        self.m_constant = _parse_entry(data, _CONSTANT_OFFSET)
        self.m_linear_a = _parse_table(data, _LINEAR_A_OFFSET, 4096)
        self.m_linear_b = _parse_table(data, _LINEAR_B_OFFSET, 4096)
        self.m_table = _parse_table(data, _QUADRATIC_OFFSET, 245760)

        self.m_linear = [0] * 128
        self.m_quadratic = [0] * (128 * 128)
        self.m_layers: list[_Layer] = []
        self._finalize_init()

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
            # rows[output][left] is a 128-bit vector over `right`
            rows = [[0] * 96 for _ in range(128)]
            for left in range(128):
                left_rows = rows[left]
                base = left * 128
                for right in range(128):
                    entry = projected[base + right]
                    if not entry:
                        continue
                    bit_index = 0
                    while entry:
                        low = entry & -entry
                        bit_index = low.bit_length() - 1
                        left_rows[bit_index] |= 1 << right
                        entry ^= low
                for output in range(96):
                    equations.insert(left_rows[output])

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


_SOLVER: Solver | None = None
_SOLVER_CACHE_PATH = (
    Path(os.environ.get("LOCALAPPDATA") or Path.home())
    / "misery"
    / "cache"
    / "signer_solver.pkl"
)
_SOLVER_CACHE_VERSION = 1
_TABLES_SHA256: str | None = None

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


def tables_sha256() -> str:
    """SHA-256 of the converted signer tables (computed once per process)."""
    global _TABLES_SHA256
    if _TABLES_SHA256 is None:
        digest = hashlib.sha256()
        with _TABLES_PATH.open("rb") as fh:
            for block in iter(lambda: fh.read(1 << 20), b""):
                digest.update(block)
        _TABLES_SHA256 = digest.hexdigest()
    return _TABLES_SHA256


def _load_solver_cache() -> Solver | None:
    try:
        with _SOLVER_CACHE_PATH.open("rb") as fh:
            cached = _SolverUnpickler(fh).load()
    except Exception:
        return None
    if not isinstance(cached, dict):
        return None
    if cached.get("version") != _SOLVER_CACHE_VERSION:
        return None
    if cached.get("tables_sha256") != tables_sha256():
        return None
    sol = cached.get("solver")
    return sol if isinstance(sol, Solver) else None


def _store_solver_cache(sol: Solver) -> None:
    try:
        payload = {
            "version": _SOLVER_CACHE_VERSION,
            "tables_sha256": tables_sha256(),
            "solver": sol,
        }
        _SOLVER_CACHE_PATH.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(
            prefix=".signer_solver_", suffix=".tmp",
            dir=str(_SOLVER_CACHE_PATH.parent),
        )
        try:
            with os.fdopen(fd, "wb") as fh:
                pickle.dump(payload, fh, protocol=pickle.HIGHEST_PROTOCOL)
            os.replace(tmp, _SOLVER_CACHE_PATH)
        except Exception:
            try:
                os.unlink(tmp)
            except OSError:
                pass
            raise
    except Exception:
        # a read-only install should still work, just slower on first launch
        pass


def solver() -> Solver:
    global _SOLVER
    if _SOLVER is None:
        _SOLVER = _load_solver_cache()
        if _SOLVER is None:
            _SOLVER = Solver()
            _store_solver_cache(_SOLVER)
    return _SOLVER


def _blake3_digest(data: bytes) -> bytes:
    if _blake3 is not None:
        return _blake3.blake3(data).digest()
    return _blake3_pure(data)


def digest(data: bytes) -> int:
    """The 96-bit target the signature must map to."""
    raw = _blake3_digest(data)
    return int.from_bytes(raw[4:16], "little")


def sign(bytecode: bytes) -> bytes:
    """Return ``bytecode`` with the client's 24-byte signature trailer."""
    if not bytecode:
        raise ValueError("bytecode is empty")
    if not bytecode[0]:
        raise ValueError("bytecode is a compiler error chunk")
    if len(bytecode) > MAXIMUM_PAYLOAD:
        raise ValueError("bytecode exceeds maximum payload size")

    body = bytearray(bytecode)
    if len(body) < MINIMUM_PAYLOAD:
        body.extend(b"\x00" * (MINIMUM_PAYLOAD - len(body)))

    target = digest(bytes(body))
    signature = solver().solve(target)
    trailer = bytearray(_bits_to_bytes(signature))
    key = PROFILE_KEY.to_bytes(4, "little")
    for index in range(4):
        trailer.append(trailer[index] ^ key[index])
    for index in range(4):
        trailer.append(trailer[index] ^ PROFILE_MARKER[index])
    body.extend(trailer)
    return bytes(body)


def verify(bytecode: bytes) -> bool:
    if len(bytecode) < TRAILER_SIZE or not bytecode[0]:
        return False
    body, trailer = bytecode[:-TRAILER_SIZE], bytecode[-TRAILER_SIZE:]
    signature = int.from_bytes(trailer[:16], "little")
    key = PROFILE_KEY.to_bytes(4, "little")
    for index in range(4):
        if trailer[16 + index] ^ trailer[index] != key[index]:
            return False
        if trailer[20 + index] ^ trailer[index] != PROFILE_MARKER[index]:
            return False
    return solver().evaluate(signature) == digest(body)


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
