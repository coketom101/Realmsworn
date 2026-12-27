"""tools/windows/pc_art_count.py: the Windows build knows how many pictures it came with, and its zip holds no
useless files."""
import importlib.util
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _tool():
    spec = importlib.util.spec_from_file_location("pc_art_count", os.path.join(ROOT, "tools/windows/pc_art_count.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def test_counts_pictures_only(tmp_path):
    (tmp_path / "cards").mkdir()
    for name in ["a.webp", "b.jpg", "a.webp.import", "LICENSES.md"]:
        (tmp_path / "cards" / name).write_text("x")
    (tmp_path / "README.txt").write_text("x")
    assert _tool().count(str(tmp_path)) == {"cards": 2}


def test_import_files_and_too_many_files_stop_the_build(tmp_path):
    tool = _tool()
    (tmp_path / "a.webp").write_text("x")
    assert tool.problems(str(tmp_path)) == []
    (tmp_path / "a.webp.import").write_text("x")
    assert len(tool.problems(str(tmp_path))) == 1
    tool.MOST_FILES = 1
    assert len(tool.problems(str(tmp_path))) == 2


def test_the_build_keeps_its_output_away_from_the_importer_and_checks_the_folder():
    with open(os.path.join(ROOT, "tools/windows/build_windows.sh"), encoding="utf-8") as f:
        build = f.read()
    assert build.index('touch "$OUT/.gdignore"') < build.index("--import") < build.index("--export-release")
    assert build.index("pc_art_count.py write") < build.index("--export-release")
    assert build.index("pc_art_count.py check") < build.index("zip -qr")


def test_every_picture_of_the_project_leaves_room():
    n = sum(len(files) for _, _, files in os.walk(os.path.join(ROOT, "art")))
    assert n < _tool().MOST_FILES
