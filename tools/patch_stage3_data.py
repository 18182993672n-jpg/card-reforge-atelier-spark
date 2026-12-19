"""Enable the ten Stage 3 affixes and update the data validator."""

import ast
import codecs
import json
import os
from pathlib import Path
import shutil
import tempfile
from typing import Iterator


ROOT = Path(__file__).resolve().parent.parent
AFFIX_PATH = ROOT / "game" / "data" / "affixes.json"
VALIDATOR_PATH = ROOT / "tools" / "validate_data.py"

STAGE_2 = (
    "programmer",
    "product_manager",
    "mushroom_lover",
    "bold_werewolf",
)
STAGE_3 = (
    "i_choose_you",
    "watermelon_ambush",
    "bloom_everywhere",
    "true_love",
    "magnet",
    "kung_fu",
    "cao_bandit",
    "easy_class",
    "empty_city",
    "wei_di",
)
EXPECTED_IMPLEMENTED = 144
DECODER = json.JSONDecoder()


def skip_whitespace(source: str, position: int) -> int:
    while position < len(source) and source[position] in " \t\r\n":
        position += 1
    return position


def object_members(
    source: str, position: int
) -> Iterator[tuple[str, int, int]]:
    """Yield each direct member's key and the exact span of its value."""
    position = skip_whitespace(source, position + 1)
    while source[position] != "}":
        key, key_end = DECODER.raw_decode(source, position)
        colon = skip_whitespace(source, key_end)
        value_start = skip_whitespace(source, colon + 1)
        _, value_end = DECODER.raw_decode(source, value_start)
        yield key, value_start, value_end

        separator = skip_whitespace(source, value_end)
        if source[separator] == "}":
            return
        position = skip_whitespace(source, separator + 1)


def array_entries(source: str, position: int) -> Iterator[tuple[object, int]]:
    position = skip_whitespace(source, position + 1)
    while source[position] != "]":
        value, end = DECODER.raw_decode(source, position)
        yield value, position

        separator = skip_whitespace(source, end)
        if source[separator] == "]":
            return
        position = skip_whitespace(source, separator + 1)


def locate_affix_array(source: str) -> int:
    document = json.loads(source)
    root_start = skip_whitespace(source, 0)
    if isinstance(document, list):
        return root_start
    if isinstance(document, dict) and isinstance(document.get("affixes"), list):
        spans = [
            start
            for key, start, _ in object_members(source, root_start)
            if key == "affixes"
        ]
        if len(spans) == 1:
            return spans[0]
    raise ValueError("affixes.json must contain a single affix array")


def patch_affixes(original: bytes) -> bytes:
    bom = codecs.BOM_UTF8 if original.startswith(codecs.BOM_UTF8) else b""
    source = original.decode("utf-8-sig")
    array_start = locate_affix_array(source)
    targets = set(STAGE_3)
    found: set[str] = set()
    replacements: list[tuple[int, int]] = []

    # Change only the JSON boolean tokens, preserving all other source bytes.
    for entry, entry_start in array_entries(source, array_start):
        if not isinstance(entry, dict):
            raise ValueError("affix array entries must be JSON objects")
        affix_id = entry.get("id")
        if not isinstance(affix_id, str) or affix_id not in targets:
            continue
        if affix_id in found:
            raise ValueError(f"duplicate affix id: {affix_id}")
        found.add(affix_id)

        spans = [
            (start, end)
            for key, start, end in object_members(source, entry_start)
            if key == "implemented"
        ]
        if len(spans) != 1:
            raise ValueError(f"{affix_id} must have exactly one implemented field")
        start, end = spans[0]
        flag = source[start:end]
        if flag == "false":
            replacements.append((start, end))
        elif flag != "true":
            raise ValueError(f"{affix_id}.implemented must be a JSON boolean")

    missing = targets - found
    if missing:
        raise ValueError(f"missing Stage 3 affixes: {', '.join(sorted(missing))}")

    for start, end in reversed(replacements):
        source = source[:start] + "true" + source[end:]

    document = json.loads(source)
    entries = document if isinstance(document, list) else document["affixes"]
    implemented = sum(entry.get("implemented") is True for entry in entries)
    if implemented != EXPECTED_IMPLEMENTED:
        raise ValueError(
            f"expected {EXPECTED_IMPLEMENTED} implemented affixes, found {implemented}"
        )
    return bom + source.encode("utf-8")


def patch_validator(original: bytes) -> bytes:
    bom = codecs.BOM_UTF8 if original.startswith(codecs.BOM_UTF8) else b""
    source = original.decode("utf-8-sig")
    module = ast.parse(source, filename=str(VALIDATOR_PATH))
    functions = [
        node
        for node in module.body
        if isinstance(node, ast.FunctionDef) and node.name == "validate_affixes"
    ]
    if len(functions) != 1:
        raise ValueError("expected one validate_affixes function in validate_data.py")

    assignments = [
        node
        for node in ast.walk(functions[0])
        if isinstance(node, ast.Assign)
        and len(node.targets) == 1
        and isinstance(node.targets[0], ast.Name)
        and node.targets[0].id == "stage2_impl"
        and isinstance(node.value, ast.Set)
    ]
    if len(assignments) != 1:
        raise ValueError("expected one stage2_impl set assignment in validate_affixes")

    value = assignments[0].value
    expected = STAGE_2 + STAGE_3
    if ast.literal_eval(value) == set(expected) and len(value.elts) == len(expected):
        return original

    # AST columns are UTF-8 byte offsets. Retain the surrounding source as-is.
    encoded = source.encode("utf-8")
    lines = encoded.splitlines(keepends=True)
    start = sum(len(line) for line in lines[: value.lineno - 1]) + value.col_offset
    end = sum(len(line) for line in lines[: value.end_lineno - 1]) + value.end_col_offset
    literal = "{" + ", ".join(repr(affix_id) for affix_id in expected) + "}"
    return bom + encoded[:start] + literal.encode("ascii") + encoded[end:]


def replace_file(path: Path, contents: bytes) -> None:
    temporary_path = None
    try:
        with tempfile.NamedTemporaryFile(
            mode="wb", dir=path.parent, prefix=f".{path.name}.", delete=False
        ) as temporary:
            temporary_path = Path(temporary.name)
            temporary.write(contents)
        shutil.copymode(path, temporary_path)
        os.replace(temporary_path, path)
    finally:
        if temporary_path is not None:
            temporary_path.unlink(missing_ok=True)


def main() -> None:
    affixes = AFFIX_PATH.read_bytes()
    validator = VALIDATOR_PATH.read_bytes()
    changes = (
        (AFFIX_PATH, affixes, patch_affixes(affixes)),
        (VALIDATOR_PATH, validator, patch_validator(validator)),
    )

    written: list[tuple[Path, bytes]] = []
    try:
        for path, original, patched in changes:
            if patched != original:
                replace_file(path, patched)
                written.append((path, original))
    except OSError as error:
        rollback_errors = []
        for path, original in reversed(written):
            try:
                replace_file(path, original)
            except OSError as rollback_error:
                rollback_errors.append(f"{path}: {rollback_error}")
        if rollback_errors:
            details = " | ".join(rollback_errors)
            raise OSError(f"{error}. Rollback failed for {details}") from error
        raise

    print("PASS: Stage 3 data patched (144 implemented affixes)")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, SyntaxError) as error:
        raise SystemExit(f"ERROR: {error}") from error
