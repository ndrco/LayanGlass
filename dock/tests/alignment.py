"""Check actual scene rectangles reported by the packaged PlasmaQuick applet."""
import sys
from collections import defaultdict
from pathlib import Path

log = Path(sys.argv[1]).read_text()
width, height, floating, spacing, reflection, trash, reduced, count = map(int, sys.argv[2:])
assert "HOVER false" in log and "CLICK true" in log, log
for error in ("TypeError:", "ReferenceError:", "Binding loop", "Cannot assign", "Unable to assign"):
    assert error not in log, log

if count == 0:
    assert "PICKER true" in log, log
drag_focus = count > 4 and not reflection
if drag_focus:
    assert "DRAG true" in log, log
assert [line for line in log.splitlines() if line.startswith("RADIUS ")] == ["RADIUS 18"] * 4, log
frames = [defaultdict(list) for _ in range(4)]
for line in log.splitlines():
    if line.startswith("POS "):
        _, step, role, *rect = line.split()
        frames[int(step)][role].append(tuple(map(float, rect)))


def close(x, y):
    assert abs(x-y) < 0.05, (step, x, y)


for step, frame in enumerate(frames):
    icons = sorted(frame["test_image"])
    assert len(icons) == count + 2 + trash
    assert not frame["test_highlight"]
    if count > 4:
        # Active task index 4 follows the menu button. Its indicator must
        # remain centered and bottom-aligned even after a short drag.
        (fx, fy, fw, fh), = frame["test_focus"]
        ix, _, iw, _ = icons[5]
        close(fx + fw / 2, ix + iw / 2)
        close(fy + fh, height)
    assert bool(frame["test_bin"]) == bool(trash)
    close(icons[0][0], frame["test_launcher"][0][0])
    close(icons[-1][0], frame["test_desktop"][0][0])
    if trash:
        close(icons[-2][0], frame["test_bin"][0][0])
    (x, y, w, h), = frame["test_backgroundItem"]
    close(x + w / 2, width / 2)
    close(y + h, height)
    assert x >= -0.01 and y >= -0.01
    base = frames[0]["test_image"][0][2]
    fit = base / 44
    close(icons[0][0] - x, 8 * fit)
    close(x + w - icons[-1][0] - icons[-1][2], 8 * fit)
    close(frame["test_divider"][0][2], (16 + spacing * 4) * fit)
    assert len(frame["test_mirror"]) == len(icons) * reflection
    for i, (left, top, size, size_y) in enumerate(icons):
        close(size, size_y)
        assert top >= -0.05
        bottom = height - 8 - 12 * reflection
        if count and i == 3:
            ring, = frame["test_ring"]
            for a, b in zip(ring, icons[i]):
                close(a, b)
            assert -0.05 <= bottom - top - size <= 7.05
        else:
            close(top + size, bottom)
        if i:
            gap = left - icons[i-1][0] - icons[i-1][2]
            close(gap, fit * (spacing * 4 + (16 if i == count + 1 else 0)))
        if reflection:
            mx, my, mw, mh = sorted(frame["test_mirror"])[i]
            close(mx, left)
            close(mw, size)
            assert my >= top + size and my + mh <= height
        if step in (0, 3) or reduced:
            close(size, base)
    if not reduced and step in (1, 2):
        hovered = 5 if drag_focus else (3 if count else 0)
        peak = icons[hovered if step == 1 else -1][2]
        close(peak, fit * min(66, height - 9 - 12 * reflection))

print("PASS", *sys.argv[2:])
