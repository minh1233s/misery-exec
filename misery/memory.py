"""Win32 process memory access via ctypes (no native code).

Uses the Nt* syscall wrappers for read/write like misery does, with the plain
Win32 APIs as a fallback.  Everything here is pure Python.
"""

from __future__ import annotations

import ctypes
import struct
import time
from ctypes import wintypes
from typing import Optional

kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
ntdll = ctypes.WinDLL("ntdll", use_last_error=True)

# access rights
PROCESS_VM_READ = 0x0010
PROCESS_VM_WRITE = 0x0020
PROCESS_VM_OPERATION = 0x0008
PROCESS_QUERY_INFORMATION = 0x0400

PAGE_READWRITE = 0x04
PAGE_EXECUTE_READWRITE = 0x40
MEM_COMMIT = 0x1000
MEM_RESERVE = 0x2000
MEM_RELEASE = 0x8000

TH32CS_SNAPMODULE = 0x00000008
TH32CS_SNAPMODULE32 = 0x00000010
TH32CS_SNAPPROCESS = 0x00000002
INVALID_HANDLE_VALUE = ctypes.c_void_p(-1).value

# ---------------------------------------------------------------------------
# ntdll structs/prototypes
# ---------------------------------------------------------------------------


class UNICODE_STRING(ctypes.Structure):
    _fields_ = [
        ("Length", wintypes.USHORT),
        ("MaximumLength", wintypes.USHORT),
        ("Buffer", wintypes.LPWSTR),
    ]


class OBJECT_ATTRIBUTES(ctypes.Structure):
    _fields_ = [
        ("Length", wintypes.ULONG),
        ("RootDirectory", wintypes.HANDLE),
        ("ObjectName", ctypes.POINTER(UNICODE_STRING)),
        ("Attributes", wintypes.ULONG),
        ("SecurityDescriptor", ctypes.c_void_p),
        ("SecurityQualityOfService", ctypes.c_void_p),
    ]


class CLIENT_ID(ctypes.Structure):
    _fields_ = [
        ("UniqueProcess", wintypes.HANDLE),
        ("UniqueThread", wintypes.HANDLE),
    ]


_ntopenprocess = ntdll.NtOpenProcess
_ntopenprocess.argtypes = [
    ctypes.POINTER(wintypes.HANDLE),
    wintypes.DWORD,
    ctypes.POINTER(OBJECT_ATTRIBUTES),
    ctypes.POINTER(CLIENT_ID),
]
_ntopenprocess.restype = ctypes.c_int32

_ntread = ntdll.NtReadVirtualMemory
_ntread.argtypes = [
    wintypes.HANDLE,
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_size_t,
    ctypes.POINTER(ctypes.c_size_t),
]
_ntread.restype = ctypes.c_int32

_ntwrite = ntdll.NtWriteVirtualMemory
_ntwrite.argtypes = list(_ntread.argtypes)
_ntwrite.restype = ctypes.c_int32

_ntprotect = ntdll.NtProtectVirtualMemory
_ntprotect.argtypes = [
    wintypes.HANDLE,
    ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.c_size_t),
    wintypes.DWORD,
    ctypes.POINTER(wintypes.DWORD),
]
_ntprotect.restype = ctypes.c_int32

kernel32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
kernel32.OpenProcess.restype = wintypes.HANDLE
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
kernel32.CloseHandle.restype = wintypes.BOOL

kernel32.ReadProcessMemory.argtypes = [
    wintypes.HANDLE,
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_size_t,
    ctypes.POINTER(ctypes.c_size_t),
]
kernel32.ReadProcessMemory.restype = wintypes.BOOL
kernel32.WriteProcessMemory.argtypes = kernel32.ReadProcessMemory.argtypes
kernel32.WriteProcessMemory.restype = wintypes.BOOL

kernel32.VirtualAllocEx.argtypes = [
    wintypes.HANDLE,
    ctypes.c_void_p,
    ctypes.c_size_t,
    wintypes.DWORD,
    wintypes.DWORD,
]
kernel32.VirtualAllocEx.restype = ctypes.c_void_p
kernel32.VirtualFreeEx.argtypes = [
    wintypes.HANDLE,
    ctypes.c_void_p,
    ctypes.c_size_t,
    wintypes.DWORD,
]
kernel32.VirtualFreeEx.restype = wintypes.BOOL
kernel32.VirtualProtectEx.argtypes = [
    wintypes.HANDLE,
    ctypes.c_void_p,
    ctypes.c_size_t,
    wintypes.DWORD,
    ctypes.POINTER(wintypes.DWORD),
]
kernel32.VirtualProtectEx.restype = wintypes.BOOL


class MODULEENTRY32W(ctypes.Structure):
    _fields_ = [
        ("dwSize", wintypes.DWORD),
        ("th32ModuleID", wintypes.DWORD),
        ("th32ProcessID", wintypes.DWORD),
        ("GlblcntUsage", wintypes.DWORD),
        ("ProccntUsage", wintypes.DWORD),
        ("modBaseAddr", ctypes.c_void_p),
        ("modBaseSize", wintypes.DWORD),
        ("hModule", wintypes.HMODULE),
        ("szModule", wintypes.WCHAR * 256),
        ("szExePath", wintypes.WCHAR * 260),
    ]


class PROCESSENTRY32W(ctypes.Structure):
    _fields_ = [
        ("dwSize", wintypes.DWORD),
        ("cntUsage", wintypes.DWORD),
        ("th32ProcessID", wintypes.DWORD),
        ("th32DefaultHeapID", ctypes.c_void_p),
        ("th32ModuleID", wintypes.DWORD),
        ("cntThreads", wintypes.DWORD),
        ("th32ParentProcessID", wintypes.DWORD),
        ("pcPriClassBase", wintypes.LONG),
        ("dwFlags", wintypes.DWORD),
        ("szExeFile", wintypes.WCHAR * 260),
    ]


kernel32.CreateToolhelp32Snapshot.argtypes = [wintypes.DWORD, wintypes.DWORD]
kernel32.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
kernel32.Module32FirstW.argtypes = [wintypes.HANDLE, ctypes.POINTER(MODULEENTRY32W)]
kernel32.Module32FirstW.restype = wintypes.BOOL
kernel32.Module32NextW.argtypes = [wintypes.HANDLE, ctypes.POINTER(MODULEENTRY32W)]
kernel32.Module32NextW.restype = wintypes.BOOL
kernel32.Process32FirstW.argtypes = [wintypes.HANDLE, ctypes.POINTER(PROCESSENTRY32W)]
kernel32.Process32FirstW.restype = wintypes.BOOL
kernel32.Process32NextW.argtypes = [wintypes.HANDLE, ctypes.POINTER(PROCESSENTRY32W)]
kernel32.Process32NextW.restype = wintypes.BOOL


def find_process_ids(image_name: str):
    """Return all PIDs whose executable name matches (case-insensitive)."""
    snap = kernel32.CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0)
    if not snap or snap == INVALID_HANDLE_VALUE:
        return []
    out = []
    entry = PROCESSENTRY32W()
    entry.dwSize = ctypes.sizeof(entry)
    ok = kernel32.Process32FirstW(snap, ctypes.byref(entry))
    while ok:
        if entry.szExeFile.lower() == image_name.lower():
            out.append(int(entry.th32ProcessID))
        ok = kernel32.Process32NextW(snap, ctypes.byref(entry))
    kernel32.CloseHandle(snap)
    return out


def process_image_path(pid: int) -> str:
    """Full executable path of pid via the PEB, toolhelp snapshot as fallback."""
    def to_dos(path: str) -> str:
        # PEB gives NT-device paths; rewrite \Device\HarddiskVolumeN to X:\
        if path.startswith("\\Device\\"):
            try:
                n = ctypes.WinDLL("kernel32", use_last_error=True)
                size = 512
                buf = ctypes.create_unicode_buffer(size)
                for i in range(ord("A"), ord("Z") + 1):
                    letter = f"{chr(i)}:"
                    if n.QueryDosDeviceW(letter, buf, size):
                        if path.startswith(buf.value):
                            return letter + path[len(buf.value):]
            except Exception:
                pass
        return path

    try:
        ntdll = ctypes.WinDLL("ntdll", use_last_error=True)
        kernel32_local = ctypes.WinDLL("kernel32", use_last_error=True)
        h = kernel32_local.OpenProcess(0x1000, False, pid)  # QUERY_LIMITED
        if h:
            try:
                # UNICODE_STRING: { USHORT Length; USHORT MaxLength; pad; PWSTR Buffer }
                buf = ctypes.create_string_buffer(1024)
                ret_len = ctypes.c_size_t(0)
                st = ntdll.NtQueryInformationProcess(
                    ctypes.c_void_p(h), 27, buf, 1024, ctypes.byref(ret_len))
                if st >= 0:
                    length, _max = struct.unpack_from("<HH", buf.raw, 0)
                    ptr = struct.unpack_from("<Q", buf.raw, 8)[0]
                    if ptr and length:
                        return to_dos(ctypes.wstring_at(ptr, length // 2))
            finally:
                kernel32_local.CloseHandle(h)
    except Exception:
        pass
    snap = kernel32.CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0)
    if not snap or snap == INVALID_HANDLE_VALUE:
        return ""
    result = ""
    entry = PROCESSENTRY32W()
    entry.dwSize = ctypes.sizeof(entry)
    ok = kernel32.Process32FirstW(snap, ctypes.byref(entry))
    while ok:
        if int(entry.th32ProcessID) == pid:
            result = entry.szExeFile
            break
        ok = kernel32.Process32NextW(snap, ctypes.byref(entry))
    kernel32.CloseHandle(snap)
    return result


class Memory:
    def __init__(self, pid: int):
        self.pid = int(pid)
        self.handle = None
        self.base_addr = 0
        self.last_error = 0
        self.open_method = ""
        self._open()

    # -- handle ------------------------------------------------------------
    def _open(self):
        access = (PROCESS_VM_READ | PROCESS_VM_WRITE |
                  PROCESS_VM_OPERATION | PROCESS_QUERY_INFORMATION)
        cid = CLIENT_ID()
        cid.UniqueProcess = ctypes.c_void_p(self.pid)
        cid.UniqueThread = None
        oa = OBJECT_ATTRIBUTES()
        oa.Length = ctypes.sizeof(oa)
        h = wintypes.HANDLE()
        st = _ntopenprocess(ctypes.byref(h), access, ctypes.byref(oa), ctypes.byref(cid))
        if st >= 0 and h.value:
            self.handle = h.value
            self.open_method = "nt"
        else:
            self.last_error = st
            self.handle = kernel32.OpenProcess(access, False, self.pid)
            self.open_method = "k32"
        if not self.handle:
            # handle stripped by the client's OpenProcess callback: walk the
            # system handle table and duplicate a handle another process holds
            from . import bypass
            dup, method = bypass.acquire_handle(self.pid)
            if dup:
                self.handle = dup
                self.open_method = method
        if not self.handle:
            raise OSError(f"could not open process {self.pid} "
                          f"(status {self.last_error:#x}, handle table exhausted)")
        self.base_addr = self.module_base("RobloxPlayerBeta.exe")

    def close(self):
        if self.handle:
            kernel32.CloseHandle(self.handle)
            self.handle = None

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()

    @property
    def attached(self) -> bool:
        return bool(self.handle)

    # -- raw IO ------------------------------------------------------------
    def read(self, addr: int, size: int) -> Optional[bytes]:
        if not self.handle or not addr or size <= 0:
            return None
        buf = ctypes.create_string_buffer(size)
        got = ctypes.c_size_t(0)
        st = _ntread(self.handle, ctypes.c_void_p(addr), buf, size, ctypes.byref(got))
        if st >= 0 and got.value == size:
            return buf.raw
        got2 = ctypes.c_size_t(0)
        ok = kernel32.ReadProcessMemory(
            self.handle, ctypes.c_void_p(addr), buf, size, ctypes.byref(got2))
        if ok and got2.value == size:
            return buf.raw
        self.last_error = st if st < 0 else ctypes.get_last_error()
        return None

    def write(self, addr: int, data: bytes) -> bool:
        if not self.handle or not addr:
            return False
        n = len(data)
        buf = ctypes.create_string_buffer(data, n)
        put = ctypes.c_size_t(0)
        st = _ntwrite(self.handle, ctypes.c_void_p(addr), buf, n, ctypes.byref(put))
        if st >= 0 and put.value == n:
            return True
        put2 = ctypes.c_size_t(0)
        ok = kernel32.WriteProcessMemory(
            self.handle, ctypes.c_void_p(addr), buf, n, ctypes.byref(put2))
        if ok and put2.value == n:
            return True
        self.last_error = st if st < 0 else ctypes.get_last_error()
        return False

    def write_protected(self, addr: int, data: bytes) -> bool:
        old = wintypes.DWORD(0)
        if not self.protect(addr, len(data), PAGE_EXECUTE_READWRITE, old):
            return False
        ok = self.write(addr, data)
        restore = wintypes.DWORD(0)
        self.protect(addr, len(data), old.value, restore)
        return ok

    # -- typed helpers -----------------------------------------------------
    def read_u8(self, addr: int) -> int:
        b = self.read(addr, 1)
        return b[0] if b else 0

    def read_bool(self, addr: int) -> bool:
        return self.read_u8(addr) != 0

    def read_u16(self, addr: int) -> int:
        b = self.read(addr, 2)
        return struct.unpack("<H", b)[0] if b else 0

    def read_u32(self, addr: int) -> int:
        b = self.read(addr, 4)
        return struct.unpack("<I", b)[0] if b else 0

    def read_i32(self, addr: int) -> int:
        b = self.read(addr, 4)
        return struct.unpack("<i", b)[0] if b else 0

    def read_u64(self, addr: int) -> int:
        b = self.read(addr, 8)
        return struct.unpack("<Q", b)[0] if b else 0

    def read_i64(self, addr: int) -> int:
        b = self.read(addr, 8)
        return struct.unpack("<q", b)[0] if b else 0

    def read_float(self, addr: int) -> float:
        b = self.read(addr, 4)
        return struct.unpack("<f", b)[0] if b else 0.0

    def read_double(self, addr: int) -> float:
        b = self.read(addr, 8)
        return struct.unpack("<d", b)[0] if b else 0.0

    def read_cstring(self, addr: int, max_len: int = 512) -> str:
        out = bytearray()
        while len(out) < max_len:
            to_page = 0x1000 - (addr & 0xFFF)
            n = min(64, to_page, max_len - len(out))
            chunk = self.read(addr, n)
            if not chunk:
                break
            z = chunk.find(b"\0")
            if z >= 0:
                out += chunk[:z]
                break
            out += chunk
            addr += n
        return out.decode("utf-8", "replace")

    def write_u8(self, addr: int, value: int) -> bool:
        return self.write(addr, struct.pack("<B", value & 0xFF))

    def write_bool(self, addr: int, value: bool) -> bool:
        return self.write_u8(addr, 1 if value else 0)

    def write_u32(self, addr: int, value: int) -> bool:
        return self.write(addr, struct.pack("<I", value & 0xFFFFFFFF))

    def write_i32(self, addr: int, value: int) -> bool:
        return self.write(addr, struct.pack("<i", int(value)))

    def write_u64(self, addr: int, value: int) -> bool:
        return self.write(addr, struct.pack("<Q", value & 0xFFFFFFFFFFFFFFFF))

    # -- allocation --------------------------------------------------------
    def allocate(self, size: int, protect: int = PAGE_READWRITE) -> int:
        if not self.handle:
            return 0
        addr = kernel32.VirtualAllocEx(
            self.handle, None, size, MEM_COMMIT | MEM_RESERVE, protect)
        return int(addr or 0)

    def free(self, addr: int) -> bool:
        if not self.handle or not addr:
            return False
        return bool(kernel32.VirtualFreeEx(self.handle, ctypes.c_void_p(addr), 0, MEM_RELEASE))

    def protect(self, addr: int, size: int, new_protect: int,
                old_protect: wintypes.DWORD = None) -> bool:
        if not self.handle:
            return False
        old = old_protect if old_protect is not None else wintypes.DWORD(0)
        return bool(kernel32.VirtualProtectEx(
            self.handle, ctypes.c_void_p(addr), size, new_protect, ctypes.byref(old)))

    # -- modules -----------------------------------------------------------
    def module_base(self, module_name: str) -> int:
        snap = kernel32.CreateToolhelp32Snapshot(
            TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, self.pid)
        if not snap or snap == INVALID_HANDLE_VALUE:
            return 0
        entry = MODULEENTRY32W()
        entry.dwSize = ctypes.sizeof(entry)
        result = 0
        ok = kernel32.Module32FirstW(snap, ctypes.byref(entry))
        while ok:
            if entry.szModule.lower() == module_name.lower():
                result = int(entry.modBaseAddr or 0)
                break
            ok = kernel32.Module32NextW(snap, ctypes.byref(entry))
        kernel32.CloseHandle(snap)
        return result

    def wait_for_module(self, module_name: str, timeout: float = 30.0) -> int:
        deadline = time.time() + timeout
        while time.time() < deadline:
            base = self.module_base(module_name)
            if base:
                return base
            time.sleep(0.1)
        return 0
