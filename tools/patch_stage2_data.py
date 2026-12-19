"""Apply the stage 2 gameplay configuration to the existing JSON data."""

import json
import os
from pathlib import Path
import re
from tempfile import NamedTemporaryFile


DATA_DIR = Path(__file__).resolve().parents[1] / "game" / "data"
MASTER_PLATE = {
    "enabled": True,
    "craft_material_cost": 3,
    "replica_material_cost": 2,
    "max_copies": 6,
}
CUSTOMER_SPRITES = ("cust_fire", "cust_ice", "cust_rich", "cust_gag", "cust_rookie")
THEMES = {
    "forest": {
        "name": "迷雾森林",
        "difficulty_mult": 1.0,
        "reward_mult": 1.0,
        "floor_prefix": "floor",
        "wall_prefix": "wall",
    },
    "mine": {
        "name": "水晶矿洞",
        "difficulty_mult": 1.3,
        "reward_mult": 1.45,
        "floor_prefix": "mine_floor",
        "wall_prefix": "mine_wall",
    },
}
IMPLEMENTED_AFFIXES = {"programmer", "product_manager", "mushroom_lover", "bold_werewolf"}
JSON_TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|[{}\[\],:]|[^\s{}\[\],:"]+')


def update_cards(data):
    data.setdefault("forge_rules", {})["enable_dangerous_reforge"] = True
    data.setdefault("master_plate", {}).update(MASTER_PLATE)


def update_shop(data):
    archetypes = data["customer_archetypes"]
    if isinstance(archetypes, dict):
        archetypes = list(archetypes.values())
    if not isinstance(archetypes, list) or len(archetypes) != len(CUSTOMER_SPRITES):
        raise ValueError("customer_archetypes must contain the five stage 2 customers")
    for archetype, prefix in zip(archetypes, CUSTOMER_SPRITES):
        archetype["sprite_prefix"] = prefix


def update_combat(data):
    themes = data.setdefault("themes", {})
    for key, config in THEMES.items():
        themes.setdefault(key, {}).update(config)


def update_json(source, update):
    bom = "\ufeff" if source.startswith("\ufeff") else ""
    body = source[len(bom):]
    data = json.loads(body)
    before = json.dumps(data, ensure_ascii=False, indent=2)
    update(data)
    after = json.dumps(data, ensure_ascii=False, indent=2)
    if before == after:
        return source

    newline = "\r\n" if "\r\n" in body else "\n"
    return bom + after.replace("\n", newline) + newline


def update_affixes(source):
    """Replace just the target boolean tokens, preserving all original text."""
    bom_size = 1 if source.startswith("\ufeff") else 0
    json.loads(source[bom_size:])
    tokens = list(JSON_TOKEN.finditer(source, bom_size))
    scopes = []
    found = set()
    edits = []

    for index, match in enumerate(tokens):
        token = match.group()
        if token == "{":
            scopes.append({})
        elif token == "[":
            scopes.append(None)
        elif token == "]":
            scopes.pop()
        elif token == "}":
            fields = scopes.pop()
            affix = fields.get("id")
            if affix is None or not affix.group().startswith('"'):
                continue
            affix_id = json.loads(affix.group())
            if affix_id not in IMPLEMENTED_AFFIXES:
                continue
            if affix_id in found:
                raise ValueError(f"Duplicate affix id: {affix_id}")
            found.add(affix_id)
            flag = fields.get("implemented")
            if flag is None or flag.group() not in ("true", "false"):
                raise ValueError(f"Affix {affix_id} has no boolean implemented field")
            if flag.group() == "false":
                edits.append(flag.span())
        elif scopes and scopes[-1] is not None and token.startswith('"'):
            if tokens[index + 1].group() == ":":
                field = json.loads(token)
                if field in ("id", "implemented"):
                    scopes[-1][field] = tokens[index + 2]

    missing = IMPLEMENTED_AFFIXES - found
    if missing:
        raise ValueError(f"Missing affix ids: {', '.join(sorted(missing))}")
    for start, end in sorted(edits, reverse=True):
        source = source[:start] + "true" + source[end:]
    return source


def replace_file(path, data):
    with NamedTemporaryFile(dir=path.parent, prefix=path.name + ".", delete=False) as temp:
        temp_path = Path(temp.name)
        try:
            temp.write(data)
            temp.close()
            os.replace(temp_path, path)
        finally:
            temp_path.unlink(missing_ok=True)


def main():
    config_updates = (
        ("cards.json", update_cards),
        ("shop_config.json", update_shop),
        ("combat_config.json", update_combat),
    )
    pending = {}
    for filename, update in config_updates:
        path = DATA_DIR / filename
        source = path.read_bytes().decode("utf-8")
        changed = update_json(source, update)
        if changed != source:
            pending[path] = changed.encode("utf-8")

    affixes_path = DATA_DIR / "affixes.json"
    affixes = affixes_path.read_bytes().decode("utf-8")
    changed_affixes = update_affixes(affixes)
    if changed_affixes != affixes:
        pending[affixes_path] = changed_affixes.encode("utf-8")

    for path, data in pending.items():
        replace_file(path, data)
    print(f"PASS: Stage 2 data configured ({len(pending)} of 4 files updated)")


if __name__ == "__main__":
    main()
