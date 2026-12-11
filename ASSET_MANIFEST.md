# Flip Flock — Game Asset Inventory (ASSET_MANIFEST)

| Field | Value |
|---|---|
| Document | ASSET_MANIFEST.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue — **no assets exist in the repository yet**; this is a required-asset specification |
| Primary source | GDD v1.0 §7 (art direction), §8 (animation/audio), §7.7 (asset checklist), §15 (accessibility) |
| Related | [TDD.md](TDD.md) · [FSD.md](FSD.md) · [roadmap.md](roadmap.md) |

## 1. Purpose

Centralized inventory of every visual, audio, and animation asset required to build and ship the MVP, with Godot import settings and integration rules. Because the repository currently contains **zero** game assets, every entry is `MISSING` (required) or `PLACEHOLDER` (temporary) — this manifest is the specification the artist (or asset generator) must satisfy, not a record of existing files. Nothing may be marked `INTEGRATED` without repository evidence ([AGENTS.md](AGENTS.md) honesty rule).

## 2. Asset Naming Conventions

Source GDD §7.7: `category_name_variant_frame.png`, e.g., `bird_std_idle_0.png`. Categories: `bird_`, `skin_`, `cell_`, `board_`, `tile_`, `obstacle_`, `ui_`, `fx_`, `world_`, `tutorial_`, `share_`. Audio: `sfx_<event>` (GDD §8.3), `music_<context>`, `sting_<event>` (§8.4). No spaces, lowercase, snake_case; runtime rotation of a single sprite replaces directional variants (e.g., one-way tile rotated at runtime, GDD §7.5).

## 3. Directory Structure

```text
res://assets/
  sprites/        # board entities, birds, badges, skins (atlas-packed on import)
  ui/             # buttons, icons, panels, stars, coach cards, logo, world thumbs
  fx/             # particle sprites: feathers, confetti, arcs, rings, puffs
  audio/
    music/        # menu/gameplay loops, win sting (OGG)
    sfx/          # 10 named SFX (OGG mono 44.1 kHz)
  fonts/          # Nunito + Noto fallback chain
```

Source art (SVG/AI) is authored vector and exported at 2× target size; board entities 512 px base, UI 256–512, FX 128–256; everything packs into a single 2048×2048 atlas on import (GDD §7.7, §14.4).

## 4. Asset Categories

**Visual:** bird sprites, direction/mechanic indicators, board/cell backgrounds, one-way tile, obstacle, UI icons/buttons/panels/dialogs, world banners, level-select elements, particle FX. **Animation:** bird idle, escape, rotation, blocked shake, rotation wave, board/win transitions, star pops, UI transitions, deadlock feedback. **Audio:** music loops + win sting, 10 SFX (escape, rotate, blocked, win, star, tap, button, undo, hint, token). All animation specs and audio characters are in GDD §8.1, §8.3–8.4 and are cross-referenced per entry below.

## 5. Asset Inventory

Status legend: `MISSING` (required, not yet produced) · `PLACEHOLDER` (temporary stand-in) · `INTEGRATED` (verified in repo — none at initial issue). Import settings abbreviations: TC = texture compression lossless, filter on, mipmaps off for UI; OGG = Ogg Vorbis import.

### 5.1 Visual — board entities

| Asset ID | Asset name | Category | File path | Format | Res/Duration | Scene usage | Import settings | Status |
|---|---|---|---|---|---|---|---|---|
| ASSET-001 | bird_std_body + idle 2 frames + blink | Bird sprite | assets/sprites/bird_std_body.png (+idle_0/1, blink) | PNG | 512 | BirdView (single source sprite; skins via tint, GDD §7.3) | TC, filter, no mips | MISSING |
| ASSET-002 | bird_badge_locked | Mechanic badge | assets/sprites/bird_badge_locked.png | PNG | 256 | BirdView top-right badge (Slate padlock) | TC | MISSING (v1.1) |
| ASSET-003 | bird_badge_double | Mechanic badge | assets/sprites/bird_badge_double.png | PNG | 256 | BirdView badge (Lavender twin chevron) | TC | MISSING (v1.2) |
| ASSET-004 | bird_badge_dial | Mechanic badge | assets/sprites/bird_badge_dial.png | PNG | 256 | Compass dial ring (Lavender) | TC | MISSING (v1.3) |
| ASSET-005 | skin tints ×4 (Classic Sky/Coral/Mint/Lavender) | Skin tint maps | assets/sprites/skin_*.png | PNG | 64 | runtime modulate sources (GDD §7.3) | TC | MISSING (v1.0: Classic only) |
| ASSET-006 | cell_bg / cell_alt | Grid tiles | assets/sprites/cell_*.png | PNG | 512 | BoardView checker, 4% tint diff (GDD §7.5) | TC, 9-slice not needed | MISSING |
| ASSET-007 | board_panel | Board background | assets/sprites/board_panel.png | PNG | 512 | cream rounded card, 9-slice, 8% radius, soft 8 px shadow 12% | TC, 9-slice | MISSING |
| ASSET-008 | tile_one_way | One-way tile | assets/sprites/tile_one_way.png | PNG | 256 | Lavender chevron floor, 40% opacity, runtime-rotated ×4 (GDD §7.5) | TC | MISSING (v1.2) |
| ASSET-009 | obstacle_cloud | Solid obstacle | assets/sprites/obstacle_cloud.png | PNG | 256 | Warm Sand puff cloud, 30% darker outline, 92% cell (GDD §7.5) | TC | MISSING (v1.2) |

### 5.2 Visual — UI

| Asset ID | Asset name | Category | File path | Format | Res | Scene usage | Import settings | Status |
|---|---|---|---|---|---|---|---|---|
| ASSET-010 | ui_btn_primary | Button (9-slice) | assets/ui/ui_btn_primary.png | PNG | 512 | coral pill CTA | TC, 9-slice | MISSING |
| ASSET-011 | ui_btn_round | Button (round) | assets/ui/ui_btn_round.png | PNG | 512 | 96 px circles (undo/restart/pause) | TC | MISSING |
| ASSET-012 | ui_icon_pause / hint / undo / restart / settings | UI icons | assets/ui/ui_icon_*.png | PNG | 256 | Charcoal strokes (GDD §7.7) | TC | MISSING |
| ASSET-013 | ui_star_full / ui_star_empty | Stars | assets/ui/ui_star_*.png | PNG | 256 | Butter + outline (GDD §7.2) | TC | MISSING |
| ASSET-014 | ui_panel | Panel (9-slice) | assets/ui/ui_panel.png | PNG | 512 | modals | TC, 9-slice | MISSING |
| ASSET-015 | coach_card | Coach card (9-slice) | assets/ui/coach_card.png | PNG | 512 | coach marks (GDD §6.5) | TC, 9-slice | MISSING |
| ASSET-016 | logo_mark | Logo | assets/ui/logo_mark.png | PNG | 512 | splash + menu; flips 90° per 400 ms (GDD §6.1) | TC | MISSING |
| ASSET-017 | world_thumb ×8 | World banners | assets/ui/world_thumb_*.png | PNG | 512 | Level Select world tabs/banners | TC | MISSING (v1.0: W1–W2) |
| ASSET-018 | tutorial_hand / tutorial_arrow | Coach visuals | assets/ui/tutorial_*.png | PNG | 128 | pointing hand + arrow (GDD §6.5) | TC | MISSING |
| ASSET-019 | share_card_frame | Share frame | assets/ui/share_card_frame.png | PNG | 1080×1350 | solution share (GDD §9.8) — **deferred per DEC-008** | TC | MISSING (v1.1) |

### 5.3 Visual — FX (particle sprites)

| Asset ID | Asset name | File path | Format | Res | Scene usage | Import settings | Status |
|---|---|---|---|---|---|---|---|
| ASSET-020 | fx_feather ×3 | assets/fx/fx_feather_*.png | PNG | 128–256 | escape trails (8 per escape, palette colors, gravity 200 px/s², life 500 ms — GDD §7.6) | TC | MISSING |
| ASSET-021 | fx_confetti | assets/fx/fx_confetti.png | PNG | 256 | win: 12 confetti feathers (GDD §7.6) | TC | MISSING |
| ASSET-022 | fx_arc | assets/fx/fx_arc.png | PNG | 256 | Lavender rotation arc flash (GDD §7.6) | TC | MISSING |
| ASSET-023 | fx_ring | assets/fx/fx_ring.png | PNG | 256 | selection ring (Mint, 2 px) + hint pulse (Post-MVP) | TC | MISSING |
| ASSET-024 | fx_puff | assets/fx/fx_puff.png | PNG | 128 | blocked: 2 gray puff motes (GDD §7.6) | TC | MISSING |

### 5.4 Audio

| Asset ID | Asset name | File path | Format | Length | Trigger (GDD §8.3) | Import settings | Status |
|---|---|---|---|---|---|---|---|
| ASSET-030 | sfx_tap | assets/audio/sfx/sfx_tap.ogg | OGG mono 44.1 kHz | 60 ms | bird touched | OGG, SFX bus, −12 LUFS | MISSING |
| ASSET-031 | sfx_escape | .../sfx_escape.ogg | OGG | 280 ms | bird escapes (band-passed whoosh) | OGG | MISSING |
| ASSET-032 | sfx_rotate | .../sfx_rotate.ogg | OGG | 180 ms | wave applied (2-note pluck, 1–3 voices by wave size) | OGG | MISSING |
| ASSET-033 | sfx_blocked | .../sfx_blocked.ogg | OGG | 100 ms | failed escape (low thud + tick) | OGG | MISSING |
| ASSET-034 | sfx_win | .../sfx_win.ogg | OGG | 1.2 s | level complete (marimba fanfare) | OGG | MISSING |
| ASSET-035 | sfx_star | .../sfx_star.ogg | OGG | 120 ms | each star pop (ascending ticks) | OGG | MISSING |
| ASSET-036 | sfx_button | .../sfx_button.ogg | OGG | 30 ms | UI button | OGG | MISSING |
| ASSET-037 | sfx_hint | .../sfx_hint.ogg | OGG | 250 ms | hint activation — Post-MVP (v1.1) | OGG | MISSING (v1.1) |
| ASSET-038 | sfx_undo | .../sfx_undo.ogg | OGG | 200 ms | undo (reverse swoosh) | OGG | MISSING |
| ASSET-039 | sfx_token | .../sfx_token.ogg | OGG | 150 ms | reward granted — Post-MVP | OGG | MISSING (v1.1) |
| ASSET-040 | music_menu | assets/audio/music/music_menu.ogg | OGG stereo | 60 s loop | Main Menu (84 BPM marimba + pad, GDD §8.4) | OGG loop, Music bus | MISSING |
| ASSET-041 | music_game | assets/audio/music/music_game.ogg | OGG stereo | 90 s loop | Gameplay (92 BPM arpeggio + shaker; melody layer ducks −6 dB in resolution windows — bus side-chain, GDD §8.4) | OGG loop, Music bus | MISSING |
| ASSET-042 | sting_win | assets/audio/music/sting_win.ogg | OGG | 3 s | replaces loop on Level Complete | OGG | MISSING |

### 5.5 Fonts

| Asset ID | Asset name | Path | Format | Usage | Status |
|---|---|---|---|---|---|
| ASSET-050 | Nunito (regular/bold) | assets/fonts/ | TTF/WOFF2 | H1 44 px, H2 34, body 30, caption 24 (GDD §6.0) | MISSING |
| ASSET-051 | Noto Sans fallback | assets/fonts/ | TTF | fallback chain for launch scripts (GDD §15.5) | MISSING |

## 6. Import Settings

- Textures: PNG → lossless compression (crisp UI, GDD §14.4), filter on, mipmaps off; 9-slice where marked; atlas-packed into a single 2048×2048 (GDD §7.7) — no uncompressed strays (GDD §19.3).
- Audio: all SFX mono OGG 44.1 kHz, peak-normalized to −12 LUFS on the SFX bus (GDD §8.3); music OGG loops with loop points; all streams preloaded at boot (GDD §8.5) — pooled playback, no per-frame allocation.
- Contrast check: any skin/theme asset is verified by the import-time contrast script (readability of beak/eye/badges ≥3:1) — rejected if it would obscure direction/mechanic cues (GDD §9.6, §11.5).

## 7. Texture Configuration

Atlas: 2048×2048, lossless, single atlas for all sprites (GDD §14.4). Board entities authored 512 base; badges/tiles/obstacles 256; FX 128–256; UI 256–512; logo/world thumbs 512; export at 2× target (GDD §7.7). Cell/board use 9-slice panels as marked. No directional sprite variants — direction is geometry + runtime rotation (GDD §7.3–7.5).

## 8. Audio Configuration

Buses: Master / Music / SFX (GDD §12.3). Defaults music 70% / SFX 80% persisted in settings (GDD §8.5). Ducking: gameplay melody layer −6 dB during resolution windows, implemented in the audio bus (side-chain), not code (GDD §8.4). Every audio cue has a visual twin (GDD §8.3) — the game is fully playable muted.

## 9. Animation References

All animations are 2D tweens (no skeletal rigs, GDD §7.1). Authoritative inventory with triggers/durations/easing: GDD §8.1 (14 animations). Assets they consume: bird body/badges (ASSET-001..004), FX (ASSET-020..024), stars (ASSET-013), UI transitions. Sprite-sheet frames: bird idle 2 frames + blink (ASSET-001); no other frame sequences exist — rotation/shake/escape are single-sprite transforms.

## 10. Scene Usage

BirdView: ASSET-001 (+005 tint), badges 002–004. BoardView: ASSET-006/007, tile/obstacle 008/009. Gameplay HUD: ASSET-011/012. Level Select: ASSET-013/017. Overlays: ASSET-010/014/015/018. Splash/Menu: ASSET-016. FX layer: ASSET-020–024. Audio: ASSET-030–042 across all screens per GDD §8.3–8.4 triggers.

## 11. Asset Dependencies

Assets block these milestones ([roadmap.md](roadmap.md)): P5 needs board/bird/UI-core assets (at least placeholders); P7 (polish) requires ALL `MISSING (v1.0)` entries integrated; P9 store assets need logo + screenshots (not listed here — store listing kit is a P9 deliverable). Post-MVP releases need only the assets tagged with their version (v1.1+).

## 12. Missing Assets

At initial issue: **all 40+ entries are MISSING** (no asset files exist in the repository). MVP-critical set: ASSET-001, 005 (Classic tint), 006, 007, 010–018, 020–024, 030–036, 038, 040–042, 050–051. Explicitly NOT required for MVP: badges 002–004 (entity content debuts later), tile/obstacle 008–009, hint/token SFX, share frame 019.

## 13. Placeholder Policy

Until P7, `PLACEHOLDER` assets are permitted under strict rules: flat colored rectangles with correct dimensions/9-slice, Unicode-arrow direction indicators (≥3:1 contrast), gray-box UI, silence or beeps for audio. Placeholders MUST NOT ship in any store build (P8 gate verifies), and every placeholder in the repo must carry a TODO linking its ASSET-ID. Real implementations must never be replaced by permanent placeholders ([AGENTS.md](AGENTS.md) prohibition).

## 14. Licensing and Attribution

All shipped assets MUST be (a) original work-for-hire/self-made, or (b) CC0/public-domain, or (c) covered by a recorded commercial license with evidence stored in `assets/LICENSES.md`. **No claim of commercial usability may be made without evidence** — attribution and license notes are mandatory manifest columns at integration time. Fonts: Nunito (OFL) and Noto (OFL) satisfy these rules; record their licenses when added.

## 15. Asset Validation Checklist

- [ ] Every `MISSING (v1.0)` entry exists at the right path with the right name before P8.
- [ ] All textures atlas-packed; no uncompressed strays; no off-palette colors (GDD §19.3).
- [ ] Direction readability: beak/eye/wing alone, with glyphs toggle working (GDD §19.3).
- [ ] Badges shape-accurate, never color-only (GDD §19.3).
- [ ] Audio: 10 SFX + 2 loops + sting at correct triggers, buses configured, −12 LUFS SFX.
- [ ] Contrast script passes on every integrated skin/theme.
- [ ] Licenses recorded with evidence; no unlicensed asset shipped.
- [ ] No PLACEHOLDER status remains at release tags (except documented dev-only fixtures).
