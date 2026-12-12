#!/usr/bin/env python3
"""Normalize leading-space indentation to tabs in the Phase 1 GDScript files.

The Write/Edit tools left some lines space-indented inside otherwise tab-indented
files; GDScript refuses to mix indentation characters within one file ("Used tab
character for indentation instead of space as used before in the file").

Approach: per file, find every line whose leading whitespace is spaces, pick the
divisor (8 or 4 spaces per level) that all counts satisfy, convert leading
spaces to the equivalent number of tabs, and report before/after. Blank lines
and lines inside bracket continuations are safe either way (alignment inside
brackets is free-form); there are no triple-quoted strings in these files.
"""
import sys

FILES = [
    "/home/z/my-project/tests/test_grid_model.gd",
    "/home/z/my-project/src/core/level_data.gd",
    "/home/z/my-project/src/core/level_manager.gd",
    "/home/z/my-project/src/core/grid_model.gd",
    "/home/z/my-project/src/gameplay/board_view.gd",
]


def leading_space_count(line: str) -> int:
    if not line.startswith(" "):
        return 0
    return len(line) - len(line.lstrip(" "))


def pick_divisor(counts: list[int]) -> int:
    if counts and all(c % 8 == 0 for c in counts):
        return 8
    if counts and all(c % 4 == 0 for c in counts):
        return 4
    return 0  # inconsistent -> report only, do not guess


def process(path: str) -> bool:
    with open(path, "r", encoding="utf-8") as f:
        raw = f.read()
    lines = raw.split("\n")

    space_lines = [
        (i + 1, leading_space_count(ln))
        for i, ln in enumerate(lines)
        if leading_space_count(ln) > 0 and ln.strip() != ""
    ]
    if not space_lines:
        print(f"{path}: OK (no space-indented lines)")
        return False

    counts = [c for _, c in space_lines]
    divisor = pick_divisor(counts)
    print(f"{path}: {len(space_lines)} space-indented lines, counts={sorted(set(counts))}, divisor={divisor or 'UNDECIDABLE'}")
    for lineno, c in space_lines[:12]:
        print(f"   line {lineno}: {c} spaces | {lines[lineno - 1].strip()[:56]}")
    if len(space_lines) > 12:
        print(f"   ... and {len(space_lines) - 12} more")

    if divisor == 0:
        print(f"{path}: NOT FIXED (space counts not a clean multiple of 4/8) — manual review needed")
        return False

    changed = False
    for i, ln in enumerate(lines):
        c = leading_space_count(ln)
        if c > 0 and ln.strip() != "":
            lines[i] = "\t" * (c // divisor) + ln.lstrip(" ")
            changed = True

    if changed:
        with open(path, "w", encoding="utf-8") as f:
            f.write("\n".join(lines))
        print(f"{path}: FIXED -> converted leading spaces to tabs (divisor {divisor})")
    return changed


def main() -> None:
    any_changed = False
    for path in FILES:
        if process(path):
            any_changed = True
    print("changed" if any_changed else "no changes")


if __name__ == "__main__":
    sys.exit(main())
