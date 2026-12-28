# System requirements

What Realmsworn needs to run, for the Windows build and the Android APK. Measured on 2026-12-10 against main
4de0dca2 (2.6.2 plus PR 285, the build the next release ships), with Godot 4.7.2.

**Read this first:** no low-end PC or phone was available. Everything was measured in a cloud machine (4 server CPU
cores at 2.3 GHz, no graphics card, Mesa's software Vulkan and OpenGL drivers). Memory, sizes, start-up time, CPU
time per move and which drawing paths work are real measurements. How many frames a given graphics card or phone
draws is **not** measured: those lines are estimates from the engine's own minimums and from the software
renderer's times, and each one says so. The table at the end separates the two.

## Windows PC

| | Minimum | Recommended |
|---|---|---|
| Operating system | Windows 10, 64-bit | Windows 11, 64-bit |
| Processor | 64-bit CPU with SSE4.2, 2 cores (Intel 1st gen Core i3 / AMD FX-4100 or newer) | 4 cores (Intel Core i5-6600 / AMD Ryzen 5 1600 or newer) |
| Memory (RAM) | 4 GB | 8 GB |
| Graphics | Vulkan 1.0 or Direct3D 12 (feature level 12_0): Intel HD Graphics 510 (2015), AMD Radeon R5 (Kaveri), NVIDIA GeForce 600 series or newer | A graphics card with 1 GB of its own memory: NVIDIA GTX 1050 / AMD RX 460 or newer, or any recent integrated graphics |
| Disk space | 3 GB free | 4 GB free |
| Screen | 1280x720 | 1920x1080 |

- **Graphics.** The PC build uses Godot's Forward+ renderer on Vulkan, then Direct3D 12, and on a computer with
  neither it falls back to OpenGL 3.3 (Godot's Compatibility renderer; engine defaults `fallback_to_d3d12` and
  `fallback_to_opengl3` are on). The fallback was checked in the cloud: menu, battle, shop, map and card library draw
  correctly with no errors on software OpenGL. It has not been tried on a real old graphics card, so treat GPUs from
  before about 2015 as "may work".
- **Memory.** The game itself holds about 0.5 GB (measured without graphics). With the pictures loaded into memory,
  as on integrated graphics, the whole process peaked at **1.40 GB** over the menus, champion and card lists, the
  Codex, an adventure map and seven full battles in a row (it levelled off after the fourth battle: 1.39, 1.40, 1.40,
  1.40 GB). About 0.3 GB of that is graphics memory (on a separate graphics card it lives on the card) and about
  0.3 GB is the software Vulkan driver itself, which a real driver mostly does not need. Windows 10 uses about
  2 GB of its own, hence 4 GB minimum.
- **Disk.** The 3.4 Windows zip is about 1,020 MB (pictures, music and sounds are inside it since PR 285) and takes
  about 1.03 GB unpacked (estimate: its pictures and music are already compressed). The in-game updater downloads the
  new zip into the game folder and unpacks it beside the old copy before swapping, so an update briefly needs about
  2.1 GB more. Saves and caches (`%APPDATA%\Realmsworn`) start at about 40 MB and grow with the pictures you look at,
  up to the picture thumbnail cache's cap: 400 MB on a PC, 200 MB on a phone (trimmed at start, oldest first).
- **Processor.** On one 2.3 GHz server core the game starts (content loaded, main menu built) in about 2 seconds,
  a battle move including the redraw takes 11-14 ms (90th percentile 25 ms), and a new battle opens in about 0.15 s.
  Card pictures are decoded on worker threads, so more cores make long lists fill in faster.

## Android phone or tablet

| | Minimum | Recommended |
|---|---|---|
| Android version | Android 7.0 (the APK installs from 7.0, minSdk 24) | Android 9 or newer |
| Processor | 64-bit ARM (arm64-v8a). **32-bit-only phones can't install it** | 64-bit with 3 or more fast cores (Snapdragon 845 / Exynos 9810 class, 2018) or newer |
| Memory (RAM) | 3 GB | 4 GB or more |
| Graphics | OpenGL ES 3.0 (Adreno 306, Mali-T628 or newer) | Vulkan 1.1 (Adreno 505, Mali-G71 or newer) |
| Storage | 600 MB free | 1.2 GB free |
| Screen | Landscape, 16:9 or wider | Landscape, 18:9 to 21:9 |

- **Graphics.** Android uses Godot's Mobile renderer on Vulkan. Godot only picks Vulkan when the phone reports
  Vulkan 1.1 hardware support (Godot checks `FEATURE_VULKAN_HARDWARE_VERSION` 1.1 and level 1); otherwise it falls
  back to OpenGL ES 3.0 (`fallback_to_opengl3`, on by default). Godot itself recommends Android 9 for Vulkan, so
  phones on Android 7 and 8 will usually draw through the OpenGL fallback. That path drew every checked screen
  correctly in the cloud (desktop OpenGL, not a real phone), so older phones should work, slower and untested.
  Settings > Display > **Graphics engine** lets a player pick it on purpose: Standard (Vulkan, the default) or
  Light (OpenGL, Godot's Compatibility renderer), applied from the next start. Light looked the same in every cloud
  check (painted effects, living cards, shaders), drew at the same speed on the software driver and peaked at
  0.90 GB against 1.20 GB (part of that gap is the software Vulkan driver itself). Which is faster on a real phone's
  graphics chip is untested, so it is a choice, not the default.
- **Memory.** The phone layout (phone picture caches: 32 MB card art, 24 MB painted effects) peaked at **1.20 GB**
  in the cloud on the Mobile renderer over the same walk with four more battles in a row (1.41 GB before the
  renderer's upload buffer was capped at 32 MB in PR 291; Godot's default 128 MB buffer held about 115 MB on a phone
  screen with no gain in frame time). Without the battles the walk peaks at 1.05 GB (1.29 GB before the cap). The
  Light engine peaked at 0.90 GB over the walk with battles. About 0.3 GB of the Mobile figures is the software
  Vulkan driver, and the runs used the full-size PC pictures, so expect roughly 0.9-1.1 GB on a real phone
  (estimate). Android closes big apps in the background on 2 GB phones, hence 3 GB minimum.
- **Storage.** APK 91 MB + card art download 382 MB + music download 41 MB (3.4 sizes, the same as 3.3, which brought the painted champion faces; the art was 91 MB until 3.0,
  with blurry champions) = about 515 MB, plus saves and the picture cache (up to 200 MB). An update downloads a new APK
  (about 91 MB) and, when they changed, new packs before the old ones are removed, so keep about 1 GB free; 1.2 GB or
  more leaves room for the cache to grow.
- **The sharper pictures of 3.0.1 and memory.** The same walk over menus, lists, one battle and a map (Mobile renderer
  in software, 2400x1080) with 3.0 and its art, then 3.0.1 and its art: 700 and 711 MB at the start, 1,175 and 1,301 MB
  at the highest, so about 11% more.
- **Without the downloads** the game still plays: cards show without their pictures and only the core music plays.

## How fast it draws (software renderer, for comparison only)

`tools/frame_check.gd` on the cloud's software Vulkan driver (all drawing done by 4 CPU cores):

| Layout | Renderer | Median of 15 screens | Slowest screen | Most draw calls |
|---|---|---|---|---|
| PC 1920x1080 | Forward+ (Vulkan) | 37.9 ms (26 fps) | Shop 76 ms | Shop 1,558 |
| Phone 2400x1080 | Mobile (Vulkan) | 42.4 ms (24 fps) | Shop 66 ms | Shop 1,558 |
| Phone 2400x1080 | Compatibility (OpenGL) | 64.0 ms over 5 screens | Shop 76 ms | |
| Phone 2400x1080, one session | Mobile vs Compatibility (PR 291) | 50.8 ms vs 50.0 ms | Menu 83 ms / Cards 94 ms | |

The game's own CPU work per frame is small (renderer CPU time under 1.5 ms on every screen); almost all of the time
is drawing pixels, which a real graphics chip does many times faster than 4 CPU cores. So any graphics chip that
meets the minimum above should hold 60 frames a second on the PC (estimate). On phones the frame rate is capped at
60 by default (Settings > Display > Frame rate limit), and on a weak phone Painted effects (Light or Off) and Card
motion (Off) in the same tab take load off the graphics chip.

## Measured or estimated

| Figure | How we know |
|---|---|
| Peak memory 1.40 GB (PC), 1.20 GB (phone layout, Mobile renderer, 32 MB upload buffer), 0.90 GB (phone, Light engine), 0.52 GB without graphics | Measured: `tools/memory_walk.gd` (`phone` = phone caches and layout, `battles=N` plays N more whole battles) |
| Memory levels off after 3-4 battles | Measured, 7 battles PC / 4 phone layout |
| 0.9-1.1 GB on a real phone | Estimate (smaller phone pictures, real driver) |
| Light (OpenGL) engine looks and draws the same as Standard | Checked in the cloud (`tools/frame_check.gd`, `tools/anim_frames.gd`, card shots), not on a real phone |
| Thumbnail cache at most 400 MB (PC) / 200 MB (phone) | Set in code (CardWidget.PC_THUMB_MB / PHONE_THUMB_MB), tested |
| Start-up 2 s, 11-14 ms per battle move | Measured on a 2.3 GHz server core, `tools/game_perf.gd` |
| Download and install sizes | Measured from the 2.6.2 release assets and the PR 285 Windows build (762 MB) |
| Unpacked Windows size 0.8 GB | Estimate |
| Windows 10, SSE4.2, Vulkan 1.0 / D3D12, OpenGL ES 3.0 | Godot 4.7 engine minimums (godot-docs `about/system_requirements.rst`) |
| Android 7.0 install, arm64 only, Vulkan 1.1 check | Read from the build: Godot 4.7.2 `minSdk 24`, export_presets.cfg architectures, Godot's Android source |
| OpenGL fallback draws correctly | Checked on software OpenGL in the cloud, not on real old hardware |
| 60 fps on minimum graphics | Estimate from the software-renderer times above |
| 4 GB / 3 GB RAM minimums | Estimate: measured peak plus the operating system's own use |

To re-measure: see the headers of `tools/memory_walk.gd` and `tools/frame_check.gd` (`VK_ICD_FILENAMES` for the
software Vulkan driver, `--rendering-method mobile` for the phone renderer, `gl_compatibility` for the fallback).

## For release notes

Copy this block into a release's notes:

```markdown
### System requirements
**Windows PC:** Windows 10 or 11 (64-bit), a 64-bit CPU with 2+ cores, 4 GB RAM (8 GB recommended), graphics with
Vulkan or DirectX 12 (Intel HD 510 / AMD Radeon R5 / NVIDIA GeForce 600 or newer; older OpenGL 3.3 cards may work),
3 GB free disk space (download about 1 GB).
**Android:** Android 7.0 or newer (9+ recommended) on a 64-bit phone, 3 GB RAM (4 GB recommended), about 1 GB
free storage for the app plus the card art and music downloads. On a weak phone, try Settings > Display >
Graphics engine > Light (OpenGL), applied from the next start.
The game uses about 1.4 GB of memory at most on a PC and about 1.2 GB on a phone layout in our tests. These are measured in the cloud and estimated for real
hardware: if it runs poorly on a machine that meets them, please tell us. Full details: SYSTEM_REQUIREMENTS.md.
```
