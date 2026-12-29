"""Window helpers: find the Roblox window and trigger a client refresh."""

from __future__ import annotations

import ctypes
import time
from ctypes import wintypes

user32 = ctypes.WinDLL("user32", use_last_error=True)

SW_RESTORE = 9
SWP_NOSIZE = 0x0001
SWP_NOMOVE = 0x0002
SWP_NOZORDER = 0x0004
SWP_NOREDRAW = 0x0008
SWP_NOACTIVATE = 0x0010
SWP_FRAMECHANGED = 0x0020
RDW_INVALIDATE = 0x0001
RDW_UPDATENOW = 0x0100
MONITOR_DEFAULTTONEAREST = 0x0002
GWL_STYLE = -16
WS_MAXIMIZE = 0x01000000
WM_SIZE = 0x0005
SIZE_RESTORED = 0
SIZE_MAXIMIZED = 2

WNDENUMPROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)


class RECT(ctypes.Structure):
    _fields_ = [("left", wintypes.LONG), ("top", wintypes.LONG),
                ("right", wintypes.LONG), ("bottom", wintypes.LONG)]


class POINT(ctypes.Structure):
    _fields_ = [("x", wintypes.LONG), ("y", wintypes.LONG)]


class MONITORINFO(ctypes.Structure):
    _fields_ = [("cbSize", wintypes.DWORD), ("rcMonitor", RECT),
                ("rcWork", RECT), ("dwFlags", wintypes.DWORD)]


class WINDOWPLACEMENT(ctypes.Structure):
    _fields_ = [("length", wintypes.UINT), ("flags", wintypes.UINT),
                ("showCmd", wintypes.UINT), ("ptMinPosition", POINT),
                ("ptMaxPosition", POINT), ("rcNormalPosition", RECT)]


user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
user32.GetWindowThreadProcessId.restype = wintypes.DWORD
user32.IsWindowVisible.argtypes = [wintypes.HWND]
user32.IsWindowVisible.restype = wintypes.BOOL
user32.GetWindowRect.argtypes = [wintypes.HWND, ctypes.POINTER(RECT)]
user32.GetWindowRect.restype = wintypes.BOOL
user32.GetClientRect.argtypes = [wintypes.HWND, ctypes.POINTER(RECT)]
user32.GetClientRect.restype = wintypes.BOOL
user32.SendMessageW.argtypes = [wintypes.HWND, wintypes.UINT,
                                wintypes.WPARAM, wintypes.LPARAM]
user32.SendMessageW.restype = wintypes.LPARAM
user32.IsWindow.argtypes = [wintypes.HWND]
user32.IsWindow.restype = wintypes.BOOL
user32.GetForegroundWindow.argtypes = []
user32.GetForegroundWindow.restype = wintypes.HWND
user32.IsIconic.argtypes = [wintypes.HWND]
user32.IsIconic.restype = wintypes.BOOL
user32.IsZoomed.argtypes = [wintypes.HWND]
user32.IsZoomed.restype = wintypes.BOOL
user32.ShowWindow.argtypes = [wintypes.HWND, ctypes.c_int]
user32.ShowWindow.restype = wintypes.BOOL
user32.SetWindowPos.argtypes = [wintypes.HWND, wintypes.HWND, ctypes.c_int,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                wintypes.UINT]
user32.SetWindowPos.restype = wintypes.BOOL
user32.MonitorFromWindow.argtypes = [wintypes.HWND, wintypes.DWORD]
user32.MonitorFromWindow.restype = wintypes.HANDLE
user32.GetMonitorInfoW.argtypes = [wintypes.HANDLE, ctypes.POINTER(MONITORINFO)]
user32.GetMonitorInfoW.restype = wintypes.BOOL
user32.LockWindowUpdate.argtypes = [wintypes.HWND]
user32.LockWindowUpdate.restype = wintypes.BOOL
user32.RedrawWindow.argtypes = [wintypes.HWND, ctypes.c_void_p, ctypes.c_void_p,
                                wintypes.UINT]
user32.RedrawWindow.restype = wintypes.BOOL
user32.GetWindowPlacement.argtypes = [wintypes.HWND, ctypes.POINTER(WINDOWPLACEMENT)]
user32.GetWindowPlacement.restype = wintypes.BOOL
user32.SetWindowPlacement.argtypes = [wintypes.HWND, ctypes.POINTER(WINDOWPLACEMENT)]
user32.SetWindowPlacement.restype = wintypes.BOOL
user32.GetWindowLongW.argtypes = [wintypes.HWND, ctypes.c_int]
user32.GetWindowLongW.restype = wintypes.LONG
user32.SetWindowLongW.argtypes = [wintypes.HWND, ctypes.c_int, wintypes.LONG]
user32.SetWindowLongW.restype = wintypes.LONG
user32.EnumWindows.argtypes = [WNDENUMPROC, wintypes.LPARAM]
user32.EnumWindows.restype = wintypes.BOOL


def get_hwnds(pid: int):
    out = []

    def cb(hwnd, lparam):
        wpid = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(wpid))
        if wpid.value == pid and user32.IsWindowVisible(hwnd):
            out.append(int(hwnd))
        return True

    user32.EnumWindows(WNDENUMPROC(cb), 0)
    return out


def find_main_window(pid: int):
    best = None
    best_area = 0
    for hwnd in get_hwnds(pid):
        rc = RECT()
        if not user32.GetWindowRect(hwnd, ctypes.byref(rc)):
            continue
        area = (rc.right - rc.left) * (rc.bottom - rc.top)
        if area > best_area:
            best_area = area
            best = hwnd
    return best


def is_foreground(hwnd) -> bool:
    """True when the given window is the foreground window."""
    if not hwnd or not user32.IsWindow(hwnd):
        return False
    return user32.GetForegroundWindow() == hwnd


def restore_if_minimized(hwnd):
    if hwnd and user32.IsIconic(hwnd):
        user32.ShowWindow(hwnd, SW_RESTORE)
        time.sleep(0.15)


def refresh_window(hwnd) -> bool:
    """Nudge the client into rebuilding its UI without a visible resize.

    The client only re-reads the locale module after a real viewport size
    change.  A maximised window ignores ``SetWindowPos`` sizes, so the maximise
    flag is dropped for the duration of a one-pixel pulse and put straight
    back.  Painting stays locked for the whole pulse and the intermediate
    frame is never redrawn, so the resize is imperceptible.

    ``SetWindowPlacement`` is deliberately *not* used: restoring the placement
    suppresses the very resize notification the client reacts to, which made
    injection slow and unreliable.
    """
    if not hwnd or not user32.IsWindow(hwnd):
        return False

    rc = RECT()
    if not user32.GetWindowRect(hwnd, ctypes.byref(rc)):
        return False
    l, t, r, b = rc.left, rc.top, rc.right, rc.bottom
    w, h = r - l, b - t
    if w <= 0 or h <= 0:
        return False

    flags = SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOREDRAW
    zoomed = bool(user32.IsZoomed(hwnd))
    style = user32.GetWindowLongW(hwnd, GWL_STYLE) if zoomed else 0
    style_restored = not zoomed

    user32.LockWindowUpdate(hwnd)
    try:
        if zoomed:
            user32.SetWindowLongW(hwnd, GWL_STYLE, style & ~WS_MAXIMIZE)
        user32.SetWindowPos(hwnd, None, l, t, w + 1, h, flags)
        # Stay under one 60Hz frame so the intermediate size never reaches the
        # screen, while still giving the client a chance to process it.
        time.sleep(0.012)
        user32.SetWindowPos(hwnd, None, l, t, w, h, flags)
        if zoomed:
            user32.SetWindowLongW(hwnd, GWL_STYLE, style)
            style_restored = True
            user32.SetWindowPos(
                hwnd, None, 0, 0, 0, 0,
                SWP_NOSIZE | SWP_NOMOVE | SWP_NOZORDER |
                SWP_NOACTIVATE | SWP_FRAMECHANGED | SWP_NOREDRAW,
            )
    finally:
        if not style_restored:
            user32.SetWindowLongW(hwnd, GWL_STYLE, style)
            user32.SetWindowPos(
                hwnd, None, 0, 0, 0, 0,
                SWP_NOSIZE | SWP_NOMOVE | SWP_NOZORDER |
                SWP_NOACTIVATE | SWP_FRAMECHANGED,
            )
        user32.LockWindowUpdate(None)
        user32.RedrawWindow(hwnd, None, None, RDW_INVALIDATE | RDW_UPDATENOW)
    return True
