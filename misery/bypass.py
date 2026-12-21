"""Handle-acquisition bypass for stripped OpenProcess calls.

When a protected client strips PROCESS_VM_* rights at open time
(ObRegisterCallbacks in the anti-cheat), direct NtOpenProcess fails with
STATUS_ACCESS_DENIED.  Other processes on the system already hold handles
with full rights (opened before the callback registered, or granted to
whitelisted brokers).  This module walks the system handle table with
NtQuerySystemInformation(SystemExtendedHandleInformation), finds handles
to the target PID, and duplicates them into this process via
DuplicateHandle -- the rights ride along with the duplicated handle.

Pure ctypes; no native code, no driver.
"""

from __future__ import annotations

import ctypes
from ctypes import wintypes
from typing import List, Optional, Tuple

kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
ntdll = ctypes.WinDLL("ntdll", use_last_error=True)
advapi32 = ctypes.WinDLL("advapi32", use_last_error=True)

# rights
PROCESS_DUP_HANDLE = 0x0040
PROCESS_QUERY_LIMITED_INFORMATION = 0x1000
PROCESS_VM_READ = 0x0010
PROCESS_VM_WRITE = 0x0020
PROCESS_VM_OPERATION = 0x0008
PROCESS_QUERY_INFORMATION = 0x0400
PROCESS_ALL_ACCESS = 0x1FFFFF

NEEDED_RW = PROCESS_VM_READ | PROCESS_VM_WRITE | PROCESS_VM_OPERATION
NEEDED_QUERY = PROCESS_QUERY_INFORMATION | PROCESS_QUERY_LIMITED_INFORMATION

DUPLICATE_SAME_ACCESS = 0x0002
SystemExtendedHandleInformation = 0x40
SystemHandleInformationMaxBuffer = 64 * 1024 * 1024  # refuse tables above this

_ntquery = ntdll.NtQuerySystemInformation
_ntquery.argtypes = [
    wintypes.ULONG,
    ctypes.c_void_p,
    wintypes.ULONG,
    ctypes.POINTER(wintypes.ULONG),
]
_ntquery.restype = ctypes.c_long  # NTSTATUS

_ntdup = kernel32.DuplicateHandle
_ntdup.argtypes = [
    wintypes.HANDLE,   # source process
    wintypes.HANDLE,   # source handle
    wintypes.HANDLE,   # target process (None = self)
    ctypes.POINTER(wintypes.HANDLE),
    wintypes.DWORD,    # desired access (ignored with DUPLICATE_SAME_ACCESS)
    wintypes.BOOL,     # inherit
    wintypes.DWORD,    # options
]
_ntdup.restype = wintypes.BOOL

kernel32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
kernel32.OpenProcess.restype = wintypes.HANDLE
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
kernel32.CloseHandle.restype = wintypes.BOOL
kernel32.GetProcessId.argtypes = [wintypes.HANDLE]
kernel32.GetProcessId.restype = wintypes.DWORD
kernel32.GetCurrentProcess.argtypes = []
kernel32.GetCurrentProcess.restype = wintypes.HANDLE  # pseudo-handle -1; NULL is not valid for DuplicateHandle
kernel32.GetCurrentProcessId.argtypes = []
kernel32.GetCurrentProcessId.restype = wintypes.DWORD
kernel32.GetLastError.argtypes = []
kernel32.GetLastError.restype = wintypes.DWORD

# --- debug privilege (best effort) -----------------------------------------
TOKEN_ADJUST_PRIVILEGES = 0x0020
TOKEN_QUERY = 0x0008
SE_PRIVILEGE_ENABLED = 0x00000002


class LUID(ctypes.Structure):
    _fields_ = [("LowPart", wintypes.DWORD), ("HighPart", wintypes.LONG)]


class LUID_AND_ATTRIBUTES(ctypes.Structure):
    _fields_ = [("Luid", LUID), ("Attributes", wintypes.DWORD)]


class TOKEN_PRIVILEGES(ctypes.Structure):
    _fields_ = [
        ("PrivilegeCount", wintypes.DWORD),
        ("Privileges", LUID_AND_ATTRIBUTES * 1),
    ]


advapi32.OpenProcessToken.argtypes = [wintypes.HANDLE, wintypes.DWORD, ctypes.POINTER(wintypes.HANDLE)]
advapi32.OpenProcessToken.restype = wintypes.BOOL
advapi32.LookupPrivilegeValueW.argtypes = [wintypes.LPCWSTR, wintypes.LPCWSTR, ctypes.POINTER(LUID)]
advapi32.LookupPrivilegeValueW.restype = wintypes.BOOL
advapi32.AdjustTokenPrivileges.argtypes = [
    wintypes.HANDLE, wintypes.BOOL, ctypes.POINTER(TOKEN_PRIVILEGES),
    wintypes.DWORD, ctypes.c_void_p, ctypes.c_void_p,
]
advapi32.AdjustTokenPrivileges.restype = wintypes.BOOL

_DEBUG_PRIV_ENABLED = False


def enable_debug_privilege() -> bool:
    """Enable SeDebugPrivilege for this process. Best effort."""
    global _DEBUG_PRIV_ENABLED
    if _DEBUG_PRIV_ENABLED:
        return True
    token = wintypes.HANDLE()
    if not advapi32.OpenProcessToken(
            kernel32.GetCurrentProcess(),
            TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY,
            ctypes.byref(token)):
        return False
    try:
        luid = LUID()
        if not advapi32.LookupPrivilegeValueW(None, "SeDebugPrivilege", ctypes.byref(luid)):
            return False
        tp = TOKEN_PRIVILEGES()
        tp.PrivilegeCount = 1
        tp.Privileges[0].Luid = luid
        tp.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED
        if not advapi32.AdjustTokenPrivileges(token, False, ctypes.byref(tp), 0, None, None):
            return False
        # AdjustTokenPrivileges can "succeed" while not granting the privilege.
        err = kernel32.GetLastError()
        _DEBUG_PRIV_ENABLED = (err == 0)
        return _DEBUG_PRIV_ENABLED
    finally:
        kernel32.CloseHandle(token)


class SYSTEM_HANDLE_TABLE_ENTRY_INFO_EX(ctypes.Structure):
    _fields_ = [
        ("Object", ctypes.c_void_p),
        ("ProcessId", ctypes.c_size_t),
        ("Handle", ctypes.c_size_t),
        ("GrantedAccess", wintypes.ULONG),
        ("CreatorBackTraceIndex", wintypes.USHORT),
        ("ObjectTypeIndex", wintypes.USHORT),
        ("HandleAttributes", wintypes.ULONG),
        ("Reserved", wintypes.ULONG),
    ]


_ENTRY = SYSTEM_HANDLE_TABLE_ENTRY_INFO_EX
# SYSTEM_HANDLE_INFORMATION_EX = { ULONG_PTR count; ULONG_PTR reserved; }
_HEADER = 2 * ctypes.sizeof(ctypes.c_size_t)


def _snapshot_handle_table() -> Optional[bytes]:
    """Return the raw system handle table, or None if the query fails."""
    size = 1 << 20
    while size <= SystemHandleInformationMaxBuffer:
        buf = ctypes.create_string_buffer(size)
        need = wintypes.ULONG(0)
        st = _ntquery(SystemExtendedHandleInformation, buf, size,
                      ctypes.byref(need))
        st = int(st) & 0xFFFFFFFF  # normalize NTSTATUS for compare
        if st == 0:
            return buf.raw[:max(int(need.value), _HEADER)]
        if st == 0xC0000004:  # STATUS_INFO_LENGTH_MISMATCH -> grow and retry
            size = max(size * 2, int(need.value) + 0x10000)
            continue
        # STATUS_INFO_LENGTH_MISMATCH can also be reported as 0x80000005 in some cases
        if st == 0x80000005:
            size = max(size * 2, int(need.value) + 0x10000)
            continue
        return None
    return None


def _process_type_index(self_pid: int) -> int:
    """Resolve the Process object-type index from our own probe handle.

    The type index is system-wide but not a fixed constant across builds,
    so derive it from a handle we know points at a process.
    """
    probe = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False,
                                 self_pid)
    if not probe:
        return 7  # observed default on Win10/11 x64; verify against table
    try:
        table = _snapshot_handle_table()
        if table is None:
            return 7
        entry_size = ctypes.sizeof(_ENTRY)
        count = int.from_bytes(table[:_HEADER], "little")
        count = min(count, max(0, (len(table) - _HEADER) // entry_size))
        off = _HEADER
        for _ in range(count):
            e = _ENTRY.from_buffer_copy(table, off)
            off += entry_size
            if e.ProcessId == self_pid and e.Handle == probe:
                return int(e.ObjectTypeIndex)
        return 7
    finally:
        kernel32.CloseHandle(probe)


def _entry_lookup(table: bytes, holder_pid: int, handle_value: int) -> Optional[int]:
    """Return the Object pointer recorded for (holder, handle), else None."""
    entry_size = ctypes.sizeof(_ENTRY)
    count = int.from_bytes(table[:_HEADER], "little")
    count = min(count, max(0, (len(table) - _HEADER) // entry_size))
    off = _HEADER
    for _ in range(count):
        e = _ENTRY.from_buffer_copy(table, off)
        off += entry_size
        if e.ProcessId == holder_pid and e.Handle == handle_value:
            return int(e.Object or 0)
    return None


def _target_candidates(table: bytes, target_pid: int,
                       process_type: int,
                       object_ptr: int = 0,
                       need_access: int = NEEDED_RW) -> List[Tuple[int, int, int]]:
    """Yield (holder_pid, handle_value, granted_access) for handles to target.

    With object_ptr set, only entries whose kernel object address matches are
    returned -- the object address uniquely identifies the target process, so
    no blind duplication is needed.  Holder pid says who owns the handle, not
    what it points at.
    """
    out: List[Tuple[int, int, int]] = []
    entry_size = ctypes.sizeof(_ENTRY)
    count = int.from_bytes(table[:_HEADER], "little")
    # cap iterations: the buffer itself bounds the walk, count is untrusted
    count = min(count, max(0, (len(table) - _HEADER) // entry_size))
    off = _HEADER
    for _ in range(count):
        e = _ENTRY.from_buffer_copy(table, off)
        off += entry_size
        if e.ObjectTypeIndex != process_type:
            continue
        if object_ptr and int(e.Object or 0) != object_ptr:
            continue
        access = int(e.GrantedAccess)
        # must have all requested VM rights and some query right so we can
        # verify the duplicated handle points at the target pid
        if (access & need_access) != need_access:
            continue
        if not (access & NEEDED_QUERY):
            continue
        # pid 0/4 (Idle/System) refuse PROCESS_DUP_HANDLE -- skip early
        if e.ProcessId in (0, 4):
            continue
        out.append((int(e.ProcessId), int(e.Handle), access))
    # strongest access first: prefer ALL_ACCESS/full, then richer masks
    out.sort(key=lambda t: (1 if (t[2] & PROCESS_ALL_ACCESS) == PROCESS_ALL_ACCESS else 0,
                            bin(t[2]).count("1")), reverse=True)
    return out


def _dup_from_holder(holder_pid: int, source_handle: int,
                     target_pid: int) -> Optional[int]:
    """Duplicate source_handle from holder_pid into this process."""
    holder = kernel32.OpenProcess(PROCESS_DUP_HANDLE, False, holder_pid)
    if not holder:
        return None
    try:
        dup = wintypes.HANDLE()
        cur = kernel32.GetCurrentProcess()
        ok = _ntdup(holder, wintypes.HANDLE(source_handle), cur,
                    ctypes.byref(dup), 0, False, DUPLICATE_SAME_ACCESS)
        if not ok or not dup.value:
            return None
        # GetProcessId on the duplicate proves it points at the target pid;
        # a mis-identified entry would poison every later read.
        got = kernel32.GetProcessId(dup)
        if got != target_pid:
            kernel32.CloseHandle(dup)
            return None
        return int(dup.value)
    finally:
        kernel32.CloseHandle(holder)


def acquire_handle(pid: int, max_candidates: int = 64,
                   need_access: int = NEEDED_RW) -> Tuple[Optional[int], str]:
    """Scan the system handle table and duplicate a usable handle to pid.

    Path 1: seed ourselves with any handle to pid (even a rights-stripped
    one), read its kernel object address from the table, and duplicate other
    processes' handles to the same object.
    Path 2 (no seed possible): blind-dup Process-typed candidates and verify
    by pid -- bounded by max_candidates.

    Returns (handle, method).  method is "" on failure.
    """
    enable_debug_privilege()
    self_pid = kernel32.GetCurrentProcessId()
    process_type = _process_type_index(self_pid)

    # seed: any open succeeds on QUERY_LIMITED even when VM rights are stripped
    # snapshot AFTER the seed exists so its table entry is present
    seed = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, pid)
    table = _snapshot_handle_table()
    if table is None:
        if seed:
            kernel32.CloseHandle(seed)
        return None, ""
    tried = 0
    if seed:
        try:
            obj = _entry_lookup(table, self_pid, int(seed))
        finally:
            kernel32.CloseHandle(seed)
        if obj:
            for holder_pid, src, _access in _target_candidates(
                    table, pid, process_type, obj, need_access):
                if tried >= max_candidates:
                    break
                tried += 1
                dup = _dup_from_holder(holder_pid, src, pid)
                if dup:
                    return dup, f"dup:{holder_pid}"

    # fallback: blind dup, verified by pid
    for holder_pid, src, _access in _target_candidates(table, pid, process_type, 0, need_access):
        if tried >= max_candidates * 2:
            break
        tried += 1
        dup = _dup_from_holder(holder_pid, src, pid)
        if dup:
            return dup, f"dup:{holder_pid}"
    return None, ""
