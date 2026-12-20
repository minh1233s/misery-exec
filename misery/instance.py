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

    def set_bytecode(self, bytecode: bytes):
        """Swap the script data buffer. Returns a revert callable or None.

        On failure the reason is stored on ``self.last_write_error``.
        """
        self.last_write_error = ""
        if not self.address:
            self.last_write_error = "module address 0"
            return None
        ptr = self.mem.read_u64(self.address + self.script_pointer_offset())
        if not ptr:
            self.last_write_error = (
                f"script pointer read 0 at +{self.script_pointer_offset():#x}")
            return None
        old_buf = self.mem.read_u64(ptr + offsets.script.pointer)
        old_size = self.mem.read_u64(ptr + offsets.script.size)
        old_capacity = self.mem.read_u64(ptr + offsets.script.capacity)
        old_key = self.mem.read_u64(ptr + offsets.script.cache_key)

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

        self.mem.write_u64(ptr + offsets.script.pointer, new_buf)
        self.mem.write_u64(ptr + offsets.script.size, len(bytecode))
        self.mem.write_u64(ptr + offsets.script.capacity, len(bytecode))
        # force the client to recompile from the new buffer
        new_key = old_key ^ (0x9E3779B97F4A7C15 & 0xFFFFFFFFFFFFFFFF)
        self.mem.write_u64(ptr + offsets.script.cache_key, new_key)

        # verify before the client can unload/free the struct: read the size
        # back through the same struct we just wrote.  A failed write or a
        # stale pointer shows up here as a mismatch, not at trigger time.
        readback = self.mem.read_u64(ptr + offsets.script.size)
        if readback != len(bytecode):
            self.last_write_error = (
                f"size read-back {readback:#x} != {len(bytecode):#x} "
                f"(struct ptr {ptr:#x}, old size {old_size:#x}, "
                f"size offset +{offsets.script.size:#x})")
            self.mem.write_u64(ptr + offsets.script.pointer, old_buf)
            self.mem.write_u64(ptr + offsets.script.size, old_size)
            self.mem.write_u64(ptr + offsets.script.capacity, old_capacity)
            self.mem.write_u64(ptr + offsets.script.cache_key, old_key)
            self.mem.free(new_buf)
            return None

        def revert():
            self.mem.write_u64(ptr + offsets.script.pointer, old_buf)
            self.mem.write_u64(ptr + offsets.script.size, old_size)
            self.mem.write_u64(ptr + offsets.script.capacity, old_capacity)
            self.mem.write_u64(ptr + offsets.script.cache_key, old_key)
            self.mem.free(new_buf)

        revert.ptr = ptr
        return revert
