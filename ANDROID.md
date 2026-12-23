# Android version

The game runs on Android phones and tablets (Android 7.0 or newer, 64-bit ARM, which is nearly every phone from
2017 on). It is the same game as the desktop version, fully offline, in landscape.

## Install (sideload)
1. Copy `realmsworn-<version>-android.apk` to the phone or tablet (USB cable, Google Drive, e-mail to
   yourself, or download it straight onto the device).
2. Open the file on the device. Android asks to allow installs from that app (Files, Drive, Chrome, ...): allow it
   for that app, go back and tap Install. Play Protect may warn that the app is from an unknown developer: tap
   "More details" then "Install anyway". From the release after 0.34 the APK is a release build (not debuggable),
   which Play Protect trusts more; see docs/SECURITY_WARNINGS.md for why the warning appears and how to report it.
3. Card pictures (since 0.39) are a separate download, so the APK stays under 100 MB: on the first start the main
   menu shows a CARD ART panel. Tap **Download** (about 40 MB, from the same GitHub release page; the only time the
   game uses the internet), or download `realmsworn-<version>-phone-art.pck` from the release page yourself and tap
   **Install from file**. Until then cards show drawn art; everything else works the same.
   The full soundtrack (from the release after 2.3) is a download too: after the card art the menu shows a MUSIC panel (about 40 MB,
   `realmsworn-<version>-phone-music.pck`). Until then the game plays its core tracks (one for each moment).
4. Open "Realmsworn" from the app drawer (called "Path of Champions" before 0.35; the package id com.pathofchampions.offline and the signing key stay the same, so a new build installs over the old one and keeps your saves).

Updating: from the first version with in-game updates, the main menu says when a new version is out (Settings >
Updates can check by hand). Tap Update now: the game downloads the new APK, checks it against the release's
SHA256SUMS.txt and opens Android's installer. The first time, Android asks to allow "Install unknown apps" for
Realmsworn: allow it, come back and tap Install update again. You can still install a newer APK over the old one by
hand. Every build is signed with the same key (tools/android/debug.keystore), so updates keep your saves.
Uninstalling the app deletes its saves.

## Touch controls
- Tap: what a mouse click does (play a card, select an attacker, press a button).
- Long-press (hold about half a second): what hovering does with a mouse. In battle it shows the enlarged card with
  its keyword boxes and details, without playing it. On other screens it shows the details panel and the tooltip.
- Drag a list to scroll it, even when the drag starts on a button. Drag nodes in the studio graph editors as with a mouse.
- The Android back gesture or button closes a popup or tooltip, otherwise it presses the screen's Back button.
  On the main menu it does nothing (use the Home gesture to leave the game).

## Where things are on the device
- Saves, the custom studio pack, installed packs and their backups live in the app's private storage (`user://`),
  exactly as on Windows.
- Installing a pack: Packs > Browse opens Android's file picker; pick the pack's .json file (for example from
  Downloads), then press Install.
- The card art is a separate file (see "Card art pack" below), kept in the app's storage once installed. Drop-in art (user://art) cannot be reached on Android without a file manager
  that can open app storage, so custom pictures come through packs instead.

## Build it yourself
The GitHub Actions job "Android build" (.github/workflows/build-android.yml) builds the APK on every pull request
and on main; download it from the run's "android-apk" artifact. Locally:

    tools/android/build_apk.sh build/android/realmsworn-android.apk

needs Godot 4.7.2 with its export templates, JDK 17 and an Android SDK with build-tools and platform-tools (set
in Godot's editor settings: Export > Android). The script stages a copy of the project in build/android_stage (so
the art folder is imported as textures; see tools/android/stage_project.py), imports it and exports the
"Android" preset from export_presets.cfg.

The staging step shrinks pictures for phones (since 3.0.1: champions 704 px wide at quality 60, other cards 352,
relics 320, items and powers 256 at quality 55, whole-screen paintings 960-2048 at quality 65; keyword icons lossless;
pack images become lossy with a 640 px limit), which needs Pillow (`pip install pillow`). The widths follow how big the
game draws each kind on a 1080p phone (`tools/phone_art_sizes.gd` lists pictures drawn bigger than their file). They make
a phone art pack of about 291 MB (Thomas chose sharp pictures over a small download, 2026-12-23; it was 91 MB in 3.0);
the build prints a warning when the pack passes ART_PACK_WARN_MB (330). The game finds imported pictures with ResourceLoader
(ArtFolder.is_imported). 0.31 packed them as plain "keep" files instead and a real phone showed no art at all. Pass `--full-art` to
stage_project.py to keep the full pictures.

No Android SDK (the cloud build environment cannot reach dl.google.com)? `tools/android/make_mini_sdk.sh <dir>` makes
a tiny stand-in: an apksigner built on apksig 2.3.0 from Maven Central (v2 signing only, fine for minSdk 24) and a
stub adb. Point export/android/android_sdk_path at `<dir>` and build as above; any JDK 17+ works. Release 0.31 was
built this way. Prefer a real SDK (or the CI artifact) when you have one.

## Card art pack (2026-12-06)
The APK had reached about 96 MB with the art inside, and the gameplay overhaul adds more pictures, so
`build_apk.sh` (default `ART=split`) builds two files:
- the APK without the art folders (keyword icons stay in), carrying `res://art_pack.json`: the art pack's file name,
  size, SHA-256, download address (`https://github.com/coketom101/Realmsworn/releases/download/v<version>/<file>`,
  base set by `ART_URL_BASE`) and `art_id` (a hash of the art files and phone sizes, tools/android/stage_project.py
  art_id: same art, same id, so an update without new art asks for nothing);
- `realmsworn-<version>-phone-art.pck` beside it (ART_PCK to put it elsewhere): a Godot resource pack made by
  tools/android/make_art_pack.gd with PCKPacker. Since 2026-12-11 it holds each picture as a plain WebP file
  (stage_project.py writes them with Pillow at the phone width, quality WEBP_QUALITY, method WEBP_METHOD 6, in
  .gdignore'd folders so Godot does not import them) and the game reads them with FileAccess (ArtFolder.load_image),
  as the PC build reads its art folder. Godot's own imports (an .import file plus a texture) came to about 1.16 x the
  size of the same pictures as WebP files plus 0.5 kB each: the switch took the pack from 97.7 MB to about 78 MB with
  the same widths and quality. Keyword icons, which stay in the APK, and `ART=inside` builds still use imports.

In the game (src/content/art_pack.gd, src/ui/art_download.gd): the main menu's CARD ART panel downloads the pack
in pieces of 16 MB (progress, Cancel; a piece that breaks off is tried again, and finished pieces are kept, so a stopped
download goes on where it was, even after closing the game) or installs a picked file; either way the file must match the APK's SHA-256
exactly (nothing else is ever mounted), then it is copied to `user://realmsworn-art-<art id>.pck`, recorded in
`user://art_pack.json` and mounted with `ProjectSettings.load_resource_pack`. Every start mounts it again before
anything loads art. After an update with new art the old pack keeps working and the panel offers the new one
("NEW CARD ART"). "Later" hides the panel until the next start. The APK asks for the INTERNET permission for this
download only. `ART=inside` builds the old single APK (release.yml's scripts do that automatically for refs older
than this change). The CI "Android build" artifact holds both files; release.yml publishes both, with SHA256SUMS.

## Music pack (2026-12-07)
The ElevenLabs music took the APK to about 93 MB, so the music is split the same way (default `MUSIC=split`):
assets/music/core stays in the APK (one track for every moment: menu, map, battle, boss, final boss, victory, defeat,
shop, healer; about 4 MB on a phone) and every other music folder goes in `realmsworn-<version>-phone-music.pck`
(MUSIC_PCK to put it elsewhere), made by tools/android/make_art_pack.gd with the music root
(`-- <out.pck> core res://assets/music`). The APK carries `res://music_pack.json` (`music_id` hashes the packed
tracks' source files and the phone encoding, stage_project.py music_id). src/content/music_pack.gd installs and
mounts it like the art (shared code in src/content/phone_pack.gd; `user://realmsworn-music-<id>.pck`,
`user://music_pack.json`), before the music library is made. Without it MusicLibrary.available() leaves out every
base track whose file is not in the build, so every pool and region falls back to the core tracks. The menu offers
it after the card art (MUSIC panel, one notice at a time); main.music_download is an ArtDownload with
`pack = MusicPack`. `MUSIC=inside` keeps all the music in the APK. release.yml and the CI artifact carry the file.

## Signing
build_apk.sh exports a release APK (APK_MODE=debug for a debuggable one) signed with the committed key
(tools/android/debug.keystore, alias androiddebugkey, password android; also used as the release keystore unless
GODOT_ANDROID_KEYSTORE_RELEASE_* name another). It is committed on purpose so that every build installs over the
last one. Changing it breaks updates over old installs unless it is done with v3 key rotation: read
docs/SECURITY_WARNINGS.md and ask Thomas first. It is fine for sideloading; a Play Store
release would need a private release key, which must never be committed.
