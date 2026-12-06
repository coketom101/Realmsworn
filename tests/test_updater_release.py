"""The in-game updater (src/update/updater.gd) finds its downloads on the GitHub release by name and checks them
against SHA256SUMS.txt. These tests keep the release workflow and the updater agreeing on those names."""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def test_release_publishes_what_the_updater_downloads():
    release = _read(".github/workflows/release.yml")
    updater = _read("src/update/updater.gd")
    assert "realmsworn-${{ inputs.version }}-android.apk" in release
    assert "realmsworn-*-windows.zip" in release
    assert '"realmsworn-%s-windows.zip"' in updater and '"realmsworn-%s-android.apk"' in updater
    # every published file is in the checksum list the updater reads
    assert "sha256sum realmsworn-* > SHA256SUMS.txt" in release
    assert 'const SUMS_FILE = "SHA256SUMS.txt"' in updater
    # tags are v<version>, which parse_release requires
    assert re.search(r'gh release create "v\$v"', release)


def test_windows_zip_layout_matches_the_applier():
    """The zip has one top folder with Realmsworn.exe and Realmsworn.pck in it (Updater.zip_top/check_unpacked)."""
    build = _read("tools/windows/build_windows.sh")
    assert 'NAME="realmsworn-${VERSION}-windows"' in build
    assert '"$DIR/Realmsworn.exe"' in build
    assert 'zip -qr "$NAME.zip" "$NAME"' in build


def test_updater_points_at_this_repository():
    updater = _read("src/update/updater.gd")
    assert 'const OWNER_REPO = "coketom101/Realmsworn"' in updater
