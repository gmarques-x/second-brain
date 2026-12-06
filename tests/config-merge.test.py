#!/usr/bin/env python3
"""Unit tests for bin/config-merge.py."""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SCRIPT = REPO / "bin" / "config-merge.py"


class ConfigMergeTests(unittest.TestCase):
    def _run(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, "-B", str(SCRIPT), *args],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            check=False,
        )

    def test_json_merge_and_remove_preserves_siblings(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp) / "mcp_config.json"
            cfg.write_text(
                json.dumps(
                    {
                        "mcpServers": {
                            "blender": {"command": "/opt/homebrew/bin/uvx", "args": ["mcp-for-blender"]},
                        },
                        "otherSetting": True,
                    }
                ),
                encoding="utf-8",
            )
            server = {"command": "/opt/homebrew/bin/npx", "args": ["-y", "@modelcontextprotocol/server-filesystem", "/tmp/v"]}
            res = self._run(
                "json-merge",
                "--file", str(cfg),
                "--path", "mcpServers",
                "--key", "second-brain",
                "--value-json", json.dumps(server),
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            data = json.loads(cfg.read_text(encoding="utf-8"))
            self.assertEqual(data["otherSetting"], True)
            self.assertIn("blender", data["mcpServers"])
            self.assertEqual(data["mcpServers"]["second-brain"], server)

            # Remove only second-brain
            res2 = self._run(
                "json-remove",
                "--file", str(cfg),
                "--path", "mcpServers",
                "--key", "second-brain",
            )
            self.assertEqual(res2.returncode, 0, res2.stderr)
            data2 = json.loads(cfg.read_text(encoding="utf-8"))
            self.assertNotIn("second-brain", data2["mcpServers"])
            self.assertIn("blender", data2["mcpServers"])
            self.assertEqual(data2["otherSetting"], True)

    def test_json_merge_extract_key_from_value_file_and_converts_symlink(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            legacy_target = root / "legacy-hooks.json"
            legacy_target.write_text(json.dumps({"impeccable": {"Stop": [{"type": "command", "command": "ok"}]}}), encoding="utf-8")
            hooks_link = root / "hooks.json"
            hooks_link.symlink_to(legacy_target)

            res = self._run(
                "json-merge",
                "--file", str(hooks_link),
                "--key", "second-brain-auto",
                "--value-file", str(REPO / "integrations" / "hooks" / "second-brain.json"),
                "--extract-key",
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            # Symlink was converted to a real file without mutating legacy_target
            self.assertFalse(hooks_link.is_symlink())
            self.assertNotIn("second-brain-auto", json.loads(legacy_target.read_text(encoding="utf-8")))
            merged = json.loads(hooks_link.read_text(encoding="utf-8"))
            self.assertIn("impeccable", merged)
            self.assertIn("second-brain-auto", merged)

    def test_block_upsert_idempotent_coexists_and_converts_legacy_symlink(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            legacy_target = root / "legacy-claude.md"
            legacy_target.write_text(
                "# User Notes\n\n<!-- BEGIN:agent-skills -->\nKeep me\n<!-- END:agent-skills -->\n",
                encoding="utf-8",
            )
            claude_md = root / "CLAUDE.md"
            claude_md.symlink_to(legacy_target)

            res = self._run(
                "block-upsert",
                "--file", str(claude_md),
                "--id", "second-brain",
                "--content", "Vault block v1",
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertFalse(claude_md.is_symlink())
            self.assertNotIn("Vault block v1", legacy_target.read_text(encoding="utf-8"))

            text1 = claude_md.read_text(encoding="utf-8")
            self.assertIn("Keep me", text1)
            self.assertIn("<!-- BEGIN:second-brain -->\nVault block v1\n<!-- END:second-brain -->", text1)

            # Update existing block idempotently
            res2 = self._run(
                "block-upsert",
                "--file", str(claude_md),
                "--id", "second-brain",
                "--content", "Vault block v2",
            )
            self.assertEqual(res2.returncode, 0, res2.stderr)
            text2 = claude_md.read_text(encoding="utf-8")
            self.assertEqual(text2.count("<!-- BEGIN:second-brain -->"), 1)
            self.assertIn("Vault block v2", text2)
            self.assertNotIn("Vault block v1", text2)
            self.assertIn("<!-- BEGIN:agent-skills -->\nKeep me\n<!-- END:agent-skills -->", text2)

            # Remove only second-brain block
            res3 = self._run("block-remove", "--file", str(claude_md), "--id", "second-brain")
            self.assertEqual(res3.returncode, 0, res3.stderr)
            text3 = claude_md.read_text(encoding="utf-8")
            self.assertNotIn("second-brain", text3)
            self.assertIn("<!-- BEGIN:agent-skills -->\nKeep me\n<!-- END:agent-skills -->", text3)
            self.assertIn("# User Notes", text3)

    def test_obsidian_register_preserves_existing_and_deduplicates(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            obs_json = root / "obsidian.json"
            v1 = root / "ExistingVault"
            v2 = root / "NewVault"
            v1.mkdir()
            v2.mkdir()
            obs_json.write_text(
                json.dumps({"vaults": {"abc": {"path": str(v1), "ts": 100, "open": True}}}),
                encoding="utf-8",
            )

            res = self._run("obsidian-register", "--file", str(obs_json), "--vault", str(v2))
            self.assertEqual(res.returncode, 0, res.stderr)
            data = json.loads(obs_json.read_text(encoding="utf-8"))
            self.assertEqual(len(data["vaults"]), 2)
            new_entries = [v for k, v in data["vaults"].items() if k != "abc"]
            self.assertEqual(len(new_entries), 1)
            self.assertEqual(new_entries[0]["path"], str(v2.resolve()))
            self.assertFalse(new_entries[0]["open"])

            # Re-registering via a symlink to v2 must not duplicate
            link_v2 = root / "vault-link"
            link_v2.symlink_to(v2)
            res2 = self._run("obsidian-register", "--file", str(obs_json), "--vault", str(link_v2))
            self.assertEqual(res2.returncode, 0, res2.stderr)
            data2 = json.loads(obs_json.read_text(encoding="utf-8"))
            self.assertEqual(len(data2["vaults"]), 2)


if __name__ == "__main__":
    unittest.main()
