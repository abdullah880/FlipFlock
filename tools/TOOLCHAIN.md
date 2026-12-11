# Toolchain pin record — DEC-001 [PROPOSED — pending designer ratification]

All toolchain artifacts are pinned by SHA-256 and kept OUT of git (`.godignore`d
under `tools/`); CI re-downloads and verifies the hashes on every run.

## Engine

| Artifact | Version | SHA-256 |
|---|---|---|
| Godot editor (Linux x86_64) | 4.3.stable.official.77dcf97d8 | `7de56444b130b10af84d19c7e0cf63cf9e9937ee4ba94364c3b7dd114253ca21` |
| Export templates (.tpz) | 4.3-stable | `f5f10dbaf56a7908349e64b94ea8c2c93c2cc11fb1014c9565b68a2bb437b922` |

Source: https://github.com/godotengine/godot/releases/tag/4.3-stable

## Test framework

| Artifact | Version | SHA-256 |
|---|---|---|
| GUT | 9.3.0 | `46322ce7a643210672fac6a26544f100339b7941f0abd9d4930d3ec898eb29a6` |

Source: https://github.com/bitwes/Gut/archive/refs/tags/v9.3.0.tar.gz
License: MIT (addons/gut/LICENSE.md — vendored into the repo).

## Android build chain (local dev/export only; not committed)

| Artifact | Version |
|---|---|
| Android cmdline-tools | 11076708 |
| Android platform | android-34 |
| Android build-tools | 34.0.0 |
| Temurin JDK (gradle builds) | 17.0.13+11 — SHA-256 `8682892fc02965930b9022c066fa164dd6f458ef4a5dc262016aa28333b30f49` |

## Test gate command (TDD §23 / TEST_PLAN §22)

```bash
godot --headless --path . -s tests/run_all.gd   # exit 0 = all green, 1 = failure
```

Verified locally 2026-12-11: 21/21 foundation tests pass (exit 0); a deliberate
failing probe produced exit 1 (harness failure-path check, log recorded in
DEVELOPMENT_LOG.md).

## Android export dry-run (TASK-005 evidence)

```bash
HOME=$PWD/.godot-home JAVA_HOME=$PWD/tools/jdk-17.0.13+11 \
ANDROID_HOME=$PWD/tools/android-sdk \
./tools/godot/godot --headless --path . --export-release "Android" build/flipflock.aab
```

Result 2026-12-11: exit 0; `build/flipflock.aab` (23.9 MB) — valid AAB with
arm64-v8a libs. Manifest audit: sole permission `android.permission.VIBRATE`;
no INTERNET / network permission (FR-041 offline posture); portrait locked.
NOTE: signed with a LOCAL DEV keystore under `.godot-home/` — store release
signing happens in Phase 9 with real credentials (never committed).

## Environment caveats (honest limitations)

- iOS export preset is authored but NOT verified: no macOS/Xcode in this
  environment (master prompt §6.4 prohibits claiming iOS verification).
- No physical devices: on-device install/boot (TASK-007) cannot be executed here.
- `tools/` (binaries, SDK, JDK) is git-ignored; only this record is committed.
