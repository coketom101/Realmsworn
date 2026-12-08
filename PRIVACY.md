# Realmsworn Privacy Policy

Last updated: 6 December 2026

Realmsworn is a single-player card game published by Last Bit Of Cola Productions. This policy covers the Windows
version (Microsoft Store and direct download) and the Android version.

## The short version

Realmsworn does not collect, store, send or share any personal information. The game plays fully offline. The
only time it goes online is to look for a newer version of the game, or to download one (or its card pictures,
music and sounds) when you ask it to, and all of that comes from GitHub, where the game is published.

## What goes over the internet, and when

- **Update check.** The Windows download and the Android version ask GitHub (api.github.com) whether a newer
  version of Realmsworn is out: when the game starts and when you open its main menu, at most every ten minutes,
  and when you press Check now. You can turn these automatic checks off in Settings > Updates. The request only names the game and its version; it carries no
  account, no identifier and nothing about you or your saves. The Microsoft Store version never does this (the
  Store updates it).
- **Downloading an update.** Only when you press Update now, the game downloads the new version and its checksum
  list from the game's GitHub release page (github.com and GitHub's download servers). On Android it then opens
  Android's own installer, which asks you to confirm.
- **Card pictures on Android.** Only when you choose Download, the Android version fetches its card picture pack from
  the same release page.
- **Music and sounds.** The Android version and the Windows download fetch their music (and, on Windows, the
  keyword, region and champion sounds) from the same release page when you choose Download. On Windows it is
  also fetched without asking right after you updated the game, when the update brings newer music or you had the
  music before, so an update does not leave the game quieter.
- **Card art on Windows.** The Windows download fetches its card pictures from the same release page when you
  choose Download. After an update the game compares the pictures you have with the new version's list and fetches
  only the changed ones (parts of the same file), without asking. Nothing about you or your pictures is sent: the
  requests name only the file and which bytes of it.

As with visiting any website, GitHub sees your device's internet address when these requests reach it, under
GitHub's own privacy statement. Realmsworn receives nothing from these requests and runs no server of its own.
Without a connection the game works exactly the same; it just cannot update itself.

## What the game does not do

- No account, sign-in or registration.
- No analytics, telemetry, crash reporting or tracking.
- No advertising and no third-party advertising or tracking software.
- No in-app purchases or payments.
- No access to your contacts, location, camera, microphone, photos or other personal files.

## What stays on your device

The game saves your progress, settings and any custom content you create (profiles, adventure saves, custom cards
and content packs) in files on your own device. These files are never sent anywhere. You can delete them at any time
by removing the game's save folder or uninstalling the game:

- Windows: the `Realmsworn` folder in your app data folder (`%APPDATA%\Realmsworn`).
- Android: the app's private storage, removed when you uninstall the app.

If you import a content pack or export one, the game reads or writes only the file you choose.

## Android permissions

- Internet: only for the update check and the downloads above.
- Install apps (REQUEST_INSTALL_PACKAGES): only to hand a downloaded update to Android's installer. Android asks you
  to allow this, and to confirm each install.
- Vibration: used only for touch feedback.

## Stores

If you download Realmsworn from the Microsoft Store, GitHub or another store, that store may collect information
about your download under its own privacy policy. Realmsworn itself receives none of it.

## Children

The game collects no information from anyone, including children.

## Changes

If this policy changes, the new version will be published at this address with a new date.

## Contact

Questions about this policy: open an issue at https://github.com/coketom101/Realmsworn/issues
