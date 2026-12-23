#!/usr/bin/env python3
"""
Pokémon Chemistry Adventure V2.0 — Compatibility CLI Wrapper for Level Building & Verification.

Delegates directly to `build_v2_levels.py` (10 chapters, 30 handcrafted levels,
22 elemental chemistry reactions, 16 Zelda-style multi-solution puzzles) so that
existing commands such as `python tools/solve_levels.py --verify` validate the
V2.0 campaign cleanly and never overwrite `data/levels.json` with stale V1.5 data.

Usage:
    python tools/solve_levels.py --verify
    python tools/solve_levels.py --verify --file data/levels.json
    python tools/solve_levels.py --output data/levels.json
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import List, Optional

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")
if hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8")

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from build_v2_levels import (  # noqa: E402
    BIOME_META,
    DEFAULT_OUTPUT,
    RAW_LEVELS,
    REACTION_META,
    build_and_verify_campaign,
)
from chemistry_engine import (  # noqa: E402
    ALL_REACTION_TAGS,
    ChemistryModel,
    compute_par_steps,
    find_multiple_approaches,
    replay_and_verify,
    solve_level,
)

__all__ = [
    "ALL_REACTION_TAGS",
    "BIOME_META",
    "ChemistryModel",
    "DEFAULT_OUTPUT",
    "RAW_LEVELS",
    "REACTION_META",
    "build_and_verify_campaign",
    "compute_par_steps",
    "find_multiple_approaches",
    "main",
    "parse_args",
    "replay_and_verify",
    "solve_level",
]


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Pokémon Chemistry Adventure V2.0 (10 chapters, 30 levels, 22 reactions) "
            "Campaign Builder & Verifier — delegates to build_v2_levels.py."
        )
    )
    parser.add_argument(
        "--verify",
        action="store_true",
        help="Verify all 30 V2.0 levels and 22 elemental chemistry reactions without writing output.",
    )
    parser.add_argument(
        "--output",
        "--file",
        dest="output",
        type=Path,
        default=DEFAULT_OUTPUT,
        help="Path to levels.json (defaults to data/levels.json).",
    )
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    build_and_verify_campaign(args.output, verify_only=args.verify)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
