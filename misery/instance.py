"""Instance traversal over external process memory."""

from __future__ import annotations

import struct
from typing import List, Optional

from . import offsets
from .memory import Memory


def _clean(s: str) -> str:
    end = len(s)
    while end > 0 and (s[end - 1] == " " or s[end - 1] == "\0" or ord(s[end - 1]) < 0x20):
        end -= 1
    return s[:end]


_VALIDATED_CHILD_STRIDE: int | None = None
_SCRIPT_LAYOUT_CHOICE: dict | None = None


def _script_layout_candidates() -> list[dict]:
    """Bytecode struct layouts from fetched headers, best-supported first."""
    active = offsets.script
    layouts: list[dict] = []
    seen: set[tuple] = set()

    def add(layout: dict) -> None:
        pointer = layout.get("pointer")
        size = layout.get("size")
        capacity = layout.get("capacity")
        cache_key = layout.get("cache_key")
        module_bytecode = layout.get("module_bytecode")
        if not module_bytecode or not pointer or not size:
            return
        key = (module_bytecode, pointer, size, capacity, cache_key)
        if key in seen:
            return
        seen.add(key)
        layouts.append({
            "module_bytecode": module_bytecode,
            "pointer": pointer,
            "size": size,
            "capacity": capacity,
            "cache_key": cache_key,
            "source": layout.get("source", "?"),
            "version": layout.get("version", ""),
            "votes": layout.get("votes", 0),
        })

    if _SCRIPT_LAYOUT_CHOICE is not None:
        add(_SCRIPT_LAYOUT_CHOICE)
    for layout in list(getattr(offsets, "SCRIPT_LAYOUTS", []) or []):
        add(layout)
    if not layouts:
        # no fetched header described the struct; fall back to the snapshot
        add({
            "module_bytecode": active.modulescript.pointer,
            "pointer": active.pointer,
            "size": active.size,
            "capacity": active.capacity,
            "cache_key": active.cache_key,
            "source": "active",
            "version": offsets.CLIENT_VERSION,
        })
    return layouts


def _valid_child_pointer(mem: Memory, addr: int) -> bool:
    desc = mem.read_u64(addr + offsets.instance.class_desc)
    if not desc:
        return False
    return bool(mem.read_u64(desc + offsets.instance.class_name))


class Instance:
    __slots__ = ("mem", "address", "last_write_error")

    def __init__(self, mem: Memory, address: int):
        self.mem = mem
        self.address = int(address or 0)
        self.last_write_error = ""

    def __bool__(self):
        return self.address != 0

    def __eq__(self, other):
        return isinstance(other, Instance) and other.address == self.address

    def __hash__(self):
        return hash(self.address)

    def __repr__(self):
        return f"Instance(0x{self.address:x}, {self.class_name()!r}, {self.name()!r})"

    # -- strings -----------------------------------------------------------
    @staticmethod
    def read_std_string(mem: Memory, addr: int) -> str:
        if not addr:
            return ""
        raw = mem.read(addr, 32)
        if not raw:
            return ""
        ptr_or_buf0, ptr_or_buf1, size, cap = struct.unpack("<QQQQ", raw)
        if size > 0x1000 or cap > 0x10000 or size > cap:
            return ""
        if not size:
            return ""
        data = ptr_or_buf0 if cap > 15 else addr
        if not data:
            return ""
        buf = mem.read(data, size)
        if not buf:
            return ""
        return buf.decode("utf-8", "replace")

    def name(self) -> str:
        if not self.address:
            return ""
        container = self.mem.read_u64(self.address + offsets.instance.name)
        if not container:
            return ""
        s = self.read_std_string(self.mem, container)
        if s:
            return _clean(s)
        return _clean(self.mem.read_cstring(container))

    def class_name(self) -> str:
        if not self.address:
            return ""
        desc = self.mem.read_u64(self.address + offsets.instance.class_desc)
        if not desc:
            return ""
        sptr = self.mem.read_u64(desc + offsets.instance.class_name)
        if not sptr:
            return ""
        s = self.read_std_string(self.mem, sptr)
        if s:
            return _clean(s)
        return _clean(self.mem.read_cstring(sptr, 128))

    # -- tree --------------------------------------------------------------
    def get_children(self) -> List["Instance"]:
        global _VALIDATED_CHILD_STRIDE
        if not self.address:
            return []
        container = self.mem.read_u64(self.address + offsets.instance.children_start)
        if not container:
            return []
        begin = self.mem.read_u64(container)
        end = self.mem.read_u64(container + offsets.instance.children_end)
        if not begin or not end or end <= begin:
            return []

        strides: list[int] = []
        for stride in (_VALIDATED_CHILD_STRIDE, 8, 0x10):
            if stride and 0 < stride <= 0x100 and stride not in strides:
                strides.append(stride)

        best = None
        for stride in strides:
            count = (end - begin) // stride
            if not count or count > 0x4000:
                continue
            raw = self.mem.read(begin, count * stride)
            if not raw:
                continue
            children: List[Instance] = []
            sample = min(count, 32)
            valid = 0
            for i in range(count):
                child = struct.unpack_from("<Q", raw, i * stride)[0]
                if not child:
                    continue
                children.append(Instance(self.mem, child))
                if i < sample and _valid_child_pointer(self.mem, child):
                    valid += 1
            ratio = valid / sample if sample else 0.0
            configured = getattr(offsets.instance, "child_stride", 0)
            result = (ratio, stride == configured, stride, children)
            if best is None or result[:2] > best[:2]:
                best = result

        if best is None:
            return []
        _VALIDATED_CHILD_STRIDE = best[2]
        return best[3]

    def find_first_child(self, target: str) -> "Instance":
        for c in self.get_children():
            if c.name() == target:
                return c
        return Instance(self.mem, 0)

    def find_first_child_of_class(self, target: str) -> "Instance":
        for c in self.get_children():
            if c.class_name() == target:
                return c
        return Instance(self.mem, 0)

    def find(self, path) -> "Instance":
        cur = self
        for part in path:
            if not cur:
                return Instance(self.mem, 0)
            cur = cur.find_first_child(part)
        return cur

    def parent(self) -> "Instance":
        if not self.address:
            return Instance(self.mem, 0)
        return Instance(self.mem, self.mem.read_u64(self.address + offsets.instance.parent))

    def value(self) -> "Instance":
        # value_base removed; return empty instance for non-script values
        return Instance(self.mem, 0)

    # -- script ------------------------------------------------------------
    def script_pointer_offset(self) -> int:
        class_name = self.class_name()
        if class_name == "LocalScript":
            return offsets.script.localscript.pointer
        if class_name == "Script":
            return offsets.script.script_pointer
        return offsets.script.modulescript.pointer

    def set_module_state(self, value: int = 0) -> bool:
        return self.mem.write_i32(
            self.address + offsets.script.modulescript.module_state, value)

    def set_core_script_bits(self, bits: int = 0x3) -> bool:
        return self.mem.write_u64(
            self.address + offsets.script.modulescript.core_script, bits)

    def _resolve_script_layout(self):
        """Find the fetched bytecode layout that matches the live module.

        Every header in the chain may describe a different ByteCode struct.
        The real one has a readable struct whose size is sane and whose data
        pointer reads back.  Returns (layout, ptr, old_buf, old_size,
        old_capacity, old_key) or None (reason stored in last_write_error).
        """
        global _SCRIPT_LAYOUT_CHOICE
        diag: list[str] = []
        best = None
        for layout in _script_layout_candidates():
            mod_off = layout["module_bytecode"]
            p_off = layout["pointer"]
            s_off = layout["size"]
            ptr = self.mem.read_u64(self.address + mod_off)
            label = (f"{layout.get('source', '?')}[+{mod_off:#x}->{ptr:#x}]")
            if ptr < 0x10000:
                diag.append(label + " low")
                continue
            c_off = layout.get("capacity")
            k_off = layout.get("cache_key")
            span = max(0x40, p_off + 8, s_off + 8,
                       (c_off or 0) + 8, (k_off or 0) + 8)
            raw = self.mem.read(ptr, span)
            if not raw:
                diag.append(label + " unreadable")
                continue
            old_size = struct.unpack_from("<Q", raw, s_off)[0]
            old_buf = struct.unpack_from("<Q", raw, p_off)[0]
            if not (0 < old_size <= 0x10000000) or old_buf < 0x10000:
                diag.append(f"{label} size={old_size:#x} buf={old_buf:#x}")
                continue
            if self.mem.read(old_buf, min(old_size, 16)) is None:
                diag.append(f"{label} buffer {old_buf:#x} unreadable")
                continue
            old_capacity = (struct.unpack_from("<Q", raw, c_off)[0]
                            if c_off is not None else 0)
            old_key = (struct.unpack_from("<Q", raw, k_off)[0]
                       if k_off is not None else 0)
            score = (layout.get("votes", 0), old_size)
            if best is None or score > best[0]:
                best = (score, layout, ptr, old_buf, old_size,
                        old_capacity, old_key)
        if best is None:
            self.last_write_error = (
                "no bytecode layout matched the live module ("
                + "; ".join(diag[:6]) + ")")
            return None
        _SCRIPT_LAYOUT_CHOICE = best[1]
        return best[1:]

    def set_bytecode(self, bytecode: bytes):
        """Swap the script data buffer. Returns a revert callable or None.

        On failure the reason is stored on ``self.last_write_error``.
        """
        self.last_write_error = ""
        if not self.address:
            self.last_write_error = "module address 0"
            return None
        if not bytecode:
            self.last_write_error = "payload is empty"
            return None
        resolved = self._resolve_script_layout()
        if resolved is None:
            return None
        layout, ptr, old_buf, old_size, old_capacity, old_key = resolved
        p_off = layout["pointer"]
        s_off = layout["size"]
        c_off = layout.get("capacity")
        k_off = layout.get("cache_key")
        layout_name = f"{layout.get('source', '?')}@{layout.get('version', '?')}"
        # only touch optional fields when the struct shows a plausible value
        write_cap = c_off is not None and 0 < old_capacity <= 0x10000000
        write_key = k_off is not None

        new_buf = self.mem.allocate(len(bytecode))
        if not new_buf:
            self.last_write_error = "remote allocation failed"
            return None
        if not self.mem.write(new_buf, bytecode):
            self.mem.free(new_buf)
            self.last_write_error = "payload write failed"
            return None
        verify = self.mem.read(new_buf, len(bytecode))
        if verify != bytecode:
            self.mem.free(new_buf)
            self.last_write_error = "payload read-back mismatch"
            return None

        # write a struct field, falling back to a page-protect round trip when
        # the plain write is refused (guarded/read-only page)
        write_status = []

        def put_field(offset: int, value: int, label: str) -> bool:
            if self.mem.write_u64(ptr + offset, value):
                write_status.append(f"{label}=ok")
                return True
            ok2 = self.mem.write_protected(
                ptr + offset, struct.pack("<Q", value & 0xFFFFFFFFFFFFFFFF))
            write_status.append(f"{label}={'prot' if ok2 else 'FAIL'}")
            return ok2

        def restore_original() -> None:
            # best-effort restore; original values are the only safe fallback
            self.mem.write_u64(ptr + p_off, old_buf)
            self.mem.write_u64(ptr + s_off, old_size)
            if write_cap:
                self.mem.write_u64(ptr + c_off, old_capacity)
            if write_key:
                self.mem.write_u64(ptr + k_off, old_key)

        buf_ok = put_field(p_off, new_buf, "buf")
        size_ok = put_field(s_off, len(bytecode), "size")
        cap_ok = put_field(c_off, len(bytecode), "cap") if write_cap else True
        # force the client to recompile from the new buffer
        new_key = old_key ^ (0x9E3779B97F4A7C15 & 0xFFFFFFFFFFFFFFFF)
        key_ok = put_field(k_off, new_key, "key") if write_key else True

        # every field must land; a partial write can leave a live script in an
        # inconsistent state (e.g. new size with old pointer)
        if not (buf_ok and size_ok and cap_ok and key_ok):
            self.last_write_error = (
                f"bytecode field write failed (layout {layout_name}, "
                f"struct ptr {ptr:#x}, "
                f"writes [{' '.join(write_status)}], "
                f"last_error {self.mem.last_error:#x})")
            restore_original()
            self.mem.free(new_buf)
            return None

        # verify before the client can unload/free the struct: read the size
        # back through the same struct we just wrote.  A failed write or a
        # stale pointer shows up here as a mismatch, not at trigger time.
        readback = self.mem.read_u64(ptr + s_off)
        readback_buf = self.mem.read_u64(ptr + p_off)
        if readback != len(bytecode) or readback_buf != new_buf:
            probe = self.mem.read(ptr, 0x40)
            probe_hex = probe.hex() if probe else "unreadable"
            self.last_write_error = (
                f"write verification failed ({readback:#x} != {len(bytecode):#x}, "
                f"buf {readback_buf:#x} != {new_buf:#x}, "
                f"layout {layout_name}, "
                f"struct ptr {ptr:#x}, old size {old_size:#x}, "
                f"size offset +{s_off:#x}, "
                f"writes [{' '.join(write_status)}], "
                f"last_error {self.mem.last_error:#x}, "
                f"struct {probe_hex[:128]})")
            restore_original()
            self.mem.free(new_buf)
            return None

        state = {"done": False}

        def revert():
            if state["done"]:
                return
            restore_original()
            self.mem.free(new_buf)
            state["done"] = True

        revert.ptr = ptr
        revert.size_offset = s_off
        revert.layout = layout_name
        return revert
