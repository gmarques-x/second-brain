#!/usr/bin/env python3
"""Non-destructive configuration merger for Second Brain integrations.

Subcommands:
  json-merge        Upsert a key inside a JSON object (optionally nested via --path)
  json-remove       Remove a single key from a JSON object without touching siblings
  block-upsert      Insert or replace <!-- BEGIN:<id> -->...<!-- END:<id> --> in Markdown
  block-remove      Remove <!-- BEGIN:<id> -->...<!-- END:<id> --> from Markdown
  obsidian-register Register a vault path in Obsidian's obsidian.json
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import stat
import sys
import tempfile
import time
from pathlib import Path
from typing import Any, Dict, List, Optional


def write_text_atomic(path: Path, text: str, default_mode: int = 0o644) -> None:
    """Write text atomically. If path is a symlink, replace the symlink with a real file."""
    file_mode = default_mode
    if path.exists() and not path.is_symlink():
        try:
            file_mode = stat.S_IMODE(path.stat().st_mode)
        except OSError:
            file_mode = default_mode
    elif path.is_symlink():
        try:
            file_mode = stat.S_IMODE(path.stat().st_mode)
        except OSError:
            file_mode = default_mode

    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=f".{path.name}.tmp.", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(text)
        os.chmod(tmp_name, file_mode)
        os.replace(tmp_name, str(path))
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def read_existing_text(path: Path) -> str:
    """Read file content safely, handling dangling symlinks by returning empty string."""
    try:
        if path.exists():
            return path.read_text(encoding="utf-8")
    except OSError:
        return ""
    return ""


def load_json_dict(path: Path) -> Dict[str, Any]:
    raw = read_existing_text(path).strip()
    if not raw:
        return {}
    data = json.loads(raw)
    if not isinstance(data, dict):
        raise ValueError(f"Expected top-level JSON object in {path}")
    return data


def json_merge(
    file_path: Path,
    key: str,
    value: Any,
    nested_path: Optional[List[str]] = None,
) -> bool:
    """Upsert `key: value` into JSON object at `nested_path` (e.g. ['mcpServers'])."""
    data = load_json_dict(file_path)
    target: Dict[str, Any] = data
    for segment in nested_path or []:
        child = target.get(segment)
        if child is None:
            child = {}
            target[segment] = child
        elif not isinstance(child, dict):
            raise ValueError(f"Expected JSON object at key {segment!r} in {file_path}")
        target = child

    if not file_path.is_symlink() and file_path.exists() and target.get(key) == value:
        return False

    target[key] = value
    write_text_atomic(file_path, json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    return True


def json_remove(
    file_path: Path,
    key: str,
    nested_path: Optional[List[str]] = None,
) -> bool:
    """Remove `key` from JSON object at `nested_path`, leaving all sibling keys intact."""
    if not file_path.exists() and not file_path.is_symlink():
        return False
    if file_path.is_symlink() and not file_path.exists():
        return False

    data = load_json_dict(file_path)
    target: Dict[str, Any] = data
    for segment in nested_path or []:
        child = target.get(segment)
        if not isinstance(child, dict):
            return False
        target = child

    if key not in target:
        return False

    del target[key]
    write_text_atomic(file_path, json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    return True


def _block_pattern(block_id: str) -> re.Pattern[str]:
    esc = re.escape(block_id)
    return re.compile(
        rf"<!--\s*BEGIN:{esc}\s*-->[\s\S]*?<!--\s*END:{esc}\s*-->",
        re.MULTILINE,
    )


def _format_block(block_id: str, content: str) -> str:
    body = content.strip("\n")
    return f"<!-- BEGIN:{block_id} -->\n{body}\n<!-- END:{block_id} -->"


def block_upsert(file_path: Path, block_id: str, content: str) -> bool:
    """Insert or update a marked block in a Markdown file. Converts legacy symlinks safely."""
    existing = read_existing_text(file_path)
    block = _format_block(block_id, content)
    pattern = _block_pattern(block_id)

    if pattern.search(existing):
        updated = pattern.sub(lambda _: block, existing, count=1)
        if not updated.endswith("\n"):
            updated += "\n"
    else:
        stripped = existing.rstrip("\n")
        if stripped:
            updated = stripped + "\n\n" + block + "\n"
        else:
            updated = block + "\n"

    if not file_path.is_symlink() and file_path.exists() and updated == existing:
        return False

    write_text_atomic(file_path, updated)
    return True


def block_remove(file_path: Path, block_id: str) -> bool:
    """Remove a marked block from a Markdown file without disturbing surrounding content."""
    if not file_path.exists():
        return False

    existing = read_existing_text(file_path)
    pattern = _block_pattern(block_id)
    if not pattern.search(existing):
        return False

    # Remove the block and collapse excess surrounding blank lines cleanly.
    updated = pattern.sub("", existing, count=1)
    updated = re.sub(r"\n{3,}", "\n\n", updated).strip("\n")
    if updated:
        updated += "\n"

    write_text_atomic(file_path, updated)
    return True


def obsidian_register(cfg_path: Path, vault_path: Path) -> bool:
    """Register `vault_path` in Obsidian's obsidian.json, preserving all existing vaults."""
    resolved = str(vault_path.expanduser().resolve())
    data = load_json_dict(cfg_path)
    vaults = data.get("vaults")
    if vaults is None:
        vaults = {}
        data["vaults"] = vaults
    if not isinstance(vaults, dict):
        raise ValueError(f"Expected 'vaults' object in {cfg_path}")

    for entry in vaults.values():
        if isinstance(entry, dict) and entry.get("path"):
            try:
                if os.path.realpath(str(entry["path"])) == resolved:
                    return False
            except OSError:
                continue

    has_open = any(isinstance(v, dict) and v.get("open") is True for v in vaults.values())
    vid = hashlib.sha256(resolved.encode("utf-8")).hexdigest()[:16]
    while vid in vaults:
        vid = hashlib.sha256((vid + resolved).encode("utf-8")).hexdigest()[:16]

    vaults[vid] = {
        "path": resolved,
        "ts": int(time.time() * 1000),
        "open": not has_open,
    }
    write_text_atomic(cfg_path, json.dumps(data, separators=(",", ":"), ensure_ascii=False) + "\n")
    return True


def _parse_nested_path(raw: str) -> List[str]:
    return [p for p in raw.split(".") if p]


def main(argv: Optional[List[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Non-destructive JSON & Markdown block merger")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_jm = sub.add_parser("json-merge", help="Upsert a key in a JSON file")
    p_jm.add_argument("--file", required=True, type=Path)
    p_jm.add_argument("--path", default="", help="Dot-separated object path (e.g. mcpServers)")
    p_jm.add_argument("--key", required=True)
    val_grp = p_jm.add_mutually_exclusive_group(required=True)
    val_grp.add_argument("--value-json", help="JSON literal for the key value")
    val_grp.add_argument("--value-file", type=Path, help="JSON file containing the value (or {key: value})")
    p_jm.add_argument(
        "--extract-key",
        action="store_true",
        help="When using --value-file, extract value[key] from the loaded JSON object",
    )

    p_jr = sub.add_parser("json-remove", help="Remove a key from a JSON file")
    p_jr.add_argument("--file", required=True, type=Path)
    p_jr.add_argument("--path", default="", help="Dot-separated object path (e.g. mcpServers)")
    p_jr.add_argument("--key", required=True)

    p_bu = sub.add_parser("block-upsert", help="Upsert a marked block in a Markdown file")
    p_bu.add_argument("--file", required=True, type=Path)
    p_bu.add_argument("--id", required=True)
    b_grp = p_bu.add_mutually_exclusive_group(required=True)
    b_grp.add_argument("--content", help="Inline block content")
    b_grp.add_argument("--content-file", type=Path, help="File whose contents populate the block")

    p_br = sub.add_parser("block-remove", help="Remove a marked block from a Markdown file")
    p_br.add_argument("--file", required=True, type=Path)
    p_br.add_argument("--id", required=True)

    p_obs = sub.add_parser("obsidian-register", help="Register vault in obsidian.json")
    p_obs.add_argument("--file", required=True, type=Path)
    p_obs.add_argument("--vault", required=True, type=Path)

    args = parser.parse_args(argv)

    try:
        if args.cmd == "json-merge":
            if args.value_json is not None:
                value = json.loads(args.value_json)
            else:
                loaded = json.loads(args.value_file.read_text(encoding="utf-8"))
                if args.extract_key:
                    if not isinstance(loaded, dict) or args.key not in loaded:
                        raise ValueError(f"Key {args.key!r} not found in {args.value_file}")
                    value = loaded[args.key]
                else:
                    value = loaded
            json_merge(args.file.expanduser(), args.key, value, _parse_nested_path(args.path))
            return 0

        if args.cmd == "json-remove":
            json_remove(args.file.expanduser(), args.key, _parse_nested_path(args.path))
            return 0

        if args.cmd == "block-upsert":
            content = (
                args.content
                if args.content is not None
                else args.content_file.expanduser().read_text(encoding="utf-8")
            )
            block_upsert(args.file.expanduser(), args.id, content)
            return 0

        if args.cmd == "block-remove":
            block_remove(args.file.expanduser(), args.id)
            return 0

        if args.cmd == "obsidian-register":
            obsidian_register(args.file.expanduser(), args.vault)
            return 0

    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"config-merge: {exc}", file=sys.stderr)
        return 1

    return 2


if __name__ == "__main__":
    sys.exit(main())
