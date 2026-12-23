#!/usr/bin/env python3
"""
Pokémon Chemistry Engine v3.0 — Squad Co-op & Tactical Chemistry Engine.
Deterministic Core Simulator, 0-1 BFS Solver & Multi-Approach Analyzer.

Exact v3.0 ruleset (100% deterministic, 100% backwards-compatible with v2.0 — mirrored identically in Godot GDScript):

1. Terrain Characters (mutable per-cell during play):
   ' ' : Void (impassable)
   '#' : Wall (impassable)
   '.' : Normal Floor
   'G' : Poké-Switch Goal (ALL 'G' tiles must hold ANY crate — Wood, Metal, Ice, or Prism — to win)
   'I' : Slippery Ice Floor (slides player & crates until non-ice or blocked; Charmander Fire melts 'I' -> '.')
   '~' : Cracked Thin Ice (enterable by all Pokémon & crates, no slide; vacating '~' collapses '~' -> 'W';
         Charmander Fire melts empty '~' -> 'W')
   'o' : Oran Berry (stepping/landing onto 'o' consumes it -> '.' and grants +1 PP to that Pokémon;
         crates do not consume 'o')
   'd', 'u', 'l', 'r' : One-Way Jump Ledges (Down, Up, Left, Right; solid to crates; Pokémon moving in matching
         direction hop 2 tiles over the ledge; beams fly freely over ledges)
   '(' / ')' : Parity Phase Gates ('(' open on even phase_parity 0, ')' open on odd phase_parity 1;
         parity flips after every cost-1 Move/Skill, NOT on 0-cost Switch; checked before flipping)
   'W' : Water (ONLY Squirtle "0007" walks on 'W'; conducts electricity with 'W' & 'M';
         Wood 'B' into 'W' -> '=' Floating Wood Bridge & consumes 'B';
         Ice 'F' into 'W' -> 'I' Frozen Ice Bridge & consumes 'F')
   '=' : Floating Wood Bridge (walkable by all & enterable by all crates, does not slip)
   'T' : Dry Thorns (solid; Charmander Fire or adjacent/pushed Ignited Wood Crate chain-burns ALL 4-connected 'T' -> '.')
   'L' : Lava Pool (solid; Squirtle Water Gun cools 'L' -> '.'; pushing Ice 'F' into 'L' cools 'L' -> '.' & consumes 'F')
   'E' : Electric Coil Pylon (solid; permanently energized when touched by Pikachu's electric circuit)
   'C' : Blue Electric Gate (opens permanently once ALL 'E' coils on the level are energized)
   'a' : Unlit Flame Brazier (solid; permanently lit -> 'A' by Charmander Fire, Prism-refracted Fire,
         or orthogonally adjacent Ignited Wood Crate)
   'A' : Lit Flame Brazier (solid, permanently lit)
   'R' : Crimson Fire Gate (opens permanently once ALL 'a' Braziers on the level are lit into 'A')
   'p' : Orange Pressure Plate (opens all 'D' gates while ANY Pokémon — active or parked — or crate stands on 'p')
   'D' : Orange Pressure Gate (passable while at least one 'p' is occupied)
   '^', 'v', '<', '>' : Wind Current Floor tiles blowing U, D, L, R (max 20 steps loop guard;
         Heavy Metal Crates are 100% IMMUNE to wind and act as physical wind shields!)
   '1' / '2' : Warp Pair A (paired teleporters)
   '3' / '4' : Warp Pair B (paired teleporters)

2. Crates (4 Materials): (r, c, kind, ignited)
   'B' / 'X' (on G) : Wood Crate (ignited=False)
   'b'              : Pre-ignited Wood Crate on '.' (ignited=True)
   'M' / 'K' (on G) : Heavy Metal Crate (wind-immune, conductive, Machop-only push)
   'F' / 'Q' (on G) : Ice Block (melts to 'W' on fire, freezes 'W' -> 'I', cools 'L' -> '.')
   'P' / 'O' (on G) : Element Prism Crate (light, Vine-pullable, 4-way splits Pikachu/Charmander/Squirtle beams)
   '@' / '+' (on G) : Player start (starts as party[0]; optional in Squad Co-op mode when `spawns` supplies all party positions)

3. All 10 Pokémon Skills ("SU", "SD", "SL", "SR", cost 1 step; Switch "P:<id>", cost 0 steps):
   - Pikachu ("0025")    : 十万伏特 (beam + Prism 4-way split + W/M 4-connected conductive flood-fill -> E coils)
   - Charmander ("0004") : 喷射火焰 (dist 2, Prism dist 3; melts F->W, ignites B, chain-burns T, lights a->A, melts I->., melts empty ~->W)
   - Bulbasaur ("0001")  : 藤鞭牵引 (pulls light crate wood/ice/prism OR parked squad teammate from dist 2-3 to front)
   - Squirtle ("0007")   : 冲浪 & 水枪 (walks on W; dist 2 / Prism dist 2 cools L->., extinguishes ignited wood,
                           refracts via Prism, or sprays 'W' puddle on empty '.' at dist 1 with FIFO max 3)
   - Eevee ("0133")      : 电光一闪 (vaults over ANY crate, parked squad teammate, 'W' Water, or 'L' Lava to land 2 tiles ahead)
   - Machop ("0066")     : 怪力双推 (pushes 'metal' passively; active Double Shove 2 crates or Power Launch 1 crate 2 tiles)
   - Gengar ("0094")     : 暗影穿行 (phases through a wall, closed gate, T/E/a/A, ledge, crate, or parked teammate to land 2 tiles ahead)
   - Lucario ("0448")    : 波导弹 (dist 1-4 aura ray pushes the first crate of ANY material 1 tile forward without moving Lucario)
   - Mew ("0151")        : 念力互换 (dist 1-4 psychic ray instantaneously swaps Mew with the first crate or parked squad teammate)
   - Glaceon ("0471")    : 急冻光线 (dist 3 / Prism dist 3 freezes W->I, reinforces ~->I, cools L->., extinguishes ignited wood)

4. V3.0 Squad Co-op & Tactical PP:
   - `spawns`: enables Squad Co-op mode where every party Pokémon has its own physical board tile;
     parked teammates hold 'p' plates, block sliding crates/players as living bumpers, and can be pulled/vaulted.
   - `skill_pp`: enables per-Pokémon skill PP limits refilled (+1) by Oran Berries ('o').
"""

from __future__ import annotations

import heapq
import sys
from collections import deque
from typing import Dict, FrozenSet, Iterable, List, Optional, Sequence, Set, Tuple

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

# ---------------------------------------------------------------------------
# Constants & Type Aliases
# ---------------------------------------------------------------------------

Pos = Tuple[int, int]
Crate = Tuple[int, int, str, bool]  # (r, c, kind, ignited)
# Hashable deterministic state (indices 0..5 strictly identical to v2.0):
# (active_pos, active_poke, crates_sorted, terrain_overrides_sorted, energized_coils_mask,
#  squirtle_puddles_fifo, squad_positions, pp_tuple, phase_parity)
State = Tuple[
    Pos,
    str,
    Tuple[Crate, ...],
    Tuple[Tuple[Pos, str], ...],
    int,
    Tuple[Pos, ...],
    Tuple[Tuple[str, Pos], ...],
    Tuple[int, ...],
    int,
]

DIRS: Tuple[Tuple[str, int, int], ...] = (
    ("U", -1, 0),
    ("D", 1, 0),
    ("L", 0, -1),
    ("R", 0, 1),
)
DIR_MAP: Dict[str, Tuple[int, int]] = {k: (dr, dc) for k, dr, dc in DIRS}
WIND_DIRS: Dict[str, Tuple[int, int]] = {
    "^": (-1, 0),
    "v": (1, 0),
    "<": (0, -1),
    ">": (0, 1),
}
LEDGE_DIRS: Dict[str, Tuple[int, int]] = {
    "d": (1, 0),
    "u": (-1, 0),
    "l": (0, -1),
    "r": (0, 1),
}

POKE_PIKACHU = "0025"
POKE_CHARMANDER = "0004"
POKE_BULBASAUR = "0001"
POKE_SQUIRTLE = "0007"
POKE_EEVEE = "0133"
POKE_MACHOP = "0066"
POKE_GENGAR = "0094"
POKE_LUCARIO = "0448"
POKE_MEW = "0151"
POKE_GLACEON = "0471"

ALL_POKEMON_IDS: Tuple[str, ...] = (
    POKE_PIKACHU,
    POKE_CHARMANDER,
    POKE_BULBASAUR,
    POKE_SQUIRTLE,
    POKE_EEVEE,
    POKE_MACHOP,
    POKE_GENGAR,
    POKE_LUCARIO,
    POKE_MEW,
    POKE_GLACEON,
)
ALL_POKEMON_SET: FrozenSet[str] = frozenset(ALL_POKEMON_IDS)

CRATE_WOOD = "wood"
CRATE_METAL = "metal"
CRATE_ICE = "ice"
CRATE_PRISM = "prism"
LIGHT_CRATE_KINDS: FrozenSet[str] = frozenset((CRATE_WOOD, CRATE_ICE, CRATE_PRISM))

MAX_MOTION_STEPS = 20
MAX_SQUIRTLE_PUDDLES = 3

VALID_GRID_CHARS: FrozenSet[str] = frozenset(
    " #.GIW=TLECaARpD^v<>1234@+BXbMKFQPO~odulr()"
)

ALL_REACTION_TAGS: Tuple[str, ...] = (
    "electric_water_circuit",
    "electric_metal_circuit",
    "electric_direct",
    "prism_refraction",
    "wood_bridge",
    "ice_bridge",
    "ice_melts_to_water",
    "ice_cools_lava",
    "fire_brake_ice",
    "ignited_torch",
    "thorn_chain_burn",
    "brazier_lit",
    "wind_metal_shield",
    "vine_pull",
    "eevee_vault",
    "machop_double_shove",
    "machop_power_launch",
    "machop_heavy_push",
    "squirtle_puddle",
    "squirtle_cool_lava",
    "squirtle_surf",
    "squirtle_extinguish",
    # V3.0 Squad Co-op & Tactical Chemistry tags
    "teammate_plate",
    "teammate_bumper",
    "vine_pull_teammate",
    "eevee_vault_teammate",
    "thin_ice_crack",
    "berry_pp_refill",
    "ledge_hop",
    "phase_gate_sync",
    # V3.0 Expanded Roster (4 new Pokémon) tags
    "gengar_shadow_phase",
    "lucario_aura_push",
    "mew_telekinetic_swap",
    "glaceon_ice_beam",
)


# ---------------------------------------------------------------------------
# ChemistryModel — Deterministic Simulator
# ---------------------------------------------------------------------------


class ChemistryModel:
    """Exact deterministic simulator for Pokémon Chemistry Engine v3.0."""

    def __init__(
        self,
        grid_rows: List[str],
        party: List[str],
        spawns: Optional[Dict[str, Sequence[int]]] = None,
        skill_pp: Optional[Dict[str, int]] = None,
    ):
        if not grid_rows:
            raise ValueError("Empty grid")
        if not party:
            raise ValueError("Empty party")
        for pid in party:
            if pid not in ALL_POKEMON_SET:
                raise ValueError(f"Unknown Pokémon id: {pid}")
        if len(set(party)) != len(party):
            raise ValueError(f"Duplicate Pokémon in party: {party}")

        self.party: Tuple[str, ...] = tuple(party)
        self.party_set: FrozenSet[str] = frozenset(party)
        self.poke_to_idx: Dict[str, int] = {pid: i for i, pid in enumerate(self.party)}
        self.height: int = len(grid_rows)
        self.width: int = len(grid_rows[0])
        for r, row in enumerate(grid_rows):
            if len(row) != self.width:
                raise ValueError(f"Row {r} length {len(row)} != {self.width}")

        self.base_grid: List[List[str]] = []
        self.goals: Set[Pos] = set()
        self.plates: Set[Pos] = set()
        self.coil_idx: Dict[Pos, int] = {}
        self.initial_braziers: Set[Pos] = set()
        self.warp1: Optional[Pos] = None
        self.warp2: Optional[Pos] = None
        self.warp3: Optional[Pos] = None
        self.warp4: Optional[Pos] = None
        self.has_phase_gates: bool = False

        player: Optional[Pos] = None
        crates_init: List[Crate] = []

        for r, row in enumerate(grid_rows):
            brow: List[str] = []
            for c, ch in enumerate(row):
                if ch not in VALID_GRID_CHARS:
                    raise ValueError(f"Invalid tile '{ch}' at ({r},{c})")
                pos = (r, c)
                if ch in (
                    " ", "#", ".", "=", "I", "W", "T", "L", "C", "R", "D", "A",
                    "^", "v", "<", ">", "~", "o", "d", "u", "l", "r",
                ):
                    brow.append(ch)
                elif ch in ("(", ")"):
                    brow.append(ch)
                    self.has_phase_gates = True
                elif ch == "G":
                    brow.append("G")
                    self.goals.add(pos)
                elif ch == "E":
                    brow.append("E")
                    self.coil_idx[pos] = len(self.coil_idx)
                elif ch == "a":
                    brow.append("a")
                    self.initial_braziers.add(pos)
                elif ch == "p":
                    brow.append("p")
                    self.plates.add(pos)
                elif ch == "1":
                    brow.append("1")
                    if self.warp1 is not None:
                        raise ValueError("Multiple warp '1'")
                    self.warp1 = pos
                elif ch == "2":
                    brow.append("2")
                    if self.warp2 is not None:
                        raise ValueError("Multiple warp '2'")
                    self.warp2 = pos
                elif ch == "3":
                    brow.append("3")
                    if self.warp3 is not None:
                        raise ValueError("Multiple warp '3'")
                    self.warp3 = pos
                elif ch == "4":
                    brow.append("4")
                    if self.warp4 is not None:
                        raise ValueError("Multiple warp '4'")
                    self.warp4 = pos
                elif ch == "@":
                    brow.append(".")
                    if player is not None:
                        raise ValueError("Multiple players")
                    player = pos
                elif ch == "+":
                    brow.append("G")
                    self.goals.add(pos)
                    if player is not None:
                        raise ValueError("Multiple players")
                    player = pos
                elif ch == "B":
                    brow.append(".")
                    crates_init.append((r, c, CRATE_WOOD, False))
                elif ch == "X":
                    brow.append("G")
                    self.goals.add(pos)
                    crates_init.append((r, c, CRATE_WOOD, False))
                elif ch == "b":
                    brow.append(".")
                    crates_init.append((r, c, CRATE_WOOD, True))
                elif ch == "M":
                    brow.append(".")
                    crates_init.append((r, c, CRATE_METAL, False))
                elif ch == "K":
                    brow.append("G")
                    self.goals.add(pos)
                    crates_init.append((r, c, CRATE_METAL, False))
                elif ch == "F":
                    brow.append(".")
                    crates_init.append((r, c, CRATE_ICE, False))
                elif ch == "Q":
                    brow.append("G")
                    self.goals.add(pos)
                    crates_init.append((r, c, CRATE_ICE, False))
                elif ch == "P":
                    brow.append(".")
                    crates_init.append((r, c, CRATE_PRISM, False))
                elif ch == "O":
                    brow.append("G")
                    self.goals.add(pos)
                    crates_init.append((r, c, CRATE_PRISM, False))
            self.base_grid.append(brow)

        if (self.warp1 is None) != (self.warp2 is None):
            raise ValueError("Unpaired warp pair 1/2")
        if (self.warp3 is None) != (self.warp4 is None):
            raise ValueError("Unpaired warp pair 3/4")
        if len(self.goals) == 0:
            raise ValueError("Level must have at least 1 goal 'G'")
        if len(crates_init) < len(self.goals):
            raise ValueError(
                f"Not enough crates ({len(crates_init)}) for goals ({len(self.goals)})"
            )

        # V3.0 Squad Co-op mode vs Solo mode
        self.is_squad_mode: bool = bool(spawns)
        self.spawns: Optional[Dict[str, Pos]] = None
        crate_init_positions: Set[Pos] = {(r, c) for r, c, _, _ in crates_init}

        if self.is_squad_mode and spawns is not None:
            norm_spawns: Dict[str, Pos] = {}
            for pid, coords in spawns.items():
                if pid not in self.party_set:
                    raise ValueError(f"Spawn Pokémon '{pid}' not in party {self.party}")
                sr, sc = int(coords[0]), int(coords[1])
                if not self._in_bounds(sr, sc):
                    raise ValueError(f"Spawn for '{pid}' out of bounds: {(sr, sc)}")
                norm_spawns[pid] = (sr, sc)

            squad_map: Dict[str, Pos] = {}
            for pid in self.party:
                if pid in norm_spawns:
                    spos = norm_spawns[pid]
                elif player is not None:
                    spos = player
                else:
                    raise ValueError(
                        f"Missing spawn for Pokémon '{pid}' and no '@' in grid"
                    )
                if spos in crate_init_positions:
                    raise ValueError(f"Spawn for '{pid}' overlaps crate at {spos}")
                squad_map[pid] = spos

            if len(set(squad_map.values())) != len(self.party):
                raise ValueError(f"Overlapping squad spawns: {squad_map}")

            self.spawns = dict(squad_map)
            active_pos: Pos = squad_map[self.party[0]]
            squad_init: Tuple[Tuple[str, Pos], ...] = tuple(
                (pid, squad_map[pid]) for pid in self.party
            )
        else:
            if player is None:
                raise ValueError("No player found")
            active_pos = player
            squad_init = ()

        # V3.0 Per-Pokémon Skill PP tracking
        self.has_pp: bool = bool(skill_pp)
        self.skill_pp: Optional[Dict[str, int]] = None
        if self.has_pp and skill_pp is not None:
            self.skill_pp = {
                pid: max(0, int(skill_pp.get(pid, 99))) for pid in self.party
            }
            pp_init: Tuple[int, ...] = tuple(self.skill_pp[pid] for pid in self.party)
        else:
            pp_init = ()

        self.total_crates: int = len(crates_init)
        self.num_goals: int = len(self.goals)
        self.goals_frozen: FrozenSet[Pos] = frozenset(self.goals)
        self.all_coils_mask: int = (1 << len(self.coil_idx)) - 1
        self.initial_braziers_tuple: Tuple[Pos, ...] = tuple(sorted(self.initial_braziers))
        self.plates_tuple: Tuple[Pos, ...] = tuple(sorted(self.plates))

        # Initial passive Mobile Torch reaction for any pre-ignited 'b' crates
        init_overrides: Dict[Pos, str] = {}
        init_reactions: Set[str] = set()
        for cr, cc, kind, ignited in crates_init:
            if kind == CRATE_WOOD and ignited:
                self._trigger_mobile_torch((cr, cc), init_overrides, init_reactions)

        self.initial_reactions: FrozenSet[str] = frozenset(init_reactions)
        self.start_state: State = (
            active_pos,
            self.party[0],
            tuple(sorted(crates_init)),
            self._canonical_overrides(init_overrides),
            0,
            (),
            squad_init,
            pp_init,
            0,
        )

        # 100% mathematically lossless dead corners for '.' tiles bounded by '#'/' ' on 2 orthogonal sides.
        # Only pruned when len(crates) == len(goals) (so EVERY crate must reach a goal 'G'):
        #   - Metal crate can NEVER leave a dead corner (Bulbasaur can't pull metal, Machop can't push from wall).
        #   - Any crate can NEVER leave a dead corner if Bulbasaur is NOT in party.
        self.perm_dead_corners: Set[Pos] = set()
        for r in range(self.height):
            for c in range(self.width):
                if self.base_grid[r][c] == ".":
                    up_w = (r == 0) or self.base_grid[r - 1][c] in (" ", "#")
                    dn_w = (r == self.height - 1) or self.base_grid[r + 1][c] in (" ", "#")
                    lt_w = (c == 0) or self.base_grid[r][c - 1] in (" ", "#")
                    rt_w = (c == self.width - 1) or self.base_grid[r][c + 1] in (" ", "#")
                    if (up_w or dn_w) and (lt_w or rt_w):
                        self.perm_dead_corners.add((r, c))

    # -----------------------------------------------------------------------
    # Low-level Terrain & Gate Helpers
    # -----------------------------------------------------------------------

    def _in_bounds(self, r: int, c: int) -> bool:
        return 0 <= r < self.height and 0 <= c < self.width

    def _eff_tile(self, pos: Pos, overrides: Dict[Pos, str]) -> str:
        val = overrides.get(pos)
        if val is not None:
            return val
        return self.base_grid[pos[0]][pos[1]]

    def _set_tile(self, pos: Pos, ch: str, overrides: Dict[Pos, str]) -> None:
        if ch == self.base_grid[pos[0]][pos[1]]:
            overrides.pop(pos, None)
        else:
            overrides[pos] = ch

    def _canonical_overrides(self, overrides: Dict[Pos, str]) -> Tuple[Tuple[Pos, str], ...]:
        if not overrides:
            return ()
        cleaned = [
            (pos, ch)
            for pos, ch in overrides.items()
            if ch != self.base_grid[pos[0]][pos[1]]
        ]
        cleaned.sort()
        return tuple(cleaned)

    def _canonical_squad(self, squad_map: Dict[str, Pos]) -> Tuple[Tuple[str, Pos], ...]:
        if not self.is_squad_mode:
            return ()
        return tuple((pid, squad_map[pid]) for pid in self.party)

    def _is_electric_open(self, energized_e: int) -> bool:
        return energized_e == self.all_coils_mask

    def _is_fire_open(self, overrides: Dict[Pos, str]) -> bool:
        for bpos in self.initial_braziers_tuple:
            if self._eff_tile(bpos, overrides) != "A":
                return False
        return True

    def _is_pressure_open(
        self,
        player: Pos,
        crate_positions: Set[Pos],
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
    ) -> bool:
        for p in self.plates_tuple:
            if p == player or p in crate_positions or p in parked_positions:
                return True
        return False

    def _has_parked_on_plate(self, parked_positions: Set[Pos]) -> bool:
        if not parked_positions or not self.plates_tuple:
            return False
        for p in self.plates_tuple:
            if p in parked_positions:
                return True
        return False

    def _is_phase_gate_closed(self, tile: str, phase_parity: int) -> bool:
        if tile == "(" and phase_parity != 0:
            return True
        if tile == ")" and phase_parity != 1:
            return True
        return False

    def _crack_if_thin_ice(
        self, pos: Pos, overrides: Dict[Pos, str], reactions: Set[str]
    ) -> None:
        if self._eff_tile(pos, overrides) == "~":
            self._set_tile(pos, "W", overrides)
            reactions.add("thin_ice_crack")

    def _warp_partner(self, pos: Pos, overrides: Dict[Pos, str]) -> Optional[Pos]:
        t = self._eff_tile(pos, overrides)
        if t == "1":
            return self.warp2
        if t == "2":
            return self.warp1
        if t == "3":
            return self.warp4
        if t == "4":
            return self.warp3
        return None

    def _can_player_enter(
        self,
        pos: Pos,
        poke: str,
        crate_positions: Set[Pos],
        overrides: Dict[Pos, str],
        pressure_open: bool,
        electric_open: bool,
        fire_open: bool,
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> bool:
        r, c = pos
        if not self._in_bounds(r, c):
            return False
        if pos in crate_positions:
            return False
        if pos in parked_positions:
            return False
        t = self._eff_tile(pos, overrides)
        if t in (" ", "#", "T", "L", "E", "a", "A") or t in LEDGE_DIRS:
            return False
        if t == "W" and poke != POKE_SQUIRTLE:
            return False
        if t == "D" and not pressure_open:
            return False
        if t == "C" and not electric_open:
            return False
        if t == "R" and not fire_open:
            return False
        if self._is_phase_gate_closed(t, phase_parity):
            return False
        return True

    def _can_crate_enter(
        self,
        pos: Pos,
        kind: str,
        occupied_crates: Set[Pos],
        overrides: Dict[Pos, str],
        pressure_open: bool,
        electric_open: bool,
        fire_open: bool,
        player_block: Optional[Pos] = None,
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> bool:
        r, c = pos
        if not self._in_bounds(r, c):
            return False
        if pos in occupied_crates:
            return False
        if player_block is not None and pos == player_block:
            return False
        if pos in parked_positions:
            return False
        t = self._eff_tile(pos, overrides)
        if t in (" ", "#", "T", "E", "a", "A") or t in LEDGE_DIRS:
            return False
        if t == "W":
            return kind in (CRATE_WOOD, CRATE_ICE)
        if t == "L":
            return kind == CRATE_ICE
        if t == "D" and not pressure_open:
            return False
        if t == "C" and not electric_open:
            return False
        if t == "R" and not fire_open:
            return False
        if self._is_phase_gate_closed(t, phase_parity):
            return False
        return True

    # -----------------------------------------------------------------------
    # Chemical Reaction Helpers
    # -----------------------------------------------------------------------

    def _chain_burn_thorns(self, start_pos: Pos, overrides: Dict[Pos, str]) -> int:
        """Flood-fill 4-connected 'T' Thorns -> '.'."""
        if self._eff_tile(start_pos, overrides) != "T":
            return 0
        q: deque[Pos] = deque([start_pos])
        self._set_tile(start_pos, ".", overrides)
        burned = 1
        while q:
            cr, cc = q.popleft()
            for _, dr, dc in DIRS:
                nr, nc = cr + dr, cc + dc
                if self._in_bounds(nr, nc):
                    npos = (nr, nc)
                    if self._eff_tile(npos, overrides) == "T":
                        self._set_tile(npos, ".", overrides)
                        burned += 1
                        q.append(npos)
        return burned

    def _trigger_mobile_torch(
        self,
        torch_pos: Pos,
        overrides: Dict[Pos, str],
        reactions: Set[str],
    ) -> None:
        """
        Ignited Wood Crate ("Mobile Torch") passive reaction at torch_pos:
          - Lights any 4-adjacent 'a' Brazier -> 'A'
          - Chain-burns any 4-adjacent 'T' Thorns -> '.'
        """
        tr, tc = torch_pos
        for _, dr, dc in DIRS:
            nr, nc = tr + dr, tc + dc
            if not self._in_bounds(nr, nc):
                continue
            npos = (nr, nc)
            nt = self._eff_tile(npos, overrides)
            if nt == "a":
                self._set_tile(npos, "A", overrides)
                reactions.add("brazier_lit")
                reactions.add("ignited_torch")
            elif nt == "T":
                if self._chain_burn_thorns(npos, overrides) > 0:
                    reactions.add("thorn_chain_burn")
                    reactions.add("ignited_torch")

    # -----------------------------------------------------------------------
    # Motion Resolution (Ice / Wind / Warp / Water Bridge / Lava Cooling / Torch)
    # -----------------------------------------------------------------------

    def _resolve_crate_motion(
        self,
        start_pos: Pos,
        kind: str,
        ignited: bool,
        dr: int,
        dc: int,
        player_block: Pos,
        other_crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        electric_open: bool,
        reactions: Set[str],
        allow_ice_slide: bool = True,
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> Tuple[Optional[Crate], bool, bool, bool]:
        """
        Resolves crate entering `start_pos` moving along (dr, dc):
          - Pressure gate 'D' with parked teammate on 'p' -> teammate_plate
          - Open phase gate '(' / ')' -> phase_gate_sync
          - Destructive reactions on 'W' (Wood->'=', Ice->'I') and 'L' (Ice->'.')
          - Mobile Torch adjacent lighting/burning if ignited Wood
          - Slippery Ice 'I' sliding (if allow_ice_slide; parked teammate -> teammate_bumper)
          - Wind Current '^','v','<','>' pushing (Metal is IMMUNE -> wind shield; parked teammate -> teammate_bumper)
          - Warp pairs '1'/'2', '3'/'4'
        Returns (final_crate_or_None_if_consumed, slid_ice, moved_wind, warped).
        """
        cur = start_pos
        cur_dr, cur_dc = dr, dc
        slid_ice = False
        moved_wind = False
        warped = False
        other_positions = set(other_crate_map.keys())

        for _ in range(MAX_MOTION_STEPS):
            t = self._eff_tile(cur, overrides)

            if t == "D" and self._has_parked_on_plate(parked_positions):
                reactions.add("teammate_plate")
            if t in ("(", ")"):
                reactions.add("phase_gate_sync")

            # 1. Destructive terrain reactions (checked BEFORE Mobile Torch!)
            if t == "W":
                if kind == CRATE_WOOD:
                    self._set_tile(cur, "=", overrides)
                    reactions.add("wood_bridge")
                    return None, slid_ice, moved_wind, warped
                if kind == CRATE_ICE:
                    self._set_tile(cur, "I", overrides)
                    reactions.add("ice_bridge")
                    return None, slid_ice, moved_wind, warped
            if t == "L" and kind == CRATE_ICE:
                self._set_tile(cur, ".", overrides)
                reactions.add("ice_cools_lava")
                return None, slid_ice, moved_wind, warped

            # 2. Mobile Torch passive reaction on non-water cell
            if kind == CRATE_WOOD and ignited:
                self._trigger_mobile_torch(cur, overrides, reactions)

            # Recompute dynamic fire gate state (torch may have just lit a brazier)
            fire_open = self._is_fire_open(overrides)

            # 3. Slippery Ice 'I'
            if t == "I" and allow_ice_slide:
                nxt = (cur[0] + cur_dr, cur[1] + cur_dc)
                p_open = self._is_pressure_open(player_block, other_positions, parked_positions)
                if self._can_crate_enter(
                    nxt,
                    kind,
                    other_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    player_block,
                    parked_positions,
                    phase_parity,
                ):
                    cur = nxt
                    slid_ice = True
                    continue
                if nxt in parked_positions:
                    reactions.add("teammate_bumper")
                break

            # 4. Wind Current Tiles '^', 'v', '<', '>'
            if t in WIND_DIRS:
                if kind == CRATE_METAL:
                    reactions.add("wind_metal_shield")
                    break
                w_dr, w_dc = WIND_DIRS[t]
                nxt = (cur[0] + w_dr, cur[1] + w_dc)
                p_open = self._is_pressure_open(player_block, other_positions, parked_positions)
                if self._can_crate_enter(
                    nxt,
                    kind,
                    other_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    player_block,
                    parked_positions,
                    phase_parity,
                ):
                    cur = nxt
                    cur_dr, cur_dc = w_dr, w_dc
                    allow_ice_slide = True
                    moved_wind = True
                    continue
                # Blocked by a Metal crate acting as Wind Shield, or parked squad teammate?
                blk = other_crate_map.get(nxt)
                if blk is not None and blk[0] == CRATE_METAL:
                    reactions.add("wind_metal_shield")
                elif nxt in parked_positions:
                    reactions.add("teammate_bumper")
                break

            # 5. Paired Warps '1'/'2', '3'/'4'
            w_dest = self._warp_partner(cur, overrides)
            if (
                w_dest is not None
                and w_dest != player_block
                and w_dest not in other_positions
                and w_dest not in parked_positions
            ):
                cur = w_dest
                warped = True
                if kind == CRATE_WOOD and ignited:
                    self._trigger_mobile_torch(cur, overrides, reactions)
                break

            break

        return (cur[0], cur[1], kind, ignited), slid_ice, moved_wind, warped

    def _resolve_player_motion(
        self,
        start_pos: Pos,
        poke: str,
        dr: int,
        dc: int,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        electric_open: bool,
        reactions: Set[str],
        other_squad_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
        pp_list: Optional[List[int]] = None,
        allow_ice_slide: bool = True,
        is_active: bool = True,
    ) -> Tuple[Pos, bool, bool, bool, bool]:
        """
        Resolves player (or pulled squad teammate) entering `start_pos` moving along (dr, dc):
          - Pressure gate 'D' with parked teammate on 'p' -> teammate_plate
          - Open phase gate '(' / ')' -> phase_gate_sync
          - Oran Berry 'o' -> '.' +1 PP (berry_pp_refill)
          - Slippery Ice 'I' sliding (if allow_ice_slide; parked teammate -> teammate_bumper)
          - Wind Current '^','v','<','>' pushing (loop guard max 20; parked teammate -> teammate_bumper)
          - Warp pairs '1'/'2', '3'/'4'
        Returns (final_pos, slid_ice, moved_wind, warped, surfed_water).
        """
        cur = start_pos
        cur_dr, cur_dc = dr, dc
        slid_ice = False
        moved_wind = False
        warped = False
        crate_positions = set(crate_map.keys())
        fire_open = self._is_fire_open(overrides)
        surfed = self._eff_tile(cur, overrides) == "W"

        for _ in range(MAX_MOTION_STEPS):
            t = self._eff_tile(cur, overrides)
            if t == "W":
                surfed = True
            if t == "D" and is_active and self._has_parked_on_plate(other_squad_positions):
                reactions.add("teammate_plate")
            if t in ("(", ")"):
                reactions.add("phase_gate_sync")
            if t == "o":
                self._set_tile(cur, ".", overrides)
                if pp_list is not None:
                    pp_list[self.poke_to_idx[poke]] += 1
                reactions.add("berry_pp_refill")
                t = "."

            if t == "I" and allow_ice_slide:
                nxt = (cur[0] + cur_dr, cur[1] + cur_dc)
                p_open = self._is_pressure_open(nxt, crate_positions, other_squad_positions)
                if self._can_player_enter(
                    nxt,
                    poke,
                    crate_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    other_squad_positions,
                    phase_parity,
                ):
                    cur = nxt
                    slid_ice = True
                    if self._eff_tile(cur, overrides) == "W":
                        surfed = True
                    continue
                if nxt in other_squad_positions:
                    reactions.add("teammate_bumper")
                break

            if t in WIND_DIRS:
                w_dr, w_dc = WIND_DIRS[t]
                nxt = (cur[0] + w_dr, cur[1] + w_dc)
                p_open = self._is_pressure_open(nxt, crate_positions, other_squad_positions)
                if self._can_player_enter(
                    nxt,
                    poke,
                    crate_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    other_squad_positions,
                    phase_parity,
                ):
                    cur = nxt
                    cur_dr, cur_dc = w_dr, w_dc
                    allow_ice_slide = True
                    moved_wind = True
                    if self._eff_tile(cur, overrides) == "W":
                        surfed = True
                    continue
                blk = crate_map.get(nxt)
                if blk is not None and blk[0] == CRATE_METAL:
                    reactions.add("wind_metal_shield")
                elif nxt in other_squad_positions:
                    reactions.add("teammate_bumper")
                break

            w_dest = self._warp_partner(cur, overrides)
            if (
                w_dest is not None
                and w_dest not in crate_positions
                and w_dest not in other_squad_positions
            ):
                cur = w_dest
                warped = True
                break

            break

        if surfed:
            reactions.add("squirtle_surf")

        return cur, slid_ice, moved_wind, warped, surfed

    # -----------------------------------------------------------------------
    # Beam Helpers (Pikachu, Charmander, Squirtle) with Prism Refraction
    # -----------------------------------------------------------------------

    def _cast_pikachu_bolt(
        self,
        player: Pos,
        dr: int,
        dc: int,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        energized_e: int,
        reactions: Set[str],
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> Optional[int]:
        electric_open = self._is_electric_open(energized_e)
        fire_open = self._is_fire_open(overrides)
        crate_positions = set(crate_map.keys())
        p_open = self._is_pressure_open(player, crate_positions, parked_positions)

        visited_prisms: Set[Pos] = set()
        network_seeds: Set[Pos] = set()
        direct_coils: Set[Pos] = set()
        prism_hit_anything: List[bool] = [False]

        def trace_ray(origin: Pos, r_dr: int, r_dc: int, from_prism: bool) -> None:
            cr, cc = origin[0] + r_dr, origin[1] + r_dc
            while self._in_bounds(cr, cc):
                pos = (cr, cc)
                t = self._eff_tile(pos, overrides)
                if t in (" ", "#", "T", "L", "a", "A"):
                    break
                if t == "C" and not electric_open:
                    break
                if t == "R" and not fire_open:
                    break
                if t == "D" and not p_open:
                    break
                if self._is_phase_gate_closed(t, phase_parity):
                    break
                if t == "E":
                    direct_coils.add(pos)
                    if from_prism:
                        prism_hit_anything[0] = True
                    break

                crate = crate_map.get(pos)
                if crate is not None:
                    ckind = crate[0]
                    if ckind == CRATE_METAL:
                        network_seeds.add(pos)
                        if from_prism:
                            prism_hit_anything[0] = True
                        break
                    if ckind == CRATE_PRISM:
                        if pos not in visited_prisms:
                            visited_prisms.add(pos)
                            for _, ndr, ndc in DIRS:
                                trace_ray(pos, ndr, ndc, True)
                        break
                    # 'wood' and 'ice' crates do not block lightning

                if t == "W":
                    network_seeds.add(pos)
                    if from_prism:
                        prism_hit_anything[0] = True

                cr += r_dr
                cc += r_dc

        trace_ray(player, dr, dc, False)

        # 4-connected conductive flood-fill across all 'W' tiles and 'M' metal crates
        # Compute connected components starting from network_seeds so we accurately
        # attribute electric_water_circuit and electric_metal_circuit.
        visited_net: Set[Pos] = set()
        new_e = energized_e
        new_direct = False
        used_water_circuit = False
        used_metal_circuit = False

        for cpos in direct_coils:
            bit = 1 << self.coil_idx[cpos]
            if not (energized_e & bit):
                new_e |= bit
                new_direct = True

        for seed in network_seeds:
            if seed in visited_net:
                continue
            comp_q: deque[Pos] = deque([seed])
            visited_net.add(seed)
            comp_has_water = False
            comp_has_metal = False
            comp_coils: Set[Pos] = set()

            while comp_q:
                curr = comp_q.popleft()
                if self._eff_tile(curr, overrides) == "W":
                    comp_has_water = True
                cinfo = crate_map.get(curr)
                if cinfo is not None and cinfo[0] == CRATE_METAL:
                    comp_has_metal = True

                for _, ndr, ndc in DIRS:
                    nr, nc = curr[0] + ndr, curr[1] + ndc
                    if not self._in_bounds(nr, nc):
                        continue
                    npos = (nr, nc)
                    nt = self._eff_tile(npos, overrides)
                    if nt == "E":
                        comp_coils.add(npos)
                    elif npos not in visited_net:
                        ncinfo = crate_map.get(npos)
                        if nt == "W" or (ncinfo is not None and ncinfo[0] == CRATE_METAL):
                            visited_net.add(npos)
                            comp_q.append(npos)

            comp_newly_energized = False
            for cpos in comp_coils:
                bit = 1 << self.coil_idx[cpos]
                if not (energized_e & bit):
                    new_e |= bit
                    comp_newly_energized = True

            if comp_newly_energized:
                if comp_has_water:
                    used_water_circuit = True
                if comp_has_metal:
                    used_metal_circuit = True

        if new_e == energized_e:
            return None

        if used_water_circuit:
            reactions.add("electric_water_circuit")
        if used_metal_circuit:
            reactions.add("electric_metal_circuit")
        if new_direct and not used_water_circuit and not used_metal_circuit:
            reactions.add("electric_direct")
        if visited_prisms and prism_hit_anything[0]:
            reactions.add("prism_refraction")

        return new_e

    def _apply_fire_beam(
        self,
        origin: Pos,
        dr: int,
        dc: int,
        max_dist: int,
        visited_prisms: Set[Pos],
        player: Pos,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        electric_open: bool,
        reactions: Set[str],
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> bool:
        """
        Recursive Charmander fire beam helper:
          - max_dist=2 from player, max_dist=3 from Prism
          - Stops on first solid or crate hit (or 'I' / empty '~' floor melted)
          - Passes harmlessly over parked squad teammates and ledges
        Returns True iff state changed.
        """
        changed = False
        for dist in range(1, max_dist + 1):
            pos = (origin[0] + dr * dist, origin[1] + dc * dist)
            if not self._in_bounds(pos[0], pos[1]):
                break

            t = self._eff_tile(pos, overrides)
            fire_open = self._is_fire_open(overrides)
            p_open = self._is_pressure_open(player, set(crate_map.keys()), parked_positions)

            # Solid non-reactive blockers
            if t in (" ", "#", "L", "E", "A"):
                break
            if t == "C" and not electric_open:
                break
            if t == "R" and not fire_open:
                break
            if t == "D" and not p_open:
                break
            if self._is_phase_gate_closed(t, phase_parity):
                break

            # Reactive solid terrain
            if t == "T":
                if self._chain_burn_thorns(pos, overrides) > 0:
                    reactions.add("thorn_chain_burn")
                    changed = True
                break
            if t == "a":
                self._set_tile(pos, "A", overrides)
                reactions.add("brazier_lit")
                changed = True
                break

            # Crate hit?
            crate = crate_map.get(pos)
            if crate is not None:
                ckind, cignited = crate
                if ckind == CRATE_PRISM:
                    if pos not in visited_prisms:
                        visited_prisms.add(pos)
                        sub_changed = False
                        for _, ndr, ndc in DIRS:
                            if self._apply_fire_beam(
                                pos,
                                ndr,
                                ndc,
                                3,
                                visited_prisms,
                                player,
                                crate_map,
                                overrides,
                                electric_open,
                                reactions,
                                parked_positions,
                                phase_parity,
                            ):
                                sub_changed = True
                        if sub_changed:
                            reactions.add("prism_refraction")
                            changed = True
                    break
                if ckind == CRATE_ICE:
                    del crate_map[pos]
                    if t in (".", "I", "~"):
                        self._set_tile(pos, "W", overrides)
                    reactions.add("ice_melts_to_water")
                    changed = True
                    break
                if ckind == CRATE_WOOD:
                    if not cignited:
                        crate_map[pos] = (CRATE_WOOD, True)
                        reactions.add("ignited_torch")
                        self._trigger_mobile_torch(pos, overrides, reactions)
                        changed = True
                    break
                # Heavy Metal crate blocks fire without reacting
                break

            # Ice floor (no crate) -> melts 'I' -> '.' and stops beam (precise 1-tile brake pad)
            if t == "I":
                self._set_tile(pos, ".", overrides)
                reactions.add("fire_brake_ice")
                changed = True
                break

            # Empty Cracked Thin Ice '~' (no crate, no parked teammate) -> melts '~' -> 'W' and stops beam
            if t == "~" and pos not in parked_positions:
                self._set_tile(pos, "W", overrides)
                reactions.add("thin_ice_crack")
                changed = True
                break

        return changed

    def _apply_water_beam(
        self,
        origin: Pos,
        dr: int,
        dc: int,
        max_dist: int,
        visited_prisms: Set[Pos],
        player: Pos,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        puddles: List[Pos],
        electric_open: bool,
        reactions: Set[str],
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> bool:
        """
        Recursive Squirtle water beam helper:
          - max_dist=2 from player, max_dist=2 from Prism
          - First checks dist 1..max_dist for primary targets ('P' Prism, 'L' Lava, ignited Wood)
          - If no primary target hit, sprays a 'W' puddle on empty '.' at dist 1 (FIFO max 3)
          - Passes harmlessly over parked squad teammates and ledges
        Returns True iff state changed.
        """
        # Pass 1: check primary targets along dist 1..max_dist
        for dist in range(1, max_dist + 1):
            pos = (origin[0] + dr * dist, origin[1] + dc * dist)
            if not self._in_bounds(pos[0], pos[1]):
                break

            t = self._eff_tile(pos, overrides)
            fire_open = self._is_fire_open(overrides)
            p_open = self._is_pressure_open(player, set(crate_map.keys()), parked_positions)

            if t in (" ", "#", "T", "E", "a", "A"):
                break
            if t == "C" and not electric_open:
                break
            if t == "R" and not fire_open:
                break
            if t == "D" and not p_open:
                break
            if self._is_phase_gate_closed(t, phase_parity):
                break

            if t == "L":
                self._set_tile(pos, ".", overrides)
                reactions.add("squirtle_cool_lava")
                return True

            crate = crate_map.get(pos)
            if crate is not None:
                ckind, cignited = crate
                if ckind == CRATE_PRISM:
                    if pos not in visited_prisms:
                        visited_prisms.add(pos)
                        sub_changed = False
                        for _, ndr, ndc in DIRS:
                            if self._apply_water_beam(
                                pos,
                                ndr,
                                ndc,
                                2,
                                visited_prisms,
                                player,
                                crate_map,
                                overrides,
                                puddles,
                                electric_open,
                                reactions,
                                parked_positions,
                                phase_parity,
                            ):
                                sub_changed = True
                        if sub_changed:
                            reactions.add("prism_refraction")
                            return True
                    return False
                if ckind == CRATE_WOOD and cignited:
                    crate_map[pos] = (CRATE_WOOD, False)
                    reactions.add("squirtle_extinguish")
                    return True
                # Unignited wood, metal, or ice blocks water beam
                break

        # Pass 2: no primary target -> spray 'W' puddle on empty '.' at dist 1
        d1 = (origin[0] + dr, origin[1] + dc)
        if (
            self._in_bounds(d1[0], d1[1])
            and d1 != player
            and d1 not in crate_map
            and d1 not in parked_positions
            and self._eff_tile(d1, overrides) == "."
        ):
            if len(puddles) >= MAX_SQUIRTLE_PUDDLES:
                oldest = puddles.pop(0)
                if (
                    self._eff_tile(oldest, overrides) == "W"
                    and oldest != player
                    and oldest not in parked_positions
                ):
                    self._set_tile(oldest, ".", overrides)
            self._set_tile(d1, "W", overrides)
            puddles.append(d1)
            reactions.add("squirtle_puddle")
            return True

        return False

    def _apply_ice_beam(
        self,
        origin: Pos,
        dr: int,
        dc: int,
        max_dist: int,
        visited_prisms: Set[Pos],
        player: Pos,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        puddles: List[Pos],
        electric_open: bool,
        reactions: Set[str],
        parked_positions: Set[Pos] = frozenset(),  # type: ignore
        phase_parity: int = 0,
    ) -> bool:
        """
        Recursive Glaceon ice beam helper:
          - max_dist=3 from player, max_dist=3 from Prism (cycle-safe visited_prisms)
          - Freezes 'W' -> 'I' (removing from puddles if present), reinforces '~' -> 'I',
            cools 'L' -> '.', extinguishes ignited Wood crate, refracts 4-way through Prism 'P'
          - Blocked by ' ', '#', 'T', 'E', 'a', 'A', closed gates, or non-ignited non-prism crates
          - Passes over '.', 'G', 'I', '=', 'p', '1234', 'o', ledges, open gates, and parked teammates
        Returns True iff state changed.
        """
        changed = False
        for dist in range(1, max_dist + 1):
            pos = (origin[0] + dr * dist, origin[1] + dc * dist)
            if not self._in_bounds(pos[0], pos[1]):
                break

            t = self._eff_tile(pos, overrides)
            fire_open = self._is_fire_open(overrides)
            p_open = self._is_pressure_open(player, set(crate_map.keys()), parked_positions)

            # Solid non-reactive blockers
            if t in (" ", "#", "T", "E", "a", "A"):
                break
            if t == "C" and not electric_open:
                break
            if t == "R" and not fire_open:
                break
            if t == "D" and not p_open:
                break
            if self._is_phase_gate_closed(t, phase_parity):
                break

            # Lava 'L' -> cools to '.'
            if t == "L":
                self._set_tile(pos, ".", overrides)
                reactions.add("glaceon_ice_beam")
                changed = True
                break

            # Crate hit?
            crate = crate_map.get(pos)
            if crate is not None:
                ckind, cignited = crate
                if ckind == CRATE_PRISM:
                    if pos not in visited_prisms:
                        visited_prisms.add(pos)
                        sub_changed = False
                        for _, ndr, ndc in DIRS:
                            if self._apply_ice_beam(
                                pos,
                                ndr,
                                ndc,
                                3,
                                visited_prisms,
                                player,
                                crate_map,
                                overrides,
                                puddles,
                                electric_open,
                                reactions,
                                parked_positions,
                                phase_parity,
                            ):
                                sub_changed = True
                        if sub_changed:
                            reactions.add("prism_refraction")
                            changed = True
                    break
                if ckind == CRATE_WOOD and cignited:
                    crate_map[pos] = (CRATE_WOOD, False)
                    reactions.add("glaceon_ice_beam")
                    changed = True
                    break
                # Non-ignited wood, metal, or ice crate blocks beam
                break

            # Water 'W' -> freezes to 'I' (and removes from squirtle_puddles if present)
            if t == "W":
                self._set_tile(pos, "I", overrides)
                if pos in puddles:
                    puddles.remove(pos)
                reactions.add("glaceon_ice_beam")
                changed = True
                break

            # Thin Ice '~' -> reinforces to 'I'
            if t == "~":
                self._set_tile(pos, "I", overrides)
                reactions.add("glaceon_ice_beam")
                changed = True
                break

        return changed

    # -----------------------------------------------------------------------
    # V3.0 Expanded Roster Skill Helpers (Gengar, Lucario, Mew, Glaceon)
    # -----------------------------------------------------------------------

    def _skill_gengar(
        self,
        player: Pos,
        dr: int,
        dc: int,
        crates_tup: Tuple[Crate, ...],
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        energized_e: int,
        puddles_tup: Tuple[Pos, ...],
        squad_map: Dict[str, Pos],
        parked_positions: Set[Pos],
        electric_open: bool,
        reactions: Set[str],
        pp_list_sk: Optional[List[int]],
        phase_parity: int,
        next_parity: int,
    ) -> Optional[Tuple[State, Dict[str, object]]]:
        """Gengar ("0094") — 暗影穿行: phase through a solid obstacle/crate/teammate to p2."""
        p1 = (player[0] + dr, player[1] + dc)
        p2 = (player[0] + dr * 2, player[1] + dc * 2)
        if not self._in_bounds(p1[0], p1[1]) or not self._in_bounds(p2[0], p2[1]):
            return None

        t1 = self._eff_tile(p1, overrides)
        if t1 == " ":
            return None

        crate_positions = set(crate_map.keys())
        fire_open = self._is_fire_open(overrides)
        p_open_p1 = self._is_pressure_open(player, crate_positions, parked_positions)
        is_closed_gate = (
            (t1 == "C" and not electric_open)
            or (t1 == "R" and not fire_open)
            or (t1 == "D" and not p_open_p1)
            or self._is_phase_gate_closed(t1, phase_parity)
        )
        is_phaseable = (
            t1 in ("#", "T", "E", "a", "A")
            or t1 in LEDGE_DIRS
            or is_closed_gate
            or (p1 in crate_map)
            or (p1 in parked_positions)
        )
        if not is_phaseable:
            return None

        p_open_p2 = self._is_pressure_open(p2, crate_positions, parked_positions)
        if not self._can_player_enter(
            p2,
            POKE_GENGAR,
            crate_positions,
            overrides,
            p_open_p2,
            electric_open,
            fire_open,
            parked_positions,
            phase_parity,
        ):
            return None

        self._crack_if_thin_ice(player, overrides, reactions)
        reactions.add("gengar_shadow_phase")
        p_final, _, _, _, _ = self._resolve_player_motion(
            p2,
            POKE_GENGAR,
            dr,
            dc,
            crate_map,
            overrides,
            electric_open,
            reactions,
            other_squad_positions=parked_positions,
            phase_parity=phase_parity,
            pp_list=pp_list_sk,
            allow_ice_slide=True,
            is_active=True,
        )
        if self.is_squad_mode:
            squad_map[POKE_GENGAR] = p_final
        new_state: State = (
            p_final,
            POKE_GENGAR,
            crates_tup,
            self._canonical_overrides(overrides),
            energized_e,
            puddles_tup,
            self._canonical_squad(squad_map),
            tuple(pp_list_sk) if pp_list_sk is not None else (),
            next_parity,
        )
        return new_state, {
            "cost": 1,
            "push": False,
            "skill": True,
            "skill_poke": POKE_GENGAR,
            "passive_poke": None,
            "reactions": frozenset(reactions),
        }

    def _skill_lucario(
        self,
        player: Pos,
        dr: int,
        dc: int,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        energized_e: int,
        puddles_tup: Tuple[Pos, ...],
        squad_tup: Tuple[Tuple[str, Pos], ...],
        parked_positions: Set[Pos],
        electric_open: bool,
        reactions: Set[str],
        pp_list_sk: Optional[List[int]],
        phase_parity: int,
        next_parity: int,
    ) -> Optional[Tuple[State, Dict[str, object]]]:
        """Lucario ("0448") — 波导弹: dist 1..4 aura ray pushes first crate of ANY kind 1 tile forward."""
        crate_positions = set(crate_map.keys())
        fire_open = self._is_fire_open(overrides)
        p_open_ray = self._is_pressure_open(player, crate_positions, parked_positions)

        target_pos: Optional[Pos] = None
        for dist in range(1, 5):
            pos = (player[0] + dr * dist, player[1] + dc * dist)
            if not self._in_bounds(pos[0], pos[1]):
                break
            t = self._eff_tile(pos, overrides)
            if t in (" ", "#", "T", "E", "a", "A"):
                break
            if t == "C" and not electric_open:
                break
            if t == "R" and not fire_open:
                break
            if t == "D" and not p_open_ray:
                break
            if self._is_phase_gate_closed(t, phase_parity):
                break
            if pos in crate_map:
                target_pos = pos
                break

        if target_pos is None:
            return None

        ckind, cignited = crate_map[target_pos]
        next_pos = (target_pos[0] + dr, target_pos[1] + dc)
        other_crate_map = dict(crate_map)
        del other_crate_map[target_pos]
        other_positions = set(other_crate_map.keys())
        p_open_push = self._is_pressure_open(player, other_positions, parked_positions)

        if not self._can_crate_enter(
            next_pos,
            ckind,
            other_positions,
            overrides,
            p_open_push,
            electric_open,
            fire_open,
            player,
            parked_positions,
            phase_parity,
        ):
            return None

        self._crack_if_thin_ice(target_pos, overrides, reactions)
        reactions.add("lucario_aura_push")
        final_crate, _, _, _ = self._resolve_crate_motion(
            next_pos,
            ckind,
            cignited,
            dr,
            dc,
            player,
            other_crate_map,
            overrides,
            electric_open,
            reactions,
            allow_ice_slide=True,
            parked_positions=parked_positions,
            phase_parity=phase_parity,
        )

        new_crate_map = dict(other_crate_map)
        if final_crate is not None:
            new_crate_map[(final_crate[0], final_crate[1])] = (
                final_crate[2],
                final_crate[3],
            )
        new_crates = tuple(
            sorted((r, c, k, ig) for (r, c), (k, ig) in new_crate_map.items())
        )
        new_state: State = (
            player,
            POKE_LUCARIO,
            new_crates,
            self._canonical_overrides(overrides),
            energized_e,
            puddles_tup,
            squad_tup,
            tuple(pp_list_sk) if pp_list_sk is not None else (),
            next_parity,
        )
        return new_state, {
            "cost": 1,
            "push": True,
            "skill": True,
            "skill_poke": POKE_LUCARIO,
            "passive_poke": None,
            "reactions": frozenset(reactions),
        }

    def _skill_mew(
        self,
        player: Pos,
        dr: int,
        dc: int,
        crates_tup: Tuple[Crate, ...],
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        energized_e: int,
        puddles_tup: Tuple[Pos, ...],
        squad_map: Dict[str, Pos],
        parked_pos_to_pid: Dict[Pos, str],
        parked_positions: Set[Pos],
        electric_open: bool,
        reactions: Set[str],
        pp_list_sk: Optional[List[int]],
        phase_parity: int,
        next_parity: int,
    ) -> Optional[Tuple[State, Dict[str, object]]]:
        """Mew ("0151") — 念力互换: dist 1..4 psychic ray swaps Mew with first crate or parked teammate."""
        crate_positions = set(crate_map.keys())
        fire_open = self._is_fire_open(overrides)
        p_open = self._is_pressure_open(player, crate_positions, parked_positions)

        target_pos: Optional[Pos] = None
        target_is_teammate = False
        target_pid = ""

        for dist in range(1, 5):
            pos = (player[0] + dr * dist, player[1] + dc * dist)
            if not self._in_bounds(pos[0], pos[1]):
                break
            t = self._eff_tile(pos, overrides)
            if t in (" ", "#", "T", "E", "a", "A"):
                break
            if t == "C" and not electric_open:
                break
            if t == "R" and not fire_open:
                break
            if t == "D" and not p_open:
                break
            if self._is_phase_gate_closed(t, phase_parity):
                break
            if pos in crate_map:
                target_pos = pos
                break
            if pos in parked_pos_to_pid:
                target_pos = pos
                target_is_teammate = True
                target_pid = parked_pos_to_pid[pos]
                break

        if target_pos is None:
            return None

        if target_is_teammate:
            other_parked = parked_positions - {target_pos}
            if not self._can_player_enter(
                target_pos,
                POKE_MEW,
                crate_positions,
                overrides,
                p_open,
                electric_open,
                fire_open,
                other_parked,
                phase_parity,
            ):
                return None
            if not self._can_player_enter(
                player,
                target_pid,
                crate_positions,
                overrides,
                p_open,
                electric_open,
                fire_open,
                other_parked,
                phase_parity,
            ):
                return None

            if (
                self._eff_tile(target_pos, overrides) in ("(", ")")
                or self._eff_tile(player, overrides) in ("(", ")")
            ):
                reactions.add("phase_gate_sync")
            if self._eff_tile(target_pos, overrides) == "o":
                self._set_tile(target_pos, ".", overrides)
                if pp_list_sk is not None:
                    pp_list_sk[self.poke_to_idx[POKE_MEW]] += 1
                reactions.add("berry_pp_refill")
            if self._eff_tile(player, overrides) == "o":
                self._set_tile(player, ".", overrides)
                if pp_list_sk is not None:
                    pp_list_sk[self.poke_to_idx[target_pid]] += 1
                reactions.add("berry_pp_refill")

            squad_map[POKE_MEW] = target_pos
            squad_map[target_pid] = player
            reactions.add("mew_telekinetic_swap")

            new_state: State = (
                target_pos,
                POKE_MEW,
                crates_tup,
                self._canonical_overrides(overrides),
                energized_e,
                puddles_tup,
                self._canonical_squad(squad_map),
                tuple(pp_list_sk) if pp_list_sk is not None else (),
                next_parity,
            )
            return new_state, {
                "cost": 1,
                "push": False,
                "skill": True,
                "skill_poke": POKE_MEW,
                "passive_poke": None,
                "reactions": frozenset(reactions),
            }

        # Target is a crate
        ckind, cignited = crate_map[target_pos]
        other_crate_map = dict(crate_map)
        del other_crate_map[target_pos]
        other_positions = set(other_crate_map.keys())

        if not self._can_player_enter(
            target_pos,
            POKE_MEW,
            other_positions,
            overrides,
            p_open,
            electric_open,
            fire_open,
            parked_positions,
            phase_parity,
        ):
            return None

        mew_t = self._eff_tile(player, overrides)
        if mew_t in ("W", "L"):
            return None
        if not self._can_crate_enter(
            player,
            ckind,
            other_positions,
            overrides,
            p_open,
            electric_open,
            fire_open,
            None,
            parked_positions,
            phase_parity,
        ):
            return None

        if self._eff_tile(target_pos, overrides) in ("(", ")") or mew_t in ("(", ")"):
            reactions.add("phase_gate_sync")
        if (
            (self._eff_tile(target_pos, overrides) == "D" or mew_t == "D")
            and self._has_parked_on_plate(parked_positions)
        ):
            reactions.add("teammate_plate")

        # Instantaneous swap: neither cell becomes empty so '~' does NOT crack
        other_crate_map[player] = (ckind, cignited)
        if ckind == CRATE_WOOD and cignited:
            self._trigger_mobile_torch(player, overrides, reactions)

        if self._eff_tile(target_pos, overrides) == "o":
            self._set_tile(target_pos, ".", overrides)
            if pp_list_sk is not None:
                pp_list_sk[self.poke_to_idx[POKE_MEW]] += 1
            reactions.add("berry_pp_refill")

        if self.is_squad_mode:
            squad_map[POKE_MEW] = target_pos
        reactions.add("mew_telekinetic_swap")

        new_crates = tuple(
            sorted((r, c, k, ig) for (r, c), (k, ig) in other_crate_map.items())
        )
        new_state = (
            target_pos,
            POKE_MEW,
            new_crates,
            self._canonical_overrides(overrides),
            energized_e,
            puddles_tup,
            self._canonical_squad(squad_map),
            tuple(pp_list_sk) if pp_list_sk is not None else (),
            next_parity,
        )
        return new_state, {
            "cost": 1,
            "push": False,
            "skill": True,
            "skill_poke": POKE_MEW,
            "passive_poke": None,
            "reactions": frozenset(reactions),
        }

    def _skill_glaceon(
        self,
        player: Pos,
        dr: int,
        dc: int,
        crate_map: Dict[Pos, Tuple[str, bool]],
        overrides: Dict[Pos, str],
        energized_e: int,
        puddles_tup: Tuple[Pos, ...],
        squad_tup: Tuple[Tuple[str, Pos], ...],
        parked_positions: Set[Pos],
        electric_open: bool,
        reactions: Set[str],
        pp_list_sk: Optional[List[int]],
        phase_parity: int,
        next_parity: int,
    ) -> Optional[Tuple[State, Dict[str, object]]]:
        """Glaceon ("0471") — 急冻光线: dist 3 / Prism dist 3 ice beam."""
        visited_prisms_g: Set[Pos] = set()
        puddles_list = list(puddles_tup)
        changed = self._apply_ice_beam(
            player,
            dr,
            dc,
            3,
            visited_prisms_g,
            player,
            crate_map,
            overrides,
            puddles_list,
            electric_open,
            reactions,
            parked_positions=parked_positions,
            phase_parity=phase_parity,
        )
        if not changed:
            return None
        new_crates = tuple(
            sorted((r, c, k, ig) for (r, c), (k, ig) in crate_map.items())
        )
        new_state: State = (
            player,
            POKE_GLACEON,
            new_crates,
            self._canonical_overrides(overrides),
            energized_e,
            tuple(puddles_list),
            squad_tup,
            tuple(pp_list_sk) if pp_list_sk is not None else (),
            next_parity,
        )
        return new_state, {
            "cost": 1,
            "push": False,
            "skill": True,
            "skill_poke": POKE_GLACEON,
            "passive_poke": None,
            "reactions": frozenset(reactions),
        }

    # -----------------------------------------------------------------------
    # Goal & Lossless Pruning Checks
    # -----------------------------------------------------------------------

    def is_solved(self, state: State) -> bool:
        """ALL 'G' tiles must hold ANY crate — Wood, Metal, Ice, or Prism."""
        crates = state[2]
        if len(crates) < self.num_goals:
            return False
        crate_positions = {(r, c) for r, c, _, _ in crates}
        return self.goals_frozen.issubset(crate_positions)

    def is_unwinnable_prunable(self, state: State) -> bool:
        """
        100% mathematically sound pruning:
          1. Fewer remaining crates than goals -> impossible to fill all goals.
          2. When remaining crates == num_goals (every single crate must reach a goal):
             - If Mew is in party, Mew can telekinetically swap a crate out of any corner,
               so corner-deadlock pruning is disabled.
             - Otherwise:
               * A Metal crate in a permanent '#'-wall '.' corner can NEVER leave.
               * If Bulbasaur is not in party, ANY crate in a permanent '#'-wall '.' corner can NEVER leave.
        """
        crates = state[2]
        if len(crates) < self.num_goals:
            return True
        if len(crates) == self.num_goals and self.perm_dead_corners:
            if POKE_MEW in self.party_set:
                return False
            has_bulba = POKE_BULBASAUR in self.party_set
            for r, c, kind, _ in crates:
                if (r, c) in self.perm_dead_corners:
                    if kind == CRATE_METAL or not has_bulba:
                        return True
        return False

    # -----------------------------------------------------------------------
    # Main Step Transition
    # -----------------------------------------------------------------------

    def apply_action(
        self,
        state: State,
        action: str,
    ) -> Optional[Tuple[State, Dict[str, object]]]:
        """
        Execute one action token:
          - "P:<id>" : switch active Pokémon (cost 0; does NOT flip phase_parity)
          - "U"/"D"/"L"/"R" : move/push/ledge-hop (cost 1; flips phase_parity if phase gates exist)
          - "SU"/"SD"/"SL"/"SR" : cast active Pokémon's skill facing dir (cost 1; consumes 1 PP if PP enabled)
        Returns (new_state, events_dict) or None if invalid/blocked.
        """
        (
            player,
            poke,
            crates_tup,
            overrides_tup,
            energized_e,
            puddles_tup,
            squad_tup,
            pp_tup,
            phase_parity,
        ) = state

        if self.is_squad_mode:
            squad_map: Dict[str, Pos] = dict(squad_tup)
            parked_pos_to_pid: Dict[Pos, str] = {
                pos: pid for pid, pos in squad_tup if pid != poke
            }
            parked_positions: Set[Pos] = set(parked_pos_to_pid.keys())
        else:
            squad_map = {}
            parked_pos_to_pid = {}
            parked_positions = set()

        # -----------------------------------------------------------------
        # 1. POKÉMON SWITCH ("P:<id>", cost = 0)
        # -----------------------------------------------------------------
        if action.startswith("P:"):
            target_poke = action[2:]
            if target_poke not in self.party_set or target_poke == poke:
                return None
            if not self.is_squad_mode:
                overrides = dict(overrides_tup)
                if poke == POKE_SQUIRTLE and self._eff_tile(player, overrides) == "W":
                    return None
                new_active_pos = player
            else:
                new_active_pos = squad_map[target_poke]

            new_state: State = (
                new_active_pos,
                target_poke,
                crates_tup,
                overrides_tup,
                energized_e,
                puddles_tup,
                squad_tup,
                pp_tup,
                phase_parity,
            )
            return new_state, {
                "cost": 0,
                "push": False,
                "skill": False,
                "skill_poke": None,
                "passive_poke": None,
                "reactions": frozenset(),
            }

        overrides: Dict[Pos, str] = dict(overrides_tup)
        crate_map: Dict[Pos, Tuple[str, bool]] = {
            (r, c): (kind, ignited) for r, c, kind, ignited in crates_tup
        }
        electric_open = self._is_electric_open(energized_e)
        reactions: Set[str] = set()
        next_parity = (phase_parity ^ 1) if self.has_phase_gates else 0

        # -----------------------------------------------------------------
        # 2. MOVE / PUSH / LEDGE HOP ("U", "D", "L", "R", cost = 1)
        # -----------------------------------------------------------------
        if action in DIR_MAP:
            dr, dc = DIR_MAP[action]
            nxt = (player[0] + dr, player[1] + dc)
            if not self._in_bounds(nxt[0], nxt[1]):
                return None

            pp_list_mv: Optional[List[int]] = list(pp_tup) if self.has_pp else None

            # Push crate?
            if nxt in crate_map:
                ckind, cignited = crate_map[nxt]
                if ckind == CRATE_METAL and poke != POKE_MACHOP:
                    return None

                other_crate_map = dict(crate_map)
                del other_crate_map[nxt]
                other_positions = set(other_crate_map.keys())
                p_open = self._is_pressure_open(nxt, other_positions, parked_positions)
                fire_open = self._is_fire_open(overrides)

                b_next = (nxt[0] + dr, nxt[1] + dc)
                if not self._can_crate_enter(
                    b_next,
                    ckind,
                    other_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    None,
                    parked_positions,
                    phase_parity,
                ):
                    return None

                was_on_water = self._eff_tile(player, overrides) == "W"
                self._crack_if_thin_ice(player, overrides, reactions)

                final_crate, _, _, _ = self._resolve_crate_motion(
                    b_next,
                    ckind,
                    cignited,
                    dr,
                    dc,
                    nxt,
                    other_crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    allow_ice_slide=True,
                    parked_positions=parked_positions,
                    phase_parity=phase_parity,
                )

                new_crate_map = dict(other_crate_map)
                if final_crate is not None:
                    new_crate_map[(final_crate[0], final_crate[1])] = (
                        final_crate[2],
                        final_crate[3],
                    )

                p_final, _, _, _, p_surf = self._resolve_player_motion(
                    nxt,
                    poke,
                    dr,
                    dc,
                    new_crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    other_squad_positions=parked_positions,
                    phase_parity=phase_parity,
                    pp_list=pp_list_mv,
                    allow_ice_slide=True,
                    is_active=True,
                )

                if ckind == CRATE_METAL:
                    reactions.add("machop_heavy_push")
                if was_on_water:
                    reactions.add("squirtle_surf")

                passive_poke = None
                if ckind == CRATE_METAL:
                    passive_poke = POKE_MACHOP
                elif p_surf or was_on_water:
                    passive_poke = POKE_SQUIRTLE

                if self.is_squad_mode:
                    squad_map[poke] = p_final

                new_crates = tuple(
                    sorted((r, c, k, ig) for (r, c), (k, ig) in new_crate_map.items())
                )
                new_state = (
                    p_final,
                    poke,
                    new_crates,
                    self._canonical_overrides(overrides),
                    energized_e,
                    puddles_tup,
                    self._canonical_squad(squad_map),
                    tuple(pp_list_mv) if pp_list_mv is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": True,
                    "skill": False,
                    "skill_poke": None,
                    "passive_poke": passive_poke,
                    "reactions": frozenset(reactions),
                }

            # One-way Jump Ledge Hop? ('d', 'u', 'l', 'r')
            nxt_tile = self._eff_tile(nxt, overrides)
            if nxt not in parked_positions and nxt_tile in LEDGE_DIRS:
                if (dr, dc) != LEDGE_DIRS[nxt_tile]:
                    return None
                land = (player[0] + dr * 2, player[1] + dc * 2)
                if not self._in_bounds(land[0], land[1]):
                    return None
                crate_positions = set(crate_map.keys())
                p_open = self._is_pressure_open(land, crate_positions, parked_positions)
                fire_open = self._is_fire_open(overrides)
                if not self._can_player_enter(
                    land,
                    poke,
                    crate_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    parked_positions,
                    phase_parity,
                ):
                    return None

                self._crack_if_thin_ice(player, overrides, reactions)
                reactions.add("ledge_hop")

                p_final, _, _, _, p_surf = self._resolve_player_motion(
                    land,
                    poke,
                    dr,
                    dc,
                    crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    other_squad_positions=parked_positions,
                    phase_parity=phase_parity,
                    pp_list=pp_list_mv,
                    allow_ice_slide=True,
                    is_active=True,
                )

                if self.is_squad_mode:
                    squad_map[poke] = p_final

                new_state = (
                    p_final,
                    poke,
                    crates_tup,
                    self._canonical_overrides(overrides),
                    energized_e,
                    puddles_tup,
                    self._canonical_squad(squad_map),
                    tuple(pp_list_mv) if pp_list_mv is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": False,
                    "skill": False,
                    "skill_poke": None,
                    "passive_poke": POKE_SQUIRTLE if p_surf else None,
                    "reactions": frozenset(reactions),
                }

            # Walk
            crate_positions = set(crate_map.keys())
            p_open = self._is_pressure_open(nxt, crate_positions, parked_positions)
            fire_open = self._is_fire_open(overrides)
            if not self._can_player_enter(
                nxt,
                poke,
                crate_positions,
                overrides,
                p_open,
                electric_open,
                fire_open,
                parked_positions,
                phase_parity,
            ):
                return None

            self._crack_if_thin_ice(player, overrides, reactions)

            p_final, _, _, _, p_surf = self._resolve_player_motion(
                nxt,
                poke,
                dr,
                dc,
                crate_map,
                overrides,
                electric_open,
                reactions,
                other_squad_positions=parked_positions,
                phase_parity=phase_parity,
                pp_list=pp_list_mv,
                allow_ice_slide=True,
                is_active=True,
            )

            if self.is_squad_mode:
                squad_map[poke] = p_final

            new_state = (
                p_final,
                poke,
                crates_tup,
                self._canonical_overrides(overrides),
                energized_e,
                puddles_tup,
                self._canonical_squad(squad_map),
                tuple(pp_list_mv) if pp_list_mv is not None else (),
                next_parity,
            )
            return new_state, {
                "cost": 1,
                "push": False,
                "skill": False,
                "skill_poke": None,
                "passive_poke": POKE_SQUIRTLE if p_surf else None,
                "reactions": frozenset(reactions),
            }

        # -----------------------------------------------------------------
        # 3. SKILL CAST ("SU", "SD", "SL", "SR", cost = 1)
        # -----------------------------------------------------------------
        if len(action) == 2 and action[0] == "S" and action[1] in DIR_MAP:
            if self.has_pp:
                active_idx = self.poke_to_idx[poke]
                if pp_tup[active_idx] <= 0:
                    return None
                pp_list_sk: Optional[List[int]] = list(pp_tup)
                pp_list_sk[active_idx] -= 1
            else:
                pp_list_sk = None

            dr, dc = DIR_MAP[action[1]]

            # --- PIKACHU ("0025"): 十万伏特 ---
            if poke == POKE_PIKACHU:
                new_e = self._cast_pikachu_bolt(
                    player,
                    dr,
                    dc,
                    crate_map,
                    overrides,
                    energized_e,
                    reactions,
                    parked_positions=parked_positions,
                    phase_parity=phase_parity,
                )
                if new_e is None:
                    return None
                new_state = (
                    player,
                    poke,
                    crates_tup,
                    overrides_tup,
                    new_e,
                    puddles_tup,
                    squad_tup,
                    tuple(pp_list_sk) if pp_list_sk is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": False,
                    "skill": True,
                    "skill_poke": POKE_PIKACHU,
                    "passive_poke": None,
                    "reactions": frozenset(reactions),
                }

            # --- CHARMANDER ("0004"): 喷射火焰 ---
            if poke == POKE_CHARMANDER:
                visited_prisms: Set[Pos] = set()
                changed = self._apply_fire_beam(
                    player,
                    dr,
                    dc,
                    2,
                    visited_prisms,
                    player,
                    crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    parked_positions=parked_positions,
                    phase_parity=phase_parity,
                )
                if not changed:
                    return None
                new_crates = tuple(
                    sorted((r, c, k, ig) for (r, c), (k, ig) in crate_map.items())
                )
                new_state = (
                    player,
                    poke,
                    new_crates,
                    self._canonical_overrides(overrides),
                    energized_e,
                    puddles_tup,
                    squad_tup,
                    tuple(pp_list_sk) if pp_list_sk is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": False,
                    "skill": True,
                    "skill_poke": POKE_CHARMANDER,
                    "passive_poke": None,
                    "reactions": frozenset(reactions),
                }

            # --- BULBASAUR ("0001"): 藤鞭牵引 (Crates OR Parked Teammates) ---
            if poke == POKE_BULBASAUR:
                front = (player[0] + dr, player[1] + dc)
                d2 = (player[0] + dr * 2, player[1] + dc * 2)
                d3 = (player[0] + dr * 3, player[1] + dc * 3)
                if not self._in_bounds(front[0], front[1]) or not self._in_bounds(d2[0], d2[1]):
                    return None
                if front in crate_map or front in parked_positions:
                    return None

                fire_open = self._is_fire_open(overrides)
                ft = self._eff_tile(front, overrides)
                d2t = self._eff_tile(d2, overrides)

                target_pos: Optional[Pos] = None
                target_is_teammate = False
                target_pid = ""

                if d2 in crate_map:
                    if crate_map[d2][0] in LIGHT_CRATE_KINDS:
                        target_pos = d2
                    else:
                        return None
                elif d2 in parked_pos_to_pid:
                    target_pos = d2
                    target_is_teammate = True
                    target_pid = parked_pos_to_pid[d2]
                else:
                    if d2t in (" ", "#", "T", "L", "E", "a", "A") or d2t in LEDGE_DIRS:
                        return None
                    if d2t == "C" and not electric_open:
                        return None
                    if d2t == "R" and not fire_open:
                        return None
                    if self._is_phase_gate_closed(d2t, phase_parity):
                        return None
                    if not self._in_bounds(d3[0], d3[1]):
                        return None
                    if d3 in crate_map:
                        if crate_map[d3][0] in LIGHT_CRATE_KINDS:
                            target_pos = d3
                        else:
                            return None
                    elif d3 in parked_pos_to_pid:
                        target_pos = d3
                        target_is_teammate = True
                        target_pid = parked_pos_to_pid[d3]
                    else:
                        return None

                if target_is_teammate:
                    other_parked = parked_positions - {target_pos}
                    other_squad = other_parked | {player}
                    crate_positions = set(crate_map.keys())
                    p_open_mid = self._is_pressure_open(player, crate_positions, other_parked)
                    if target_pos == d3 and d2t == "D" and not p_open_mid:
                        return None
                    p_open_front = self._is_pressure_open(front, crate_positions, other_squad)
                    if not self._can_player_enter(
                        front,
                        target_pid,
                        crate_positions,
                        overrides,
                        p_open_front,
                        electric_open,
                        fire_open,
                        other_squad,
                        phase_parity,
                    ):
                        return None

                    if target_pos == d3 and d2t in ("(", ")"):
                        reactions.add("phase_gate_sync")
                    self._crack_if_thin_ice(target_pos, overrides, reactions)
                    reactions.add("vine_pull_teammate")

                    t_final, _, _, _, _ = self._resolve_player_motion(
                        front,
                        target_pid,
                        -dr,
                        -dc,
                        crate_map,
                        overrides,
                        electric_open,
                        reactions,
                        other_squad_positions=other_squad,
                        phase_parity=phase_parity,
                        pp_list=pp_list_sk,
                        allow_ice_slide=False,
                        is_active=False,
                    )
                    squad_map[target_pid] = t_final
                    new_state = (
                        player,
                        poke,
                        crates_tup,
                        self._canonical_overrides(overrides),
                        energized_e,
                        puddles_tup,
                        self._canonical_squad(squad_map),
                        tuple(pp_list_sk) if pp_list_sk is not None else (),
                        next_parity,
                    )
                    return new_state, {
                        "cost": 1,
                        "push": False,
                        "skill": True,
                        "skill_poke": POKE_BULBASAUR,
                        "passive_poke": None,
                        "reactions": frozenset(reactions),
                    }

                # Crate vine pull
                if ft in (" ", "#", "W", "T", "L", "E", "a", "A") or ft in LEDGE_DIRS:
                    return None
                if ft == "C" and not electric_open:
                    return None
                if ft == "R" and not fire_open:
                    return None
                if self._is_phase_gate_closed(ft, phase_parity):
                    return None

                other_crate_map = dict(crate_map)
                tkind, tignited = other_crate_map.pop(target_pos)
                other_positions = set(other_crate_map.keys())
                p_open = self._is_pressure_open(player, other_positions, parked_positions)
                if ft == "D" and not p_open:
                    return None
                if target_pos == d3 and d2t == "D" and not p_open:
                    return None

                if target_pos == d3 and d2t == "D" and self._has_parked_on_plate(parked_positions):
                    reactions.add("teammate_plate")
                if target_pos == d3 and d2t in ("(", ")"):
                    reactions.add("phase_gate_sync")

                self._crack_if_thin_ice(target_pos, overrides, reactions)
                reactions.add("vine_pull")
                final_crate, _, _, _ = self._resolve_crate_motion(
                    front,
                    tkind,
                    tignited,
                    -dr,
                    -dc,
                    player,
                    other_crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    allow_ice_slide=False,  # Held by vine on 'I'; resolves wind/warp/torch
                    parked_positions=parked_positions,
                    phase_parity=phase_parity,
                )
                new_crate_map = dict(other_crate_map)
                if final_crate is not None:
                    new_crate_map[(final_crate[0], final_crate[1])] = (
                        final_crate[2],
                        final_crate[3],
                    )
                new_crates = tuple(
                    sorted((r, c, k, ig) for (r, c), (k, ig) in new_crate_map.items())
                )
                new_state = (
                    player,
                    poke,
                    new_crates,
                    self._canonical_overrides(overrides),
                    energized_e,
                    puddles_tup,
                    squad_tup,
                    tuple(pp_list_sk) if pp_list_sk is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": False,
                    "skill": True,
                    "skill_poke": POKE_BULBASAUR,
                    "passive_poke": None,
                    "reactions": frozenset(reactions),
                }

            # --- SQUIRTLE ("0007"): 水枪 ---
            if poke == POKE_SQUIRTLE:
                visited_prisms_w: Set[Pos] = set()
                puddles_list = list(puddles_tup)
                changed = self._apply_water_beam(
                    player,
                    dr,
                    dc,
                    2,
                    visited_prisms_w,
                    player,
                    crate_map,
                    overrides,
                    puddles_list,
                    electric_open,
                    reactions,
                    parked_positions=parked_positions,
                    phase_parity=phase_parity,
                )
                if not changed:
                    return None
                new_crates = tuple(
                    sorted((r, c, k, ig) for (r, c), (k, ig) in crate_map.items())
                )
                new_state = (
                    player,
                    poke,
                    new_crates,
                    self._canonical_overrides(overrides),
                    energized_e,
                    tuple(puddles_list),
                    squad_tup,
                    tuple(pp_list_sk) if pp_list_sk is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": False,
                    "skill": True,
                    "skill_poke": POKE_SQUIRTLE,
                    "passive_poke": None,
                    "reactions": frozenset(reactions),
                }

            # --- EEVEE ("0133"): 电光一闪 ---
            if poke == POKE_EEVEE:
                mid = (player[0] + dr, player[1] + dc)
                land = (player[0] + dr * 2, player[1] + dc * 2)
                if not self._in_bounds(mid[0], mid[1]) or not self._in_bounds(land[0], land[1]):
                    return None
                mid_t = self._eff_tile(mid, overrides)
                over_teammate = mid in parked_positions
                over_classic = (mid in crate_map) or (mid_t in ("W", "L"))
                if not (over_teammate or over_classic):
                    return None

                crate_positions = set(crate_map.keys())
                p_open = self._is_pressure_open(land, crate_positions, parked_positions)
                fire_open = self._is_fire_open(overrides)
                if not self._can_player_enter(
                    land,
                    POKE_EEVEE,
                    crate_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    parked_positions,
                    phase_parity,
                ):
                    return None

                self._crack_if_thin_ice(player, overrides, reactions)
                reactions.add("eevee_vault_teammate" if over_teammate else "eevee_vault")
                p_final, _, _, _, _ = self._resolve_player_motion(
                    land,
                    POKE_EEVEE,
                    dr,
                    dc,
                    crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    other_squad_positions=parked_positions,
                    phase_parity=phase_parity,
                    pp_list=pp_list_sk,
                    allow_ice_slide=True,
                    is_active=True,
                )
                if self.is_squad_mode:
                    squad_map[POKE_EEVEE] = p_final
                new_state = (
                    p_final,
                    poke,
                    crates_tup,
                    self._canonical_overrides(overrides),
                    energized_e,
                    puddles_tup,
                    self._canonical_squad(squad_map),
                    tuple(pp_list_sk) if pp_list_sk is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": False,
                    "skill": True,
                    "skill_poke": POKE_EEVEE,
                    "passive_poke": None,
                    "reactions": frozenset(reactions),
                }

            # --- MACHOP ("0066"): 怪力双推 (Double Shove / Power Launch) ---
            if poke == POKE_MACHOP:
                p1 = (player[0] + dr, player[1] + dc)
                p2 = (player[0] + dr * 2, player[1] + dc * 2)
                p3 = (player[0] + dr * 3, player[1] + dc * 3)
                if p1 not in crate_map:
                    return None
                if not self._in_bounds(p2[0], p2[1]) or not self._in_bounds(p3[0], p3[1]):
                    return None

                c1_kind, c1_ignited = crate_map[p1]
                fire_open = self._is_fire_open(overrides)

                # Case A: Double Shove (p1 and p2 both hold crates)
                if p2 in crate_map:
                    c2_kind, c2_ignited = crate_map[p2]
                    rest_map = dict(crate_map)
                    del rest_map[p1]
                    del rest_map[p2]
                    rest_positions = set(rest_map.keys())
                    p_open = self._is_pressure_open(p1, rest_positions | {p2}, parked_positions)

                    if not self._can_crate_enter(
                        p2,
                        c1_kind,
                        rest_positions,
                        overrides,
                        p_open,
                        electric_open,
                        fire_open,
                        None,
                        parked_positions,
                        phase_parity,
                    ):
                        return None
                    if not self._can_crate_enter(
                        p3,
                        c2_kind,
                        rest_positions | {p2},
                        overrides,
                        p_open,
                        electric_open,
                        fire_open,
                        None,
                        parked_positions,
                        phase_parity,
                    ):
                        return None

                    self._crack_if_thin_ice(player, overrides, reactions)
                    reactions.add("machop_double_shove")
                    # Resolve front crate c2 entering p3
                    temp_other_for_c2 = dict(rest_map)
                    temp_other_for_c2[p2] = (c1_kind, c1_ignited)
                    c2_final, _, _, _ = self._resolve_crate_motion(
                        p3,
                        c2_kind,
                        c2_ignited,
                        dr,
                        dc,
                        p1,
                        temp_other_for_c2,
                        overrides,
                        electric_open,
                        reactions,
                        allow_ice_slide=True,
                        parked_positions=parked_positions,
                        phase_parity=phase_parity,
                    )

                    # Resolve back crate c1 entering p2
                    other_for_c1 = dict(rest_map)
                    if c2_final is not None:
                        other_for_c1[(c2_final[0], c2_final[1])] = (c2_final[2], c2_final[3])

                    c1_final, _, _, _ = self._resolve_crate_motion(
                        p2,
                        c1_kind,
                        c1_ignited,
                        dr,
                        dc,
                        p1,
                        other_for_c1,
                        overrides,
                        electric_open,
                        reactions,
                        allow_ice_slide=True,
                        parked_positions=parked_positions,
                        phase_parity=phase_parity,
                    )

                    new_crate_map = dict(other_for_c1)
                    if c1_final is not None:
                        new_crate_map[(c1_final[0], c1_final[1])] = (c1_final[2], c1_final[3])

                    p_final, _, _, _, _ = self._resolve_player_motion(
                        p1,
                        POKE_MACHOP,
                        dr,
                        dc,
                        new_crate_map,
                        overrides,
                        electric_open,
                        reactions,
                        other_squad_positions=parked_positions,
                        phase_parity=phase_parity,
                        pp_list=pp_list_sk,
                        allow_ice_slide=True,
                        is_active=True,
                    )

                    if self.is_squad_mode:
                        squad_map[POKE_MACHOP] = p_final

                    new_crates = tuple(
                        sorted((r, c, k, ig) for (r, c), (k, ig) in new_crate_map.items())
                    )
                    new_state = (
                        p_final,
                        poke,
                        new_crates,
                        self._canonical_overrides(overrides),
                        energized_e,
                        puddles_tup,
                        self._canonical_squad(squad_map),
                        tuple(pp_list_sk) if pp_list_sk is not None else (),
                        next_parity,
                    )
                    return new_state, {
                        "cost": 1,
                        "push": True,
                        "skill": True,
                        "skill_poke": POKE_MACHOP,
                        "passive_poke": None,
                        "reactions": frozenset(reactions),
                    }

                # Case B: Power Launch 1 crate forward 2 tiles cleanly over unobstructed p2
                if p2 in parked_positions:
                    return None
                other_map = dict(crate_map)
                del other_map[p1]
                other_positions = set(other_map.keys())
                p_open = self._is_pressure_open(p1, other_positions, parked_positions)

                t2 = self._eff_tile(p2, overrides)
                if t2 in (" ", "#", "W", "T", "L", "E", "a", "A", "1", "2", "3", "4") or t2 in LEDGE_DIRS:
                    return None
                if t2 == "C" and not electric_open:
                    return None
                if t2 == "R" and not fire_open:
                    return None
                if t2 == "D" and not p_open:
                    return None
                if self._is_phase_gate_closed(t2, phase_parity):
                    return None

                if not self._can_crate_enter(
                    p3,
                    c1_kind,
                    other_positions,
                    overrides,
                    p_open,
                    electric_open,
                    fire_open,
                    None,
                    parked_positions,
                    phase_parity,
                ):
                    return None

                if t2 == "D" and self._has_parked_on_plate(parked_positions):
                    reactions.add("teammate_plate")
                if t2 in ("(", ")"):
                    reactions.add("phase_gate_sync")

                self._crack_if_thin_ice(player, overrides, reactions)
                reactions.add("machop_power_launch")
                c1_final, _, _, _ = self._resolve_crate_motion(
                    p3,
                    c1_kind,
                    c1_ignited,
                    dr,
                    dc,
                    p1,
                    other_map,
                    overrides,
                    electric_open,
                    reactions,
                    allow_ice_slide=True,
                    parked_positions=parked_positions,
                    phase_parity=phase_parity,
                )

                new_crate_map = dict(other_map)
                if c1_final is not None:
                    new_crate_map[(c1_final[0], c1_final[1])] = (c1_final[2], c1_final[3])

                p_final, _, _, _, _ = self._resolve_player_motion(
                    p1,
                    POKE_MACHOP,
                    dr,
                    dc,
                    new_crate_map,
                    overrides,
                    electric_open,
                    reactions,
                    other_squad_positions=parked_positions,
                    phase_parity=phase_parity,
                    pp_list=pp_list_sk,
                    allow_ice_slide=True,
                    is_active=True,
                )

                if self.is_squad_mode:
                    squad_map[POKE_MACHOP] = p_final

                new_crates = tuple(
                    sorted((r, c, k, ig) for (r, c), (k, ig) in new_crate_map.items())
                )
                new_state = (
                    p_final,
                    poke,
                    new_crates,
                    self._canonical_overrides(overrides),
                    energized_e,
                    puddles_tup,
                    self._canonical_squad(squad_map),
                    tuple(pp_list_sk) if pp_list_sk is not None else (),
                    next_parity,
                )
                return new_state, {
                    "cost": 1,
                    "push": True,
                    "skill": True,
                    "skill_poke": POKE_MACHOP,
                    "passive_poke": None,
                    "reactions": frozenset(reactions),
                }

            # --- GENGAR ("0094"): 暗影穿行 ---
            if poke == POKE_GENGAR:
                return self._skill_gengar(
                    player,
                    dr,
                    dc,
                    crates_tup,
                    crate_map,
                    overrides,
                    energized_e,
                    puddles_tup,
                    squad_map,
                    parked_positions,
                    electric_open,
                    reactions,
                    pp_list_sk,
                    phase_parity,
                    next_parity,
                )

            # --- LUCARIO ("0448"): 波导弹 ---
            if poke == POKE_LUCARIO:
                return self._skill_lucario(
                    player,
                    dr,
                    dc,
                    crate_map,
                    overrides,
                    energized_e,
                    puddles_tup,
                    squad_tup,
                    parked_positions,
                    electric_open,
                    reactions,
                    pp_list_sk,
                    phase_parity,
                    next_parity,
                )

            # --- MEW ("0151"): 念力互换 ---
            if poke == POKE_MEW:
                return self._skill_mew(
                    player,
                    dr,
                    dc,
                    crates_tup,
                    crate_map,
                    overrides,
                    energized_e,
                    puddles_tup,
                    squad_map,
                    parked_pos_to_pid,
                    parked_positions,
                    electric_open,
                    reactions,
                    pp_list_sk,
                    phase_parity,
                    next_parity,
                )

            # --- GLACEON ("0471"): 急冻光线 ---
            if poke == POKE_GLACEON:
                return self._skill_glaceon(
                    player,
                    dr,
                    dc,
                    crate_map,
                    overrides,
                    energized_e,
                    puddles_tup,
                    squad_tup,
                    parked_positions,
                    electric_open,
                    reactions,
                    pp_list_sk,
                    phase_parity,
                    next_parity,
                )

        return None


# ---------------------------------------------------------------------------
# Replay & Metrics Verification
# ---------------------------------------------------------------------------


def replay_and_verify(
    grid_rows: List[str],
    party: List[str],
    solution: List[str],
    spawns: Optional[Dict[str, Sequence[int]]] = None,
    skill_pp: Optional[Dict[str, int]] = None,
) -> Dict[str, object]:
    """Independently replays `solution` from start_state on a fresh ChemistryModel."""
    model = ChemistryModel(grid_rows, party, spawns=spawns, skill_pp=skill_pp)
    state = model.start_state
    steps = 0
    pushes = 0
    skill_casts = 0
    reactions_triggered: Set[str] = set(model.initial_reactions)
    pokemon_used_set: Set[str] = set()

    for idx, act in enumerate(solution):
        res = model.apply_action(state, act)
        if res is None:
            raise AssertionError(f"Illegal action #{idx + 1} ('{act}') at state={state}")
        prev_poke = state[1]
        state, ev = res
        cost = int(ev["cost"])
        steps += cost
        if ev["push"]:
            pushes += 1
        if ev["skill"]:
            skill_casts += 1
            if ev["skill_poke"]:
                pokemon_used_set.add(str(ev["skill_poke"]))
        if ev["passive_poke"]:
            pokemon_used_set.add(str(ev["passive_poke"]))
        if cost > 0 and not ev["skill"] and ev["push"]:
            # Pushing a non-metal crate still uses the active pokemon if no specialized pokemon was recorded
            pokemon_used_set.add(prev_poke)
        if model.is_squad_mode and cost > 0:
            pokemon_used_set.add(prev_poke)
        reactions_triggered.update(ev["reactions"])  # type: ignore

    if not model.is_solved(state):
        raise AssertionError(
            f"Replay finished without solving! goals={sorted(model.goals)}, "
            f"crates={state[2]}"
        )

    pokemon_used = [pid for pid in party if pid in pokemon_used_set]
    return {
        "solved": True,
        "steps": steps,
        "pushes": pushes,
        "skill_casts": skill_casts,
        "reactions_triggered": sorted(reactions_triggered),
        "pokemon_used": pokemon_used,
    }


def compute_par_steps(opt_steps: int) -> int:
    """Fair 3-star par: optimal + small fair margin (~15%, clamped to [2, 8])."""
    margin = max(2, min(8, round(opt_steps * 0.15)))
    return opt_steps + margin


# ---------------------------------------------------------------------------
# Fast 0-1 BFS Solver & Multi-Solution Analyzer
# ---------------------------------------------------------------------------


def _heuristic_score(model: ChemistryModel, state: State) -> int:
    """
    Fast guiding heuristic for Best-First A* fallback when uninformed 0-1 BFS
    encounters high branching (e.g., 6-Pokémon parties with Squirtle puddles).
    """
    player, _, crates, overrides_tup, energized_e, puddles, squad_tup, _, _ = state
    crate_positions = [(r, c) for r, c, _, _ in crates]
    crate_pos_set = set(crate_positions)
    unfilled_goals = [g for g in model.goals if g not in crate_pos_set]

    score = len(unfilled_goals) * 5

    # Sum min Manhattan distance from each unfilled goal to nearest off-goal crate
    free_crates = [p for p in crate_positions if p not in model.goals_frozen]
    if free_crates:
        for gr, gc in unfilled_goals:
            best = 999
            for cr, cc in free_crates:
                d = abs(gr - cr) + abs(gc - cc)
                if d < best:
                    best = d
            score += best
        # Guide player (or closest squad member) toward nearest free crate
        if squad_tup:
            p_best = min(
                abs(pr - cr) + abs(pc - cc)
                for _, (pr, pc) in squad_tup
                for cr, cc in free_crates
            )
        else:
            pr, pc = player
            p_best = min(abs(pr - cr) + abs(pc - cc) for cr, cc in free_crates)
        score += p_best // 2

    # Unenergized electric coils
    if model.all_coils_mask and energized_e != model.all_coils_mask:
        rem_coils = bin(model.all_coils_mask & ~energized_e).count("1")
        score += rem_coils * 4

    # Unlit braziers
    if model.initial_braziers_tuple:
        ov = dict(overrides_tup)
        rem_braziers = sum(
            1 for bp in model.initial_braziers_tuple if model._eff_tile(bp, ov) != "A"
        )
        score += rem_braziers * 4

    # Mild tie-breaker discouraging unnecessary Squirtle puddle spam
    score += len(puddles)
    return score


def _solve_astar_fallback(
    model: ChemistryModel,
    grid_rows: List[str],
    party: List[str],
    max_states: int,
    forbid_poke: FrozenSet[str],
    forbid_react: FrozenSet[str],
    weight: int = 2,
    spawns: Optional[Dict[str, Sequence[int]]] = None,
    skill_pp: Optional[Dict[str, int]] = None,
) -> Dict[str, object]:
    """Weighted A* fallback for high-branching 6-Pokémon / Squirtle-puddle levels."""
    start = model.start_state
    dist: Dict[State, int] = {start: 0}
    parent: Dict[State, Tuple[Optional[State], str]] = {start: (None, "")}

    move_and_skill = ("U", "D", "L", "R", "SU", "SD", "SL", "SR")
    allowed_party = tuple(pid for pid in model.party if pid not in forbid_poke)
    has_switch = len(model.party) > 1 and len(allowed_party) > 0

    counter = 0
    h0 = _heuristic_score(model, start)
    pq: List[Tuple[int, int, int, State]] = [(weight * h0, 0, counter, start)]

    while pq:
        _, steps, _, state = heapq.heappop(pq)
        if steps > dist[state]:
            continue

        if model.is_solved(state):
            actions: List[str] = []
            cur: Optional[State] = state
            while cur is not None:
                par, act = parent[cur]
                if act:
                    actions.append(act)
                cur = par
            actions.reverse()
            stats = replay_and_verify(
                grid_rows, party, actions, spawns=spawns, skill_pp=skill_pp
            )
            return {
                "solved": True,
                "steps": stats["steps"],
                "pushes": stats["pushes"],
                "skill_casts": stats["skill_casts"],
                "solution": actions,
                "reactions_triggered": stats["reactions_triggered"],
                "pokemon_used": stats["pokemon_used"],
                "explored_states": len(dist),
                "solver_mode": "astar",
            }

        cur_poke = state[1]

        if has_switch:
            prev_act = parent[state][1]
            if not prev_act.startswith("P:"):
                for pid in allowed_party:
                    if pid == cur_poke:
                        continue
                    act = f"P:{pid}"
                    res = model.apply_action(state, act)
                    if res is None:
                        continue
                    n_state, _ = res
                    if steps < dist.get(n_state, 10**9):
                        dist[n_state] = steps
                        parent[n_state] = (state, act)
                        counter += 1
                        h = _heuristic_score(model, n_state)
                        heapq.heappush(pq, (steps + weight * h, steps, counter, n_state))

        if cur_poke in forbid_poke:
            continue

        next_steps = steps + 1
        puddle_useless = (
            not model.has_phase_gates
            and POKE_GLACEON not in model.party_set
            and state[4] == model.all_coils_mask
            and len(state[2]) == model.num_goals
            and not any(k == CRATE_ICE for _, _, k, _ in state[2])
        )
        for act in move_and_skill:
            res = model.apply_action(state, act)
            if res is None:
                continue
            n_state, ev = res
            ev_reacts: FrozenSet[str] = ev["reactions"]  # type: ignore
            if puddle_useless and "squirtle_puddle" in ev_reacts:
                continue
            if forbid_react and (ev_reacts & forbid_react):
                continue
            if model.is_unwinnable_prunable(n_state):
                continue
            if next_steps < dist.get(n_state, 10**9):
                dist[n_state] = next_steps
                parent[n_state] = (state, act)
                counter += 1
                h = _heuristic_score(model, n_state)
                heapq.heappush(pq, (next_steps + weight * h, next_steps, counter, n_state))

        if len(dist) >= max_states:
            break

    return {
        "solved": False,
        "steps": 0,
        "pushes": 0,
        "skill_casts": 0,
        "solution": [],
        "reactions_triggered": [],
        "pokemon_used": [],
        "explored_states": len(dist),
        "solver_mode": "astar",
    }


def solve_level(
    grid_rows: List[str],
    party: List[str],
    max_states: int = 120_000,
    forbidden_pokemon: Optional[Iterable[str]] = None,
    forbidden_reactions: Optional[Iterable[str]] = None,
    exact_only: bool = False,
    spawns: Optional[Dict[str, Sequence[int]]] = None,
    skill_pp: Optional[Dict[str, int]] = None,
) -> Dict[str, object]:
    """
    Fast exact minimum-step 0-1 BFS solver (with automatic weighted A* fallback
    for high-branching multi-Pokémon + Squirtle-puddle levels unless exact_only=True):
      - Pokémon switch ("P:<id>") has cost 0 (pushed to deque left)
      - Move ("U/D/L/R") & Skill ("SU/SD/SL/SR") have cost 1 (pushed to deque right)
    Returns dict:
      {solved, steps, pushes, skill_casts, solution, reactions_triggered, pokemon_used, explored_states}
    """
    model = ChemistryModel(grid_rows, party, spawns=spawns, skill_pp=skill_pp)
    forbid_poke: FrozenSet[str] = frozenset(forbidden_pokemon or ())
    forbid_react: FrozenSet[str] = frozenset(forbidden_reactions or ())

    start = model.start_state
    if model.initial_reactions & forbid_react:
        return {
            "solved": False,
            "steps": 0,
            "pushes": 0,
            "skill_casts": 0,
            "solution": [],
            "reactions_triggered": [],
            "pokemon_used": [],
            "explored_states": 1,
        }

    if model.is_solved(start):
        return {
            "solved": True,
            "steps": 0,
            "pushes": 0,
            "skill_casts": 0,
            "solution": [],
            "reactions_triggered": sorted(model.initial_reactions),
            "pokemon_used": [],
            "explored_states": 1,
        }

    # Reserve part of budget for A* fallback if Squirtle can spray puddles (high branching)
    squirtle_active = POKE_SQUIRTLE in model.party_set and POKE_SQUIRTLE not in forbid_poke
    bfs_cap = max_states if exact_only else (
        max(15_000, max_states // 2) if squirtle_active else int(max_states * 0.75)
    )

    dist: Dict[State, int] = {start: 0}
    parent: Dict[State, Tuple[Optional[State], str]] = {start: (None, "")}
    dq: deque[Tuple[int, State]] = deque([(0, start)])

    move_and_skill = ("U", "D", "L", "R", "SU", "SD", "SL", "SR")
    allowed_party = tuple(pid for pid in model.party if pid not in forbid_poke)
    has_switch = len(model.party) > 1 and len(allowed_party) > 0
    exhausted = False

    while dq:
        steps, state = dq.popleft()
        if steps > dist[state]:
            continue

        if model.is_solved(state):
            actions: List[str] = []
            cur: Optional[State] = state
            while cur is not None:
                par, act = parent[cur]
                if act:
                    actions.append(act)
                cur = par
            actions.reverse()
            stats = replay_and_verify(
                grid_rows, party, actions, spawns=spawns, skill_pp=skill_pp
            )
            return {
                "solved": True,
                "steps": stats["steps"],
                "pushes": stats["pushes"],
                "skill_casts": stats["skill_casts"],
                "solution": actions,
                "reactions_triggered": stats["reactions_triggered"],
                "pokemon_used": stats["pokemon_used"],
                "explored_states": len(dist),
                "solver_mode": "bfs_01",
            }

        cur_poke = state[1]

        # 0-cost Pokémon switches (skip chaining two consecutive switches)
        if has_switch:
            prev_act = parent[state][1]
            if not prev_act.startswith("P:"):
                for pid in allowed_party:
                    if pid == cur_poke:
                        continue
                    act = f"P:{pid}"
                    res = model.apply_action(state, act)
                    if res is None:
                        continue
                    n_state, _ = res
                    if steps < dist.get(n_state, 10**9):
                        dist[n_state] = steps
                        parent[n_state] = (state, act)
                        dq.appendleft((steps, n_state))

        # If currently active Pokémon is forbidden, only allow switching away
        if cur_poke in forbid_poke:
            continue

        next_steps = steps + 1
        puddle_useless = (
            not model.has_phase_gates
            and POKE_GLACEON not in model.party_set
            and state[4] == model.all_coils_mask
            and len(state[2]) == model.num_goals
            and not any(k == CRATE_ICE for _, _, k, _ in state[2])
        )
        for act in move_and_skill:
            res = model.apply_action(state, act)
            if res is None:
                continue
            n_state, ev = res
            ev_reacts: FrozenSet[str] = ev["reactions"]  # type: ignore
            if puddle_useless and "squirtle_puddle" in ev_reacts:
                continue
            if forbid_react and (ev_reacts & forbid_react):
                continue
            if model.is_unwinnable_prunable(n_state):
                continue
            if next_steps < dist.get(n_state, 10**9):
                dist[n_state] = next_steps
                parent[n_state] = (state, act)
                dq.append((next_steps, n_state))

        if len(dist) >= bfs_cap:
            break
    else:
        exhausted = True

    # If the entire state space was exhausted without solving, level is genuinely unsolvable
    if exhausted or exact_only:
        return {
            "solved": False,
            "steps": 0,
            "pushes": 0,
            "skill_casts": 0,
            "solution": [],
            "reactions_triggered": [],
            "pokemon_used": [],
            "explored_states": len(dist),
            "solver_mode": "bfs_01",
        }

    # Otherwise, run fast weighted A* fallback on remaining budget
    rem_budget = max(20_000, max_states - len(dist))
    return _solve_astar_fallback(
        model,
        grid_rows,
        party,
        rem_budget,
        forbid_poke,
        forbid_react,
        weight=2,
        spawns=spawns,
        skill_pp=skill_pp,
    )


def find_multiple_approaches(
    grid_rows: List[str],
    party: List[str],
    max_states: int = 120_000,
    alt_max_states: int = 45_000,
    spawns: Optional[Dict[str, Sequence[int]]] = None,
    skill_pp: Optional[Dict[str, int]] = None,
) -> Dict[str, object]:
    """
    Runs baseline solver AND systematically bans individual & cumulative reactions / Pokémon
    to discover and verify genuinely distinct creative solutions!
    """
    base = solve_level(
        grid_rows, party, max_states=max_states, spawns=spawns, skill_pp=skill_pp
    )
    if not base["solved"]:
        return {
            "solved": False,
            "baseline": base,
            "approaches": [],
            "approach_count": 0,
            "is_multi_solution": False,
        }

    approaches: List[Dict[str, object]] = []
    seen_signatures: Set[Tuple[FrozenSet[str], FrozenSet[str]]] = set()

    def register(label: str, res: Dict[str, object]) -> bool:
        sig = (
            frozenset(res["reactions_triggered"]),  # type: ignore
            frozenset(res["pokemon_used"]),  # type: ignore
        )
        if sig in seen_signatures:
            return False
        seen_signatures.add(sig)
        approaches.append(
            {
                "label": label,
                "steps": res["steps"],
                "pushes": res["pushes"],
                "skill_casts": res["skill_casts"],
                "reactions_triggered": res["reactions_triggered"],
                "pokemon_used": res["pokemon_used"],
                "solution": res["solution"],
            }
        )
        return True

    register("baseline_optimal", base)

    # Probe 1: Ban each reaction triggered in baseline
    for react in base["reactions_triggered"]:  # type: ignore
        alt = solve_level(
            grid_rows,
            party,
            max_states=alt_max_states,
            forbidden_reactions={react},
            spawns=spawns,
            skill_pp=skill_pp,
        )
        if alt["solved"]:
            register(f"without_reaction:{react}", alt)

    # Probe 2: Ban each Pokémon used in baseline (when party has >1 Pokémon)
    if len(party) > 1:
        for pid in base["pokemon_used"]:  # type: ignore
            alt = solve_level(
                grid_rows,
                party,
                max_states=alt_max_states,
                forbidden_pokemon={pid},
                spawns=spawns,
                skill_pp=skill_pp,
            )
            if alt["solved"]:
                register(f"without_pokemon:{pid}", alt)

    # Probe 3: Cumulative reaction banning — iteratively ban signature reactions
    # from all previously found approaches to uncover 3rd, 4th, 5th creative routes!
    cumulative_ban: Set[str] = set()
    for _ in range(4):
        if len(approaches) >= 5:
            break
        # Pick one newly seen reaction from the most recent approach
        added = False
        for ap in reversed(approaches):
            for r in ap["reactions_triggered"]:  # type: ignore
                if r not in cumulative_ban:
                    cumulative_ban.add(r)
                    added = True
                    break
            if added:
                break
        if not added:
            break
        alt = solve_level(
            grid_rows,
            party,
            max_states=alt_max_states,
            forbidden_reactions=cumulative_ban,
            spawns=spawns,
            skill_pp=skill_pp,
        )
        if alt["solved"]:
            register(
                "without_reactions:" + "+".join(sorted(cumulative_ban)),
                alt,
            )
        else:
            break

    return {
        "solved": True,
        "baseline": base,
        "approaches": approaches,
        "approach_count": len(approaches),
        "is_multi_solution": len(approaches) >= 2,
    }


# ---------------------------------------------------------------------------
# Comprehensive Unit Tests (python chemistry_engine.py --test)
# ---------------------------------------------------------------------------


def run_unit_tests() -> Tuple[bool, List[str]]:
    """Verifies ALL 34 chemistry reactions, V3.0 Squad Co-op, PP, Ledges, Thin Ice, Phase Gates, and 10-Pokémon Roster."""
    tested_reactions: Set[str] = set()
    failures: List[str] = []

    def check(name: str, condition: bool, detail: str = "") -> None:
        if not condition:
            failures.append(f"[FAIL] {name}: {detail}")
        else:
            print(f"  [PASS] {name}")

    print("=== Pokémon Chemistry Engine v3.0 Unit Test Suite ===")

    # 1. Electric Water Circuit (W -> E -> C seals off G)
    g1 = [
        "#######",
        "#@WWE.#",
        "#####C#",
        "#.B..G#",
        "#######",
    ]
    # Put C sealing off G on col 4:
    g1 = [
        "#######",
        "#@WW#E#",
        "##..#W#",
        "#.B.CG#",
        "#######",
    ]
    # Wait: W at (1,2),(1,3) needs to connect to E! Put W at (1,2),(1,3),(1,4) and E at (1,5), C at (3,4) sealing G at (3,5)!
    g1 = [
        "########",
        "#@.WWWE#",
        "#..##.##",
        "#.B..CG#",
        "########",
    ]
    # Seal col 5 completely with '#' and 'C'!
    g1 = [
        "########",
        "#@WWWE##",
        "#....###",
        "#.B.C.G#",
        "########",
    ]
    # Check cols: col 4 is E(1,4), '.'(2,4), C(3,4) -> wait (2,4) isn't sealed! Seal col 4:
    g1 = [
        "########",
        "#@WW#E##",
        "#..WW###",
        "#.B.C.G#",
        "########",
    ]
    # Row 1: @(1,1), W(1,2), W(1,3), #(1,4), E(1,5)
    # Row 2: .(2,1), .(2,2), W(2,3), W(2,4), W(2,5) -> wait W(2,5) is below E(1,5)!
    g1 = [
        "########",
        "#@WW#E##",
        "#..WWW##",
        "#.##C###",
        "#.B..#.#",
        "########",
    ]
    # Cleanest sealed room: wall on col 5 except C at (3,5)!
    g1 = [
        "########",
        "#@.WW#E#",
        "#...WW##",
        "#.B..CG#",
        "#....#.#",
        "########",
    ]
    # Check W connectivity: (1,3)-(1,4)-(2,4)-(2,5) -> (2,5) is NOT adjacent to E(1,6), wait (1,5) is #, (2,6) is #.
    # Put E at (1,5) and W at (2,5)!
    g1 = [
        "########",
        "#@.WW#E#",
        "#...WW##",
        "#.B..CG#",
        "#....#.#",
        "########",
    ]
    g1 = [
        "########",
        "#@.WW#E#",
        "#...WWW#",
        "#.B.#C##",
        "#...#.G#",
        "########",
    ]
    # Cleanest: E at (1,6), W at (1,3),(1,4),(2,4),(2,5),(2,6) -> (2,6) is directly below E(1,6)!
    # And col 5 is wall except C at (3,5) so B(3,2) MUST pass through C(3,5) to reach G(3,6)!
    g1 = [
        "########",
        "#@.WW#E#",
        "#...WWW#",
        "#.B..CG#",
        "#....#.#",
        "########",
    ]
    # Wait: player at (1,1) walks down to (2,1)->(3,1), pushes B(3,2) right to (3,3)->(3,4)->C(3,5)->G(3,6)!
    # Can player bypass C(3,5)? Row 1 col 5 is '#', row 2 col 5 is 'W' (Pikachu can't walk on W!), row 3 col 5 is 'C', row 4 col 5 is '#'!
    # 100% SEALED!
    r1 = solve_level(g1, [POKE_PIKACHU])
    check("01_electric_water_circuit", bool(r1["solved"]) and "electric_water_circuit" in r1["reactions_triggered"], str(r1))
    tested_reactions.update(r1["reactions_triggered"])  # type: ignore

    # 2. Electric Metal Circuit (M pushed 1 tile onto conductive slot below E -> Pikachu conducts through M -> opens C sealing G)
    g2 = [
        "########",
        "#...#E##",
        "#@.M.###",
        "#....###",
        "#.B..CG#",
        "########",
    ]
    # M at (2,3) -> Machop pushes M 1 tile right to (2,4)? Wait E is at (1,5), so put E at (1,4), M at (2,3), wall at (2,5):
    g2 = [
        "########",
        "#..#E###",
        "#@.M####",
        "#....###",
        "#.B..CG#",
        "########",
    ]
    # Wait: M is at (2,3), (2,4) is below E(1,4), wall at (2,5)! Machop pushes M 1 tile right (normal push -> machop_heavy_push!) to (2,4),
    # Pikachu shoots right into M(2,4) -> conducts UP to E(1,4) -> opens C(4,5)!
    g2 = [
        "########",
        "#..#E###",
        "#@.M.###",
        "#....###",
        "#.B..CG#",
        "########",
    ]
    r2 = solve_level(g2, [POKE_MACHOP, POKE_PIKACHU])
    check(
        "02_electric_metal_circuit_and_heavy_push",
        bool(r2["solved"])
        and "electric_metal_circuit" in r2["reactions_triggered"]
        and "machop_heavy_push" in r2["reactions_triggered"],
        str(r2),
    )
    tested_reactions.update(r2["reactions_triggered"])  # type: ignore

    # 3. Prism Refraction — Electric (Pikachu shoots Prism -> 4-way splits UP to hidden E -> opens C sealing G)
    g3 = [
        "########",
        "###E####",
        "#@.P####",
        "#....###",
        "#.B..CG#",
        "########",
    ]
    r3 = solve_level(g3, [POKE_PIKACHU])
    check(
        "03_prism_electric_refraction",
        bool(r3["solved"]) and "prism_refraction" in r3["reactions_triggered"],
        str(r3),
    )
    tested_reactions.update(r3["reactions_triggered"])  # type: ignore

    # 4. Prism Refraction — Fire (Charmander shoots Prism -> 4-way lights hidden Brazier 'a' opening 'R' sealing G)
    g4 = [
        "########",
        "###a####",
        "#@.P####",
        "#....###",
        "#.B..RG#",
        "########",
    ]
    r4 = solve_level(g4, [POKE_CHARMANDER])
    check(
        "04_prism_fire_refraction_and_brazier_gate_R",
        bool(r4["solved"])
        and "prism_refraction" in r4["reactions_triggered"]
        and "brazier_lit" in r4["reactions_triggered"],
        str(r4),
    )
    tested_reactions.update(r4["reactions_triggered"])  # type: ignore

    # 5. Prism Refraction — Water (Squirtle shoots Prism -> cools hidden Lava 'L' behind wall, opening passage)
    g5 = [
        "########",
        "#@.P####",
        "#.#L.###",
        "#.#..###",
        "#..B.LG#",
        "########",
    ]
    # Clean geometry: P at (1,3) is wedged against '#' at (1,4), with 'L' at (2,3) below P!
    # Wait: if L(2,3) is cooled, P still blocks (1,3) from above, so player walks around via (2,1)->(3,1)->(3,2)->(3,3) up through cooled (2,3)??
    # Better: L is at (2,3) blocking row 2 passage from left room to right room! Wait: P at (1,3) can't be pushed because '#' at (1,4),
    # and wall '#' at (2,2) blocks direct water gun from (2,1); player shoots P(1,3) from (1,1) -> refracts DOWN cooling L(2,3)!
    # Wait: once L(2,3) is cooled, player walks down (2,1)->(3,1)->(3,2)->(3,3)->(2,3)->(2,4)->... to reach B & G!
    g5 = [
        "########",
        "#@.P####",
        "#.#L..G#",
        "#.#..B.#",
        "#...####",
        "########",
    ]
    # Wait: in that map, (3,3) is below L(2,3), so player can't walk from (3,1) to (3,3) because '#' is at (3,2)!
    # Put '.' at (3,2) -> then from (3,3) player can already walk to B(3,5) without cooling L(2,3)!
    # Instead: put L at (1,3)?? No, put L at (2,3) sealing the ONLY bridge between left and right halves,
    # and make P at (1,3) with wall at (1,4), while player can ONLY reach left half (cols 1-2) and right half via row 2 col 3 (L)!
    #Wait: if (2,2) is '.', Squirtle at (2,2) shoots L(2,3) directly!
    # To prevent direct shot: put L at (2,3) at distance 1 below P(1,3), and put a second L at (3,3) at distance 2 below P(1,3)? Still shootable from (3,2)!
    # Think! How can P reach L when Squirtle CANNOT reach L directly?
    # Put '#' wall on ALL 3 sides of L except toward P, wait then nobody can walk through L.
    # OR: put L at (3,3) with B at (4,4)? Still reachable from (3,2).
    # Easy! Put L at (2,4) in a corridor:
    #   Row 1: #@..P#   -> wait P is at dist 3, Squirtle range is 2 -> #@.P#
    #   Row 2: ###L##   -> L is at (2,3) directly below P(1,3).
    #   Row 3: #B..G#   -> No, if row 1 is #@.P.# and row 2 is ###L##, Squirtle can't walk to row 3 UNLESS L is cleared AND P is moved!
    #   Why did Squirtle bypass P in the old g5? Because old g5 let Squirtle push P right BEFORE shooting L!
    #   If P is at (1,3), put a wall '#' at (2,2) and '#' at (2,4), AND put L at (3,3) (dist 2 below P!) while (2,3) is a locked gate or Water?
    #   EVEN BETTER: Put P at (1,3) with '#' at (1,4) (so P CANNOT be pushed right!), L at (2,3) (cooled by P!),
    #   AND put Bulbasaur in party? No, just put a warp or put L at (1,5) across a wall/gap? No, Prism refracts UP/DOWN/LEFT/RIGHT!
    #   Wait: What if Squirtle stands at (1,1), shoots P(1,3) -> P refracts RIGHT to cool L(1,5) (which is at dist 4 from Squirtle, blocked by P!) AND refracts DOWN to spray a puddle!
    #   YES!! Look at `#@.P.L#`:
    #   If P is at (1,3) and L is at (1,4) (directly right of P!), Squirtle CANNOT push P right (blocked by L!),
    #   so Squirtle MUST shoot P from (1,1) -> P refracts RIGHT to cool L(1,4) -> THEN Squirtle pushes P right onto (1,4) -> onto G(1,5)!!
    g5 = [
        "########",
        "#@.PLG.#",
        "########",
    ]
    # Check: @(1,1), .(1,2), P(1,3), L(1,4), G(1,5)!
    # Can Squirtle push P(1,3) right? NO, L(1,4) blocks P!
    # Can Squirtle walk around? NO, 1-row corridor!
    # Can Squirtle shoot L(1,4) directly? NO, P(1,3) is in the way!
    # ONLY solution: Squirtle shoots P(1,3) -> Prism refracts RIGHT -> cools L(1,4) -> '.' -> push P(1,3) right onto (1,4) -> G(1,5)!
    r5 = solve_level(g5, [POKE_SQUIRTLE])
    check(
        "05_prism_water_refraction_and_cool_lava",
        bool(r5["solved"])
        and "prism_refraction" in r5["reactions_triggered"]
        and "squirtle_cool_lava" in r5["reactions_triggered"],
        str(r5),
    )
    tested_reactions.update(r5["reactions_triggered"])  # type: ignore

    # 6. Wood Bridge (pushing Wood 'B' into Water 'W' -> '=' bridge)
    g6 = [
        "########",
        "#@B.W.G#",
        "#B..W..#",
        "########",
    ]
    g6 = [
        "########",
        "#...W..#",
        "#@B.W.G#",
        "#..BW..#",
        "#...W..#",
        "########",
    ]
    r6 = solve_level(g6, [POKE_PIKACHU])
    check(
        "06_wood_bridge",
        bool(r6["solved"]) and "wood_bridge" in r6["reactions_triggered"],
        str(r6),
    )
    tested_reactions.update(r6["reactions_triggered"])  # type: ignore

    # 7. Ice Bridge (pushing Ice 'F' into Water 'W' -> 'I' frozen bridge; crate slides across!)
    g7 = [
        "#########",
        "#...W...#",
        "#@F.W..G#",
        "#..BW...#",
        "#...W...#",
        "#########",
    ]
    r7 = solve_level(g7, [POKE_PIKACHU])
    check(
        "07_ice_bridge",
        bool(r7["solved"]) and "ice_bridge" in r7["reactions_triggered"],
        str(r7),
    )
    tested_reactions.update(r7["reactions_triggered"])  # type: ignore

    # 8. Ice Melts to Water -> Conducts Electricity!
    # F at (2,4) is wedged in a nook directly below E(1,4) with '#' on right & bottom so nobody can push F away.
    # Charmander melts F(2,4) -> 'W'(2,4), then Pikachu zaps right into 'W'(2,4) -> conducts UP to E(1,4) -> opens C(4,5)!
    g8 = [
        "########",
        "#...#E##",
        "#@..F###",
        "#...####",
        "#.B..CG#",
        "########",
    ]
    # Align E at (1,4) directly above F(2,4):
    g8 = [
        "########",
        "#..#E###",
        "#@..F###",
        "#...####",
        "#.B..CG#",
        "########",
    ]
    r8 = solve_level(g8, [POKE_CHARMANDER, POKE_PIKACHU])
    check(
        "08_ice_melts_to_conductive_water",
        bool(r8["solved"])
        and "ice_melts_to_water" in r8["reactions_triggered"]
        and "electric_water_circuit" in r8["reactions_triggered"],
        str(r8),
    )
    tested_reactions.update(r8["reactions_triggered"])  # type: ignore

    # 9. Ice Cools Lava (pushing Ice 'F' into Lava 'L' -> '.' without Squirtle!)
    g9 = [
        "########",
        "#...L..#",
        "#@F.L.G#",
        "#..BL..#",
        "#...L..#",
        "########",
    ]
    r9 = solve_level(g9, [POKE_PIKACHU])
    check(
        "09_ice_cools_lava",
        bool(r9["solved"]) and "ice_cools_lava" in r9["reactions_triggered"],
        str(r9),
    )
    tested_reactions.update(r9["reactions_triggered"])  # type: ignore

    # 10. Fire Brake Pad on Ice Floor (Charmander melts 1 tile of 'I' -> '.' so crate stops on 'G'!)
    g10 = [
        "#########",
        "#.......#",
        "#@B.IG..#",
        "#....I..#",
        "#########",
    ]
    # Put G surrounded by Ice so crate slides past G unless Charmander melts the I at (2,5) or (2,4)!
    # Wait: if B slides right across I I G I ., B stops on G only if G is not I... G is not I!
    # So make G reachable ONLY by stopping on a melted I tile before turning down onto G!
    g10 = [
        "########",
        "#@B.II.#",
        "#....G.#",
        "#....#.#",
        "########",
    ]
    # Wait: if B slides from (1,3) right onto I(1,4)->I(1,5)->.(1,6) it overshoots col 5!
    # If Charmander melts I(1,5) -> '.', B slides onto I(1,4)->.(1,5) and STOPS at (1,5), then player pushes B down to G(2,5)!
    g10 = [
        "#########",
        "#@.....##",
        "#.BII..##",
        "#..##G###",
        "#..######",
        "#########",
    ]
    # Wait: player needs to stand ABOVE (2,4) to push B down into G(3,4)!
    # B at (2,2), I at (2,3), I at (2,4), '.' at (2,5), wall at (2,6) -> if not melted, B slides all the way to (2,5) against wall (dead)!
    # If Charmander melts I at (2,4) -> '.', then pushing B right from (2,2) slides across I(2,3) and STOPS on '.'(2,4), then push down into G(3,4)!
    g10 = [
        "########",
        "#@....##",
        "#.BII.##",
        "####G###",
        "########",
    ]
    r10 = solve_level(g10, [POKE_CHARMANDER])
    check(
        "10_fire_brake_ice",
        bool(r10["solved"]) and "fire_brake_ice" in r10["reactions_triggered"],
        str(r10),
    )
    tested_reactions.update(r10["reactions_triggered"])  # type: ignore

    # 11. Ignited Wood Crate ("Mobile Torch") + Thorn Chain-Burn + Brazier Lit + Squirtle Extinguish
    # Charmander ignites Wood crate, pushes it around wall to light Brazier 'a' (out of direct fire range) & burn chain of 'T' Thorns!
    g11 = [
        "#########",
        "#@B.....#",
        "###.###.#",
        "#a..#TT.#",
        "###.#R#.#",
        "#...#.G.#",
        "#########",
    ]
    # Let's make sure Charmander can't just walk down to 'a' directly — use a 1-way barrier or push ignited wood into a slot next to 'a' and 'T'!
    # Better: unit test directly verifying Mobile Torch lighting 'a' AND chain-burning 'T' AND Squirtle extinguishing it!
    g11_torch = [
        "#########",
        "#@.B....#",
        "#..##a#.#",
        "#..#TTT.#",
        "#..##R###",
        "#..#..G.#",
        "#########",
    ]
    # Test direct model simulation of Ignited Torch + Chain Burn + Brazier Lit + Extinguish
    m11 = ChemistryModel(
        [
            "#########",
            "#@.B..a.#",
            "#....TTT#",
            "#....R.G#",
            "#########",
        ],
        [POKE_CHARMANDER, POKE_SQUIRTLE],
    )
    s = m11.start_state
    # Ignite B at (1,3) from (1,1)
    res = m11.apply_action(s, "SR")
    check("11a_ignite_wood_crate", res is not None and "ignited_torch" in res[1]["reactions"], str(res))
    s = res[0]  # type: ignore
    # Move right to (1,2), push ignited B to (1,4), then push to (1,5) adjacent to 'a'(1,6) and 'T'(2,5)!
    for act in ("R", "R", "R"):
        res = m11.apply_action(s, act)
        assert res is not None, f"Failed {act}"
        s, ev11 = res
    check(
        "11b_mobile_torch_lights_brazier_and_chain_burns_thorns",
        "brazier_lit" in ev11["reactions"] and "thorn_chain_burn" in ev11["reactions"],  # type: ignore
        str(ev11),
    )
    # Verify ALL 3 connected thorns (2,5),(2,6),(2,7) are cleared to '.'!
    ov11 = dict(s[3])
    check(
        "11c_all_connected_thorns_cleared",
        all(m11._eff_tile((2, c), ov11) == "." for c in (5, 6, 7))
        and m11._eff_tile((1, 6), ov11) == "A",
        str(ov11),
    )
    # Switch to Squirtle and extinguish the ignited Wood crate!
    res = m11.apply_action(s, f"P:{POKE_SQUIRTLE}")
    assert res is not None
    s = res[0]
    res = m11.apply_action(s, "SR")
    check(
        "11d_squirtle_extinguish_ignited_wood",
        res is not None
        and "squirtle_extinguish" in res[1]["reactions"]
        and not res[0][2][0][3],
        str(res),
    )
    tested_reactions.update(["ignited_torch", "brazier_lit", "thorn_chain_burn", "squirtle_extinguish"])

    # Also test ignited wood pushed into Water 'W' extinguishes & becomes '=' without lighting adjacent 'a'!
    m11w = ChemistryModel(
        [
            "#######",
            "#@bWa.#",
            "#....G#",
            "#######",
        ],
        [POKE_PIKACHU],
    )
    res_w = m11w.apply_action(m11w.start_state, "R")
    check(
        "11e_ignited_wood_into_water_becomes_bridge_no_brazier",
        res_w is not None
        and "wood_bridge" in res_w[1]["reactions"]
        and "brazier_lit" not in res_w[1]["reactions"]
        and len(res_w[0][2]) == 0
        and m11w._eff_tile((1, 3), dict(res_w[0][3])) == "=",
        str(res_w),
    )

    # 12. Wind Current + Heavy Metal Crate Wind Shield!
    # Wind corridor '>>>>>' blows player past the single exit at (4,4) unless Machop pushes Metal Crate M
    # from (2,5) down onto '>'(3,5) as a wind-immune Wind Shield, stopping player at (3,4) to descend to B->G!
    g12 = [
        "#########",
        "#@......#",
        "#....M..#",
        "##>>>>>.#",
        "####.####",
        "####.BG##",
        "#########",
    ]
    r12 = solve_level(g12, [POKE_MACHOP])
    check(
        "12_wind_metal_shield",
        bool(r12["solved"]) and "wind_metal_shield" in r12["reactions_triggered"],
        str(r12),
    )
    tested_reactions.update(r12["reactions_triggered"])  # type: ignore

    # 13. Bulbasaur Vine Pull across Water
    g13 = [
        "########",
        "#...W..#",
        "#@.WB..#",
        "#.G.W..#",
        "########",
    ]
    r13 = solve_level(g13, [POKE_BULBASAUR])
    check(
        "13_bulbasaur_vine_pull",
        bool(r13["solved"]) and "vine_pull" in r13["reactions_triggered"],
        str(r13),
    )
    tested_reactions.update(r13["reactions_triggered"])  # type: ignore

    # 14. Eevee Vault over Crate, Water 'W', and Lava 'L'
    g14 = [
        "#########",
        "#@.W.LBG#",
        "#########",
    ]
    # Need room to push B to G: put B at (1,6), G at (1,7), wait Eevee vaults over W and L then pushes B right to G!
    g14 = [
        "##########",
        "#@.W.L.BG#",
        "##########",
    ]
    r14 = solve_level(g14, [POKE_EEVEE])
    check(
        "14_eevee_vault_water_and_lava",
        bool(r14["solved"]) and "eevee_vault" in r14["reactions_triggered"],
        str(r14),
    )
    tested_reactions.update(r14["reactions_triggered"])  # type: ignore

    # 15. Machop Double Shove & Power Launch
    g15a = [
        "########",
        "#@BB.G.#",
        "#####G.#",
        "########",
    ]
    g15a = [
        "########",
        "#@BBG..#",
        "#...#..#",
        "#..G#..#",
        "########",
    ]
    # Clean Double Shove: corridor where 2 crates sit side by side blocking the way
    g15a = [
        "########",
        "#@BB..G#",
        "####G###",
        "########",
    ]
    # Wait: 2 crates in a 1-wide corridor `@BB.GG#`! Single push can't move them; ONLY Double Shove moves both!
    g15a = [
        "########",
        "#@BBGG##",
        "########",
    ]
    r15a = solve_level(g15a, [POKE_MACHOP])
    check(
        "15a_machop_double_shove",
        bool(r15a["solved"]) and "machop_double_shove" in r15a["reactions_triggered"],
        str(r15a),
    )
    tested_reactions.update(r15a["reactions_triggered"])  # type: ignore

    # Power Launch: launch 1 crate 2 tiles forward over a pressure plate or onto goal in 1 step
    m15b = ChemistryModel(
        [
            "#######",
            "#@B.G.#",
            "#######",
        ],
        [POKE_MACHOP],
    )
    res_pl = m15b.apply_action(m15b.start_state, "SR")
    check(
        "15b_machop_power_launch",
        res_pl is not None
        and "machop_power_launch" in res_pl[1]["reactions"]
        and m15b.is_solved(res_pl[0]),
        str(res_pl),
    )
    tested_reactions.add("machop_power_launch")

    # 16. Squirtle Water Puddle (FIFO max 3) + Conductive Circuit!
    # E(1,5) is behind wall #(1,4) & #(2,5) is open floor unreachable directly by Pikachu because of W(2,3) blocking Pikachu!
    # Wait: Squirtle stands at (2,4) (reached across W(2,3) or directly) and sprays puddle at (2,5) directly below E(1,5) —
    # even simpler: put W at (2,3), '.' at (2,4) below E(1,4), wall at (1,3)!
    # Pikachu cannot walk across W(2,3) to reach (2,4) directly!
    # Squirtle surfs onto W(2,3), sprays puddle at (2,4) (connecting W(2,3)-W(2,4)-E(1,4)!), steps back,
    # and Pikachu shoots W(2,3) -> conducts through Squirtle puddle W(2,4) -> energizes E(1,4) -> opens C(3,5)!
    g16 = [
        "########",
        "#..#E###",
        "#@.W.###",
        "#.B..CG#",
        "########",
    ]
    r16 = solve_level(g16, [POKE_SQUIRTLE, POKE_PIKACHU])
    check(
        "16a_squirtle_puddle_builds_electric_circuit",
        bool(r16["solved"])
        and "squirtle_puddle" in r16["reactions_triggered"]
        and "electric_water_circuit" in r16["reactions_triggered"],
        str(r16),
    )
    tested_reactions.update(r16["reactions_triggered"])  # type: ignore

    # Verify FIFO max 3 puddles eviction explicitly
    m16_fifo = ChemistryModel(
        [
            "#########",
            "#@......#",
            "#.......#",
            "#B.....G#",
            "#########",
        ],
        [POKE_SQUIRTLE],
    )
    sf = m16_fifo.start_state
    # Spray 4 puddles at (1,2), (1,3), (1,4), (1,5) by stepping down/right/up/spray
    # Simpler: stand on row 2 and spray UP at (1,1), (1,2), (1,3), (1,4)!
    sf = m16_fifo.apply_action(sf, "D")[0]  # (2,1) # type: ignore
    sf = m16_fifo.apply_action(sf, "SU")[0]  # puddle 1 at (1,1) # type: ignore
    sf = m16_fifo.apply_action(sf, "R")[0]  # (2,2) # type: ignore
    sf = m16_fifo.apply_action(sf, "SU")[0]  # puddle 2 at (1,2) # type: ignore
    sf = m16_fifo.apply_action(sf, "R")[0]  # (2,3) # type: ignore
    sf = m16_fifo.apply_action(sf, "SU")[0]  # puddle 3 at (1,3) # type: ignore
    sf = m16_fifo.apply_action(sf, "R")[0]  # (2,4) # type: ignore
    sf = m16_fifo.apply_action(sf, "SU")[0]  # puddle 4 at (1,4) -> evicts (1,1)! # type: ignore
    ov_f = dict(sf[3])
    check(
        "16b_squirtle_puddle_fifo_max_3",
        len(sf[5]) == 3
        and m16_fifo._eff_tile((1, 1), ov_f) == "."
        and all(m16_fifo._eff_tile((1, c), ov_f) == "W" for c in (2, 3, 4)),
        f"puddles={sf[5]}, overrides={ov_f}",
    )

    # 17. Dual Warp Pairs ('1'/'2' and '3'/'4') + Pressure Plate 'p'/'D'
    g17 = [
        "#########",
        "#@B1#2p##",
        "####D####",
        "#..3#4BG#",
        "#########",
    ]
    # Better clean test: warp 1->2 delivers crate onto 'p' opening 'D', player walks through 'D' into warp 3->4 to push B2 onto G!
    g17 = [
        "#########",
        "#@B1#2.p#",
        "#..D#####",
        "#..3#4BG#",
        "#########",
    ]
    # Put 2 right next to p? No, if crate warps 1->2, it lands on '2', so put 'p' at '2'? No, put another room or warp player 1->2 to push!
    g17 = [
        "#########",
        "#@1#2Bp##",
        "#.#D#####",
        "#.#3#4BG#",
        "#########",
    ]
    # Player enters 1 -> warps to 2 -> pushes B onto p (opens D) -> walks back to 2 -> warps to 1 -> walks down through D onto 3 -> warps to 4 -> pushes B onto G!
    g17 = [
        "#########",
        "#@1#2Bp.#",
        "#.#D#####",
        "#..3#4BG#",
        "#########",
    ]
    # Wait: 2 goals or 1 goal with 2 crates: B on p + B on G -> 1 goal 'G' and 2 crates 'B'!
    r17 = solve_level(g17, [POKE_PIKACHU])
    check("17_dual_warps_12_34_and_pressure_gate_D", bool(r17["solved"]), str(r17))

    # 18. Zelda-Style Multi-Solution Sandbox Temple Test!
    # Multiple genuinely distinct ways to cross the water river & push crate to G:
    #   - Approach A: Eevee vaults over W -> pushes B to G
    #   - Approach B: Squirtle surfs over W -> pushes B to G
    #   - Approach C: Push Wood crate B into W -> builds '=' Wood Bridge -> crosses & pushes B to G
    #   - Approach D: Push Ice crate F into W -> builds 'I' Ice Bridge -> crosses & pushes B to G
    #   - Approach E: Bulbasaur Vine-Pulls crate across W!
    g18 = [
        "#########",
        "#..B.W..#",
        "#@.F.WBG#",
        "#....W..#",
        "#########",
    ]
    multi = find_multiple_approaches(
        g18,
        [POKE_PIKACHU, POKE_SQUIRTLE, POKE_EEVEE, POKE_BULBASAUR],
        max_states=60_000,
        alt_max_states=25_000,
    )
    check(
        "18_zelda_multi_solution_discovery",
        bool(multi["solved"]) and bool(multi["is_multi_solution"]) and int(multi["approach_count"]) >= 3,
        f"approach_count={multi['approach_count']}, labels={[a['label'] for a in multi['approaches']]}",  # type: ignore
    )
    print(f"    -> Discovered {multi['approach_count']} distinct approaches on Multi-Solution Temple:")
    for ap in multi["approaches"]:  # type: ignore
        print(
            f"       * {ap['label']}: {ap['steps']} steps | "
            f"poke={ap['pokemon_used']} | reactions={ap['reactions_triggered']}"
        )

    # 19. Water Prism Refraction spraying conductive 'W' puddles on empty '.' adjacent to Prism!
    m19 = ChemistryModel(
        [
            "#######",
            "#...E.#",
            "#@.P..#",
            "###.#G#",
            "#######",
        ],
        [POKE_SQUIRTLE, POKE_PIKACHU],
    )
    # Squirtle at (2,1) shoots P(2,3) -> P refracts in all 4 directions; with (3,3) as '.' vs '#',
    # test that (1,3) right next to E(1,4) becomes 'W' when P has 3 empty neighbors:
    m19 = ChemistryModel(
        [
            "#######",
            "#...E.#",
            "#@.P..#",
            "####.G#",
            "#######",
        ],
        [POKE_SQUIRTLE, POKE_PIKACHU],
    )
    # Put '#' at (3,3) so P(2,3) has 3 empty neighbors: (1,3), (2,2), (2,4) — all 3 become 'W' puddles!
    m19 = ChemistryModel(
        [
            "#######",
            "#...E.#",
            "#@.P..#",
            "#..#.G#",
            "#######",
        ],
        [POKE_SQUIRTLE, POKE_PIKACHU],
    )
    res19 = m19.apply_action(m19.start_state, "SR")
    ov19 = dict(res19[0][3]) if res19 else {}
    check(
        "19_prism_water_refraction_sprays_puddles",
        res19 is not None
        and "prism_refraction" in res19[1]["reactions"]
        and "squirtle_puddle" in res19[1]["reactions"]
        and len(res19[0][5]) == 3
        and m19._eff_tile((1, 3), ov19) == "W"
        and m19._eff_tile((2, 2), ov19) == "W"
        and m19._eff_tile((2, 4), ov19) == "W",
        str(res19),
    )

    # 20. Wind Current Loop Guard (max 20 steps, zero infinite loop!)
    m20 = ChemistryModel(
        [
            "######",
            "#@>v.#",
            "#B^<G#",
            "######",
        ],
        [POKE_PIKACHU],
    )
    res20 = m20.apply_action(m20.start_state, "R")
    check(
        "20_wind_loop_guard_terminates_cleanly",
        res20 is not None and res20[0][0] in {(1, 2), (1, 3), (2, 2), (2, 3)},
        str(res20),
    )

    # -----------------------------------------------------------------------
    # V3.0 Unit Tests (21 - 28): Squad Co-op, Thin Ice, Berries/PP, Ledges, Phase Gates
    # -----------------------------------------------------------------------

    # 21. Squad Co-op: Switch on Water (Squad allowed vs Solo blocked) + teammate_plate
    m21_solo = ChemistryModel(
        [
            "######",
            "#@WBG#",
            "######",
        ],
        [POKE_SQUIRTLE, POKE_PIKACHU],
    )
    s21_solo = m21_solo.apply_action(m21_solo.start_state, "R")
    assert s21_solo is not None
    check(
        "21a_solo_forbids_switch_off_squirtle_on_water",
        m21_solo.apply_action(s21_solo[0], f"P:{POKE_PIKACHU}") is None,
        "Expected None when switching off Squirtle on 'W' in Solo mode",
    )

    m21_sq = ChemistryModel(
        [
            "######",
            "#.W..#",
            "#..BG#",
            "######",
        ],
        [POKE_SQUIRTLE, POKE_PIKACHU],
        spawns={POKE_SQUIRTLE: [1, 1], POKE_PIKACHU: [2, 1]},
    )
    s21_sq_w = m21_sq.apply_action(m21_sq.start_state, "R")
    assert s21_sq_w is not None
    s21_sq_sw = m21_sq.apply_action(s21_sq_w[0], f"P:{POKE_PIKACHU}")
    check(
        "21b_squad_allows_switch_off_squirtle_on_water",
        s21_sq_sw is not None
        and s21_sq_sw[0][0] == (2, 1)
        and s21_sq_sw[0][1] == POKE_PIKACHU
        and dict(s21_sq_sw[0][6])[POKE_SQUIRTLE] == (1, 2),
        str(s21_sq_sw),
    )

    g21_plate = [
        "########",
        "#..p####",
        "########",
        "#..B.DG#",
        "########",
    ]
    r21_plate = solve_level(
        g21_plate,
        [POKE_PIKACHU, POKE_CHARMANDER],
        spawns={POKE_PIKACHU: [1, 1], POKE_CHARMANDER: [3, 1]},
    )
    check(
        "21c_squad_teammate_plate",
        bool(r21_plate["solved"]) and "teammate_plate" in r21_plate["reactions_triggered"],
        str(r21_plate),
    )
    tested_reactions.update(r21_plate["reactions_triggered"])  # type: ignore

    # 22. Squad Co-op: teammate_bumper (parked teammate stops sliding crate on ice 'I')
    g22 = [
        "########",
        "#.....##",
        "#.BII.##",
        "####G###",
        "########",
    ]
    r22 = solve_level(
        g22,
        [POKE_PIKACHU, POKE_EEVEE],
        spawns={POKE_PIKACHU: [2, 1], POKE_EEVEE: [1, 5]},
    )
    check(
        "22_squad_teammate_bumper",
        bool(r22["solved"]) and "teammate_bumper" in r22["reactions_triggered"],
        str(r22),
    )
    tested_reactions.update(r22["reactions_triggered"])  # type: ignore

    # 23. Squad Co-op: Bulbasaur Vine Whip pulls parked teammate across Water ('vine_pull_teammate')
    g23 = [
        "#########",
        "#..W....#",
        "#..W..MG#",
        "#..W....#",
        "#########",
    ]
    r23 = solve_level(
        g23,
        [POKE_BULBASAUR, POKE_MACHOP],
        spawns={POKE_BULBASAUR: [2, 5], POKE_MACHOP: [2, 2]},
    )
    check(
        "23_squad_vine_pull_teammate",
        bool(r23["solved"])
        and "vine_pull_teammate" in r23["reactions_triggered"]
        and "machop_heavy_push" in r23["reactions_triggered"],
        str(r23),
    )
    tested_reactions.update(r23["reactions_triggered"])  # type: ignore

    # 24. Squad Co-op: Eevee Quick Attack vaults over parked teammate ('eevee_vault_teammate')
    g24 = [
        "#########",
        "#...W.BG#",
        "#########",
    ]
    r24 = solve_level(
        g24,
        [POKE_EEVEE, POKE_PIKACHU],
        spawns={POKE_EEVEE: [1, 1], POKE_PIKACHU: [1, 2]},
    )
    check(
        "24_squad_eevee_vault_teammate",
        bool(r24["solved"]) and "eevee_vault_teammate" in r24["reactions_triggered"],
        str(r24),
    )
    tested_reactions.update(r24["reactions_triggered"])  # type: ignore

    # 25. Cracked Thin Ice '~' ('thin_ice_crack'): departure collapse -> conductive 'W' + Charmander melt
    g25a = [
        "########",
        "#..#E###",
        "#@..~###",
        "#.B..CG#",
        "########",
    ]
    r25a = solve_level(g25a, [POKE_PIKACHU])
    check(
        "25a_thin_ice_crack_builds_electric_water_circuit",
        bool(r25a["solved"])
        and "thin_ice_crack" in r25a["reactions_triggered"]
        and "electric_water_circuit" in r25a["reactions_triggered"],
        str(r25a),
    )
    tested_reactions.update(r25a["reactions_triggered"])  # type: ignore

    m25b = ChemistryModel(
        [
            "#######",
            "#@~~BG#",
            "#######",
        ],
        [POKE_CHARMANDER],
    )
    res25b = m25b.apply_action(m25b.start_state, "SR")
    ov25b = dict(res25b[0][3]) if res25b else {}
    check(
        "25b_charmander_fire_melts_empty_thin_ice",
        res25b is not None
        and "thin_ice_crack" in res25b[1]["reactions"]
        and m25b._eff_tile((1, 2), ov25b) == "W"
        and m25b._eff_tile((1, 3), ov25b) == "~",
        str(res25b),
    )

    # 26. Skill PP Exhaustion + Oran Berry 'o' Refill ('berry_pp_refill')
    g26 = [
        "##########",
        "#@.To.TBG#",
        "##########",
    ]
    m26 = ChemistryModel(g26, [POKE_CHARMANDER], skill_pp={POKE_CHARMANDER: 1})
    s26 = m26.start_state
    res26_1 = m26.apply_action(s26, "SR")  # burns T(1,3), PP 1 -> 0
    assert res26_1 is not None and res26_1[0][7] == (0,)
    # Walk right to (1,2) -> (1,3), verify skill cast blocked at PP=0
    s26 = m26.apply_action(res26_1[0], "R")[0]  # (1,2) # type: ignore
    s26 = m26.apply_action(s26, "R")[0]  # (1,3) # type: ignore
    # Step onto 'o'(1,4) -> PP 0 -> 1
    res26_berry = m26.apply_action(s26, "R")
    check(
        "26a_pp_exhaustion_blocks_skill_and_berry_refills",
        m26.apply_action(res26_1[0], "SR") is None
        and res26_berry is not None
        and "berry_pp_refill" in res26_berry[1]["reactions"]
        and res26_berry[0][7] == (1,)
        and m26._eff_tile((1, 4), dict(res26_berry[0][3])) == ".",
        str(res26_berry),
    )
    r26_zero = solve_level(g26, [POKE_CHARMANDER], skill_pp={POKE_CHARMANDER: 0})
    r26_one = solve_level(g26, [POKE_CHARMANDER], skill_pp={POKE_CHARMANDER: 1})
    check(
        "26b_pp_zero_unsolvable_and_pp_one_solves_via_berry",
        (not bool(r26_zero["solved"]))
        and bool(r26_one["solved"])
        and "berry_pp_refill" in r26_one["reactions_triggered"],
        f"pp0={r26_zero['solved']}, pp1={r26_one}",
    )
    tested_reactions.update(r26_one["reactions_triggered"])  # type: ignore

    # 27. One-Way Jump Ledges 'd'/'u'/'l'/'r' ('ledge_hop')
    g27 = [
        "########",
        "#@.r.BG#",
        "########",
    ]
    r27 = solve_level(g27, [POKE_PIKACHU])
    m27 = ChemistryModel(g27, [POKE_PIKACHU])
    s27 = m27.apply_action(m27.start_state, "R")[0]  # (1,2) # type: ignore
    res27_hop = m27.apply_action(s27, "R")  # hops over 'r'(1,3) to (1,4)
    assert res27_hop is not None
    # Cannot walk back left over 'r' ledge
    res27_back = m27.apply_action(res27_hop[0], "L")
    # Crates cannot be pushed onto a ledge
    m27_crate = ChemistryModel(
        [
            "#######",
            "#@Br.G#",
            "#######",
        ],
        [POKE_PIKACHU],
    )
    check(
        "27_one_way_ledge_hop_and_solid_to_reverse_and_crates",
        bool(r27["solved"])
        and "ledge_hop" in r27["reactions_triggered"]
        and res27_hop[0][0] == (1, 4)
        and res27_back is None
        and m27_crate.apply_action(m27_crate.start_state, "R") is None,
        str(r27),
    )
    tested_reactions.update(r27["reactions_triggered"])  # type: ignore

    # 28. Parity Phase Gates '(' and ')' ('phase_gate_sync')
    g28 = [
        "#######",
        "#@()BG#",
        "#######",
    ]
    m28 = ChemistryModel(g28, [POKE_PIKACHU, POKE_CHARMANDER])
    # 0-cost switch must NOT flip phase_parity
    res28_sw = m28.apply_action(m28.start_state, f"P:{POKE_CHARMANDER}")
    assert res28_sw is not None
    # Step 1 (R) enters '(' at parity 0 -> parity flips to 1
    res28_s1 = m28.apply_action(res28_sw[0], "R")
    assert res28_s1 is not None
    # Step 2 (R) enters ')' at parity 1 -> parity flips to 0
    res28_s2 = m28.apply_action(res28_s1[0], "R")
    assert res28_s2 is not None
    # Trying to step LEFT back into '(' at parity 0 succeeds, wait: ')' is at (1,3), '(' is at (1,2),
    # and on parity 0 '(' is OPEN; check closed gate directly: at parity 0 cannot enter ')' directly!
    m28_closed = ChemistryModel(
        [
            "######",
            "#@)BG#",
            "######",
        ],
        [POKE_PIKACHU],
    )
    r28 = solve_level(g28, [POKE_PIKACHU])
    check(
        "28_phase_gate_sync_and_zero_cost_switch_preserves_parity",
        res28_sw[0][8] == 0
        and res28_s1[0][8] == 1
        and res28_s2[0][8] == 0
        and m28_closed.apply_action(m28_closed.start_state, "R") is None
        and bool(r28["solved"])
        and "phase_gate_sync" in r28["reactions_triggered"],
        str(r28),
    )
    tested_reactions.update(r28["reactions_triggered"])  # type: ignore

    # -----------------------------------------------------------------------
    # V3.0 Expanded Roster Unit Tests (29 - 32): Gengar, Lucario, Mew, Glaceon
    # -----------------------------------------------------------------------

    # 29. Gengar ("0094") Shadow Phase ('gengar_shadow_phase'): wall + crate + thin ice + void block
    g29_wall = [
        "########",
        "#@#.BG.#",
        "########",
    ]
    r29_wall = solve_level(g29_wall, [POKE_GENGAR])
    check(
        "29a_gengar_shadow_phase_through_wall",
        bool(r29_wall["solved"]) and "gengar_shadow_phase" in r29_wall["reactions_triggered"],
        str(r29_wall),
    )
    tested_reactions.update(r29_wall["reactions_triggered"])  # type: ignore

    # Gengar phases through a crate onto Oran Berry 'o', cracking departure '~' -> 'W',
    # and cannot phase through Void ' ' or empty floor '.'
    m29_crate = ChemistryModel(
        [
            "########",
            "#~Bo..G#",
            "#@ .##.#",
            "########",
        ],
        [POKE_GENGAR],
        spawns={POKE_GENGAR: [1, 1]},
        skill_pp={POKE_GENGAR: 1},
    )
    res29_c = m29_crate.apply_action(m29_crate.start_state, "SR")
    ov29_c = dict(res29_c[0][3]) if res29_c else {}
    m29_void = ChemistryModel(
        [
            "#######",
            "#@ .BG#",
            "#######",
        ],
        [POKE_GENGAR],
    )
    m29_empty = ChemistryModel(
        [
            "#######",
            "#@..BG#",
            "#######",
        ],
        [POKE_GENGAR],
    )
    check(
        "29b_gengar_phase_crate_thin_ice_berry_and_void_blocked",
        res29_c is not None
        and res29_c[0][0] == (1, 3)
        and "gengar_shadow_phase" in res29_c[1]["reactions"]
        and "thin_ice_crack" in res29_c[1]["reactions"]
        and "berry_pp_refill" in res29_c[1]["reactions"]
        and res29_c[0][7] == (1,)  # spent 1 PP then refilled +1 from 'o'
        and m29_crate._eff_tile((1, 1), ov29_c) == "W"
        and m29_crate._eff_tile((1, 3), ov29_c) == "."
        and m29_void.apply_action(m29_void.start_state, "SR") is None
        and m29_empty.apply_action(m29_empty.start_state, "SR") is None,
        f"crate={res29_c}",
    )

    # 30. Lucario ("0448") Aura Push ('lucario_aura_push'): heavy metal crate across water!
    g30 = [
        "########",
        "#@WWMG.#",
        "########",
    ]
    r30 = solve_level(g30, [POKE_LUCARIO])
    m30 = ChemistryModel(g30, [POKE_LUCARIO])
    res30_step = m30.apply_action(m30.start_state, "SR")
    check(
        "30a_lucario_aura_push_heavy_metal_across_water",
        bool(r30["solved"])
        and "lucario_aura_push" in r30["reactions_triggered"]
        and res30_step is not None
        and res30_step[0][0] == (1, 1)  # Lucario stays standing at its own tile
        and res30_step[1]["push"] is True
        and m30.is_solved(res30_step[0]),
        f"solve={r30}, step={res30_step}",
    )
    tested_reactions.update(r30["reactions_triggered"])  # type: ignore

    # Lucario Aura Push wood crate into Water -> '=' wood bridge from range
    m30_bridge = ChemistryModel(
        [
            "########",
            "#@.BWG.#",
            "########",
        ],
        [POKE_LUCARIO],
    )
    res30_b = m30_bridge.apply_action(m30_bridge.start_state, "SR")
    check(
        "30b_lucario_aura_push_wood_into_water_bridge",
        res30_b is not None
        and "lucario_aura_push" in res30_b[1]["reactions"]
        and "wood_bridge" in res30_b[1]["reactions"]
        and len(res30_b[0][2]) == 0
        and m30_bridge._eff_tile((1, 4), dict(res30_b[0][3])) == "=",
        str(res30_b),
    )

    # 31. Mew ("0151") Telekinetic Swap ('mew_telekinetic_swap'): crate (including dead corner!) + squad teammate
    # 31a: Crate trapped in a permanent 2-wall corner (1,5) — only Mew can swap it out to solve!
    g31a = [
        "#######",
        "#@..MB#",
        "#.#G..#",
        "#######",
    ]
    # Simpler clean corner-extraction test: B is wedged in corner (1,4) bounded by '#' right & top,
    # G is at (1,1) where Mew starts! Mew swaps with B(1,4) from (1,1) -> B teleports directly onto G(1,1)!
    g31a = [
        "######",
        "#+..B#",
        "######",
    ]
    r31a = solve_level(g31a, [POKE_MEW])
    check(
        "31a_mew_telekinetic_swap_crate_from_corner",
        bool(r31a["solved"])
        and int(r31a["steps"]) == 1
        and "mew_telekinetic_swap" in r31a["reactions_triggered"],
        str(r31a),
    )
    tested_reactions.update(r31a["reactions_triggered"])  # type: ignore

    # 31b: Squad Co-op swap with parked teammate across Water + forbid swapping with Squirtle on Water
    g31b = [
        "########",
        "#..W.MG#",
        "########",
    ]
    r31b = solve_level(
        g31b,
        [POKE_MEW, POKE_MACHOP],
        spawns={POKE_MEW: [1, 4], POKE_MACHOP: [1, 1]},
    )
    m31_water_block = ChemistryModel(
        [
            "######",
            "#.WBG#",
            "######",
        ],
        [POKE_MEW, POKE_SQUIRTLE],
        spawns={POKE_MEW: [1, 1], POKE_SQUIRTLE: [1, 2]},
    )
    check(
        "31b_mew_swap_squad_teammate_and_forbid_water_swap",
        bool(r31b["solved"])
        and "mew_telekinetic_swap" in r31b["reactions_triggered"]
        and "machop_heavy_push" in r31b["reactions_triggered"]
        and m31_water_block.apply_action(m31_water_block.start_state, "SR") is None,
        f"r31b={r31b}",
    )

    # 31c: Mew swap with ignited wood crate on '~' (no thin ice crack + Mobile Torch lights 'a')
    # and swap onto berry 'o' under crate
    m31c = ChemistryModel(
        [
            "#######",
            "#a..b.#",
            "#~..G.#",
            "#######",
        ],
        [POKE_MEW],
        spawns={POKE_MEW: [1, 2]},
    )
    # Put Mew on '~' at (1,2) next to 'a'(1,1), ignited wood 'b' at (1,4):
    m31c = ChemistryModel(
        [
            "#######",
            "#a~b.G#",
            "#######",
        ],
        [POKE_MEW],
        spawns={POKE_MEW: [1, 2]},
    )
    res31c = m31c.apply_action(m31c.start_state, "SR")
    ov31c = dict(res31c[0][3]) if res31c else {}
    # Test berry under crate: push crate onto 'o' then Mew swaps with it
    m31_berry = ChemistryModel(
        [
            "#######",
            "#@Bo.G#",
            "#######",
        ],
        [POKE_MEW],
        skill_pp={POKE_MEW: 1},
    )
    s31_b1 = m31_berry.apply_action(m31_berry.start_state, "R")  # push B onto 'o'(1,3), Mew at (1,2)
    assert s31_b1 is not None
    res31_berry = m31_berry.apply_action(s31_b1[0], "SR")  # swap Mew(1,2) <-> B(1,3 on 'o')
    check(
        "31c_mew_swap_no_thin_ice_crack_torch_and_berry",
        res31c is not None
        and "mew_telekinetic_swap" in res31c[1]["reactions"]
        and "brazier_lit" in res31c[1]["reactions"]
        and "thin_ice_crack" not in res31c[1]["reactions"]
        and m31c._eff_tile((1, 2), ov31c) == "~"
        and m31c._eff_tile((1, 1), ov31c) == "A"
        and res31_berry is not None
        and "berry_pp_refill" in res31_berry[1]["reactions"]
        and res31_berry[0][7] == (1,)
        and m31_berry._eff_tile((1, 3), dict(res31_berry[0][3])) == ".",
        f"res31c={res31c}, res31_berry={res31_berry}",
    )

    # 32. Glaceon ("0471") Ice Beam ('glaceon_ice_beam'): freeze W->I, reinforce ~->I, cool L->., extinguish torch, prism refraction
    m32 = ChemistryModel(
        [
            "#########",
            "#@..W...#",
            "#.~.L.bG#",
            "#########",
        ],
        [POKE_SQUIRTLE, POKE_GLACEON],
    )
    # 32a: Squirtle sprays puddle at (1,2), then Glaceon freezes puddle (1,2) -> 'I' (removing from puddles!),
    # then freezes natural W(1,4) -> 'I', reinforces '~'(2,2) -> 'I', cools 'L'(2,4) -> '.', extinguishes 'b'(2,6)!
    s32 = m32.apply_action(m32.start_state, "SR")[0]  # Squirtle sprays puddle at (1,2) # type: ignore
    assert (1, 2) in s32[5]
    s32 = m32.apply_action(s32, f"P:{POKE_GLACEON}")[0]  # type: ignore
    res32_puddle = m32.apply_action(s32, "SR")  # freezes puddle (1,2) -> 'I' and removes from puddles
    assert res32_puddle is not None
    res32_water = m32.apply_action(res32_puddle[0], "SR")  # passes over 'I'(1,2),'.'(1,3) -> freezes W(1,4) -> 'I'
    assert res32_water is not None
    s32_d = m32.apply_action(res32_water[0], "D")[0]  # move to (2,1) # type: ignore
    res32_thin = m32.apply_action(s32_d, "SR")  # reinforces '~'(2,2) -> 'I'
    assert res32_thin is not None
    res32_lava = m32.apply_action(res32_thin[0], "SR")  # passes over 'I'(2,2),'.'(2,3) -> cools 'L'(2,4) -> '.'
    assert res32_lava is not None
    # Walk to (2,4) (slides across I(2,2) to (2,3), then R to (2,4)) and extinguish ignited wood 'b'(2,6)
    s32_w1 = m32.apply_action(res32_lava[0], "R")[0]  # lands on (2,3) after sliding over I(2,2) # type: ignore
    res32_ext = m32.apply_action(s32_w1, "SR")  # dist 3 hits 'b'(2,6) -> extinguishes!
    assert res32_ext is not None
    ov32_final = dict(res32_ext[0][3])
    check(
        "32a_glaceon_freeze_puddle_water_thin_ice_cool_lava_extinguish",
        "glaceon_ice_beam" in res32_puddle[1]["reactions"]
        and len(res32_puddle[0][5]) == 0
        and m32._eff_tile((1, 2), ov32_final) == "I"
        and m32._eff_tile((1, 4), ov32_final) == "I"
        and m32._eff_tile((2, 2), ov32_final) == "I"
        and m32._eff_tile((2, 4), ov32_final) == "."
        and res32_ext[0][2][0][3] is False,
        f"ov={ov32_final}, crates={res32_ext[0][2]}",
    )

    # 32b: Glaceon Prism Refraction (cools Lava 'L' behind Prism 'P', then pushes P onto G!)
    g32b = [
        "########",
        "#@..PLG#",
        "########",
    ]
    r32b = solve_level(g32b, [POKE_GLACEON])
    check(
        "32b_glaceon_prism_refraction",
        bool(r32b["solved"])
        and "glaceon_ice_beam" in r32b["reactions_triggered"]
        and "prism_refraction" in r32b["reactions_triggered"],
        str(r32b),
    )
    tested_reactions.update(r32b["reactions_triggered"])  # type: ignore

    missing_tags = sorted(set(ALL_REACTION_TAGS) - tested_reactions)
    check(
        "all_34_reaction_tags_covered",
        len(ALL_REACTION_TAGS) == 34 and len(missing_tags) == 0,
        f"total={len(ALL_REACTION_TAGS)}, missing={missing_tags}",
    )

    print("-" * 60)
    print(f"Tested reactions ({len(tested_reactions)}): {sorted(tested_reactions)}")
    if failures:
        for fmsg in failures:
            print(fmsg, file=sys.stderr)
        return False, sorted(tested_reactions)
    print("ALL UNIT TESTS PASSED 100%!")
    return True, sorted(tested_reactions)


if __name__ == "__main__":
    if "--test" in sys.argv:
        ok, _ = run_unit_tests()
        raise SystemExit(0 if ok else 1)
    print("Usage: python chemistry_engine.py --test")
