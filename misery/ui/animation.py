"""Small, dependency-free animation toolkit used across the misery UI.

Every animation is a plain ``QPropertyAnimation`` that is kept alive by the
caller (or by the widget that owns it).  The helpers here centralise the
boilerplate: stopping an old animation, swapping the graphics effect, choosing
an easing curve, and cleaning the effect up when the fade finishes.
"""

from __future__ import annotations

from typing import Callable, Optional

from PySide6.QtCore import QEasingCurve, QPropertyAnimation
from PySide6.QtWidgets import QGraphicsOpacityEffect, QWidget


def stop(animation) -> None:
    """Stop an animation if it is still alive (widgets may be destroyed)."""
    if animation is None:
        return
    try:
        animation.stop()
    except RuntimeError:
        pass


def animate_property(
    target,
    prop: bytes,
    start,
    end,
    duration: int = 180,
    easing: QEasingCurve.Type = QEasingCurve.Type.OutCubic,
    owner=None,
    on_finished: Optional[Callable[[], None]] = None,
) -> QPropertyAnimation:
    """Animate a Qt property and return the running animation."""
    anim = QPropertyAnimation(target, prop, owner or target)
    anim.setDuration(max(1, int(duration)))
    anim.setStartValue(start)
    anim.setEndValue(end)
    anim.setEasingCurve(easing)
    if on_finished is not None:
        anim.finished.connect(on_finished)
    anim.start()
    return anim


def fade(
    widget: QWidget,
    start: float = 0.0,
    end: float = 1.0,
    duration: int = 180,
    owner=None,
    clear_effect: bool = True,
    easing: QEasingCurve.Type = QEasingCurve.Type.OutCubic,
) -> QPropertyAnimation:
    """Fade a widget through a temporary opacity effect.

    ``clear_effect`` removes the effect once the animation finishes so the
    widget's native painting (shadows, child effects) is not permanently
    redirected through an offscreen surface.
    """
    effect = widget.graphicsEffect()
    if not isinstance(effect, QGraphicsOpacityEffect):
        if effect is not None:
            widget.setGraphicsEffect(None)
        effect = QGraphicsOpacityEffect(widget)
        widget.setGraphicsEffect(effect)
    effect.setOpacity(float(start))

    anim = animate_property(
        effect,
        b"opacity",
        float(start),
        float(end),
        duration,
        easing,
        owner or widget,
    )

    if clear_effect:
        def _cleanup():
            try:
                if widget.graphicsEffect() is effect:
                    widget.setGraphicsEffect(None)
            except RuntimeError:
                pass

        anim.finished.connect(_cleanup)
    return anim


def fade_in(widget: QWidget, start: float = 0.55, duration: int = 150,
            owner=None) -> QPropertyAnimation:
    """Fade a widget from ``start`` opacity back to fully visible."""
    return fade(widget, start=start, end=1.0, duration=duration, owner=owner)


def pulse(target, prop: bytes, peak: float = 1.0, rest: float = 0.0,
          duration: int = 280, owner=None) -> QPropertyAnimation:
    """Drive a custom property from ``peak`` down to ``rest``."""
    return animate_property(
        target, prop, float(peak), float(rest), duration,
        QEasingCurve.Type.OutCubic, owner or target,
    )


def restart(holder, attribute: str, factory: Callable[[], QPropertyAnimation]):
    """Replace ``holder.<attribute>`` with a freshly started animation."""
    stop(getattr(holder, attribute, None))
    anim = factory()
    setattr(holder, attribute, anim)
    return anim


__all__ = [
    "animate_property",
    "fade",
    "fade_in",
    "pulse",
    "restart",
    "stop",
]
