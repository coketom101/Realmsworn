"""Champion items of the 63 new champions (2026-12-07), one each, written with the champion's kit in
tools/champions63/b*_*.py."""
import champions63
from .kit import item

FOLDERS = {"expansion1": "content/packs/expansion1", "beyond": "content/packs/beyond"}


def items():
    out = {}
    for pack, rows in champions63.items().items():
        folder = FOLDERS.get(pack, "content/packs/" + pack)
        for d in rows:
            d = dict(d)
            cid = d.pop("champion_id", None)
            slug, name, rarity, slots, text, look, arch = (d.pop(k) for k in ("slug", "name", "rarity", "slots", "text", "look", "arch"))
            out.setdefault(folder, []).append(item(pack, slug, name, rarity, slots, text, look, arch, champions=[cid] if cid else None, **d))
    # subtype items of the new Worlds Beyond sets (tools/champions63/*_set_extras.py `items`)
    for d in champions63.set_rows("items"):
        d = dict(d)
        pack = d.pop("pack")
        args = [d.pop(k) for k in ("slug", "name", "rarity", "slots", "text", "look", "arch")]
        out.setdefault(FOLDERS.get(pack, "content/packs/" + pack), []).append(item(pack, *args, **d))
    return out
