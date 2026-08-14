#!/usr/bin/env python3
"""Claude Code statusline. Reads JSON from stdin, writes a single colored line.

Most fields come straight from the JSON Claude Code provides (see
https://code.claude.com/docs/en/statusline). The only field we synthesise locally
is the cumulative session-token count, summed from the transcript file.
"""

import json
import os
import sys
import time
import subprocess
from pathlib import Path

# Catppuccin Mocha
C = {
    "pink":     "245;194;231",
    "mauve":    "203;166;247",
    "red":      "243;139;168",
    "peach":    "250;179;135",
    "yellow":   "249;226;175",
    "green":    "166;227;161",
    "sky":      "137;220;235",
    "blue":     "137;180;250",
    "overlay1": "127;132;156",
    "surface2": "88;91;112",
}


def fg(rgb): return f"\033[38;2;{rgb}m"
def reset():  return "\033[0m"
def color(rgb, text): return f"{fg(rgb)}{text}{reset()}"


def thresh_color(pct):
    if pct < 50:    return C["green"]
    if pct < 75:    return C["yellow"]
    if pct < 90:    return C["peach"]
    return C["red"]


def fmt_tokens(n):
    """Abbreviated token count: 300, 4.5K, 40K, 2.1M."""
    if n < 1000:           return str(n)
    if n < 10_000:         return f"{n/1000:.1f}K"
    if n < 1_000_000:      return f"{n/1000:.0f}K"
    return f"{n/1_000_000:.1f}M"


def session_tokens(transcript_path):
    """Sum Anthropic-weighted tokens across all assistant turns in this session.
    Weights track Opus pricing: input 1x, cache-write 1.25x, cache-read 0.1x, output 5x."""
    if not transcript_path:
        return 0
    p = Path(transcript_path)
    if not p.exists():
        return 0
    total = 0
    try:
        with p.open() as f:
            for line in f:
                try:
                    d = json.loads(line)
                except Exception:
                    continue
                msg = d.get("message") or {}
                if msg.get("role") != "assistant":
                    continue
                u = msg.get("usage")
                if not u:
                    continue
                total += int(
                    u.get("input_tokens", 0) * 1.0
                    + u.get("cache_creation_input_tokens", 0) * 1.25
                    + u.get("cache_read_input_tokens", 0) * 0.1
                    + u.get("output_tokens", 0) * 5.0
                )
    except Exception:
        return 0
    return total


def git_branch(cwd):
    """Branch name, or None. Used only when workspace.git_worktree is absent."""
    try:
        r = subprocess.run(
            ["git", "-C", cwd, "rev-parse", "--abbrev-ref", "HEAD"],
            capture_output=True, text=True, timeout=2,
        )
        if r.returncode == 0:
            b = r.stdout.strip()
            return None if b == "HEAD" else b
    except Exception:
        pass
    return None


def fmt_resets_in(resets_at):
    remaining = max(0, int(resets_at - time.time()))
    h, m = divmod(remaining // 60, 60)
    return f"{h}h{m:02d}m" if h else f"{m}m"


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        data = {}

    ws = data.get("workspace") or {}
    cwd = data.get("cwd") or ws.get("current_dir") or os.getcwd()
    transcript = data.get("transcript_path", "")

    parts = []

    # Working directory
    parts.append(color(C["blue"], f" {Path(cwd).name}"))

    # Worktree if present, else branch (hidden on main/master)
    worktree = ws.get("git_worktree")
    if worktree:
        parts.append(color(C["mauve"], f" {worktree}"))
    else:
        b = git_branch(cwd)
        if b and b not in ("main", "master"):
            parts.append(color(C["mauve"], f" {b}"))

    # Context window % (pre-calculated by Claude Code)
    ctx = data.get("context_window") or {}
    used = ctx.get("used_percentage")
    if used is not None:
        parts.append(color(thresh_color(used), f" {int(used)}%"))

    # Cumulative session tokens
    st = session_tokens(transcript)
    if st:
        parts.append(color(C["sky"], fmt_tokens(st)))

    # 5h rate-limit window (only present for Pro/Max after first API response)
    rl = (data.get("rate_limits") or {}).get("five_hour") or {}
    pct = rl.get("used_percentage")
    resets_at = rl.get("resets_at")
    if pct is not None and resets_at:
        time_seg = color(C["overlay1"], f" {fmt_resets_in(resets_at)}")
        rate_seg = color(thresh_color(pct), f" {int(pct)}%")
        parts.append(f"{time_seg}  {rate_seg}")

    # Line diff
    cost = data.get("cost") or {}
    added = cost.get("total_lines_added", 0) or 0
    removed = cost.get("total_lines_removed", 0) or 0
    if added or removed:
        d_parts = []
        if added:    d_parts.append(color(C["green"], f"+{added}"))
        if removed:  d_parts.append(color(C["red"], f"-{removed}"))
        parts.append(" ".join(d_parts))

    # Session name (set via --name or /rename)
    name = data.get("session_name")
    if name:
        parts.append(color(C["pink"], f" {name}"))

    sep = color(C["surface2"], " │ ")
    sys.stdout.write(sep.join(parts))


if __name__ == "__main__":
    main()
