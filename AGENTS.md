# Audio Priority Bar (Chinese Enhanced Fork)

Native macOS menu bar audio & Bluetooth priority manager forked from [camguillory/Audio-Priority-Bar](https://github.com/camguillory/Audio-Priority-Bar) (GPL-3.0, upstream base `2d1cb48` / v2.13.3).

## Fork Scope & Key Additions

1. **Custom device aliases (`PriorityStore` / `DeviceRowView`)**: Persistent per-UID device renaming (`Rename…` / `Reset Name`), migrated across USB port changes in `mergePreferences` and cleaned up on `forget`.
2. **Menu bar compact named mode (`MenuBarDevices.bothNamed`)**: Default menu bar display showing input + output icons with width-aware CJK/ASCII short names, pixel-aligned red muted microphone overlay, and a right-click `Show Device Names` toggle.
3. **First-launch active device seeding (`AppModel.seedActiveDevicesIfUnranked`)**: Seeds currently active macOS input/output at #1 on fresh installs so initial enumeration order (e.g. Continuity iPhone Microphone) never hijacks active devices.
4. **Read-only DJI Mic Mini / Mic Mini 2 USB status & battery monitor (`DJIMicFeed` / `DJIMicMonitor`)**: Non-seizing read-only `IOUSBHostInterface` listener (VID `0x2CA3`, PID `0x4011`, interface 6, pipe `0x86`) decoding DUML `0x5B/0x03` pushes; marks unlinked transmitters as `.down` (`Mic unlinked` / `未连发射器`) with 3s drop grace and automatic fallback/return, exposes 7-step battery badges, and fails open on unknown layouts or silence.
5. **Simplified Chinese & English localization (`AppLanguage` / `Localization.swift` / `Localizable.xcstrings`)**: 176 translated strings with instant in-app switching (`Follow System` / `简体中文` / `English`), no restart required.

## Remotes, Build & Verification

- `origin`: `https://github.com/imfangs/Audio-Priority-Bar.git` (default branch `main`)
- `upstream`: `https://github.com/camguillory/Audio-Priority-Bar.git` (upstream branch `develop`)
- Local builds omit `SPARKLE_FEED_URL` (`UpdateChecker.isAvailable == false`) so upstream releases never overwrite fork builds.

```bash
# Core unit tests (Swift Package)
cd AudioPriorityCore && swift test

# App unit tests (Xcode)
xcodebuild -project AudioPriorityBar.xcodeproj -scheme AudioPriorityBar -configuration Debug -derivedDataPath .build/dev -arch arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO test

# Fast single-arch debug build -> dist/AudioPriorityBar-dev.app
./build.sh --dev

# Universal release build -> dist/AudioPriorityBar.app
./build.sh
```

## Current Status (2026-12-18)

- **Verified**:
  - `AudioPriorityCoreTests`: 159/159 passed.
  - `AudioPriorityBarTests`: 216/216 passed (375 tests total).
  - Live hardware verified on DJI Mic Mini 2 USB-C receiver (`VID 0x2CA3 / PID 0x4011`, firmware `02.03.11.00`): unlinked fallback (`mask = 0x0`), linked auto-return (`mask = 0b1`), and battery gauge decoding (`gauge = 1` → `100%`).
  - Universal Release (`arm64 + x86_64`) signed ad-hoc, verified with `codesign --verify --deep --strict`, installed to `/Applications/AudioPriorityBar.app`, and published to GitHub Releases.
