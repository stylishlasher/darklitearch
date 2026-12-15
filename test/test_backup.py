#!/usr/bin/env python3
"""Regression tests for DarkLiteArch backup and rollback support."""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BACKUP = ROOT / "bin" / "dla-backup"
UNINSTALL = ROOT / "bin" / "dla-uninstall"


class BackupTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory(prefix="dla-backup-test-")
        self.base = Path(self.temporary.name)
        self.home = self.base / "home"
        self.home.mkdir()
        self.state = self.home / ".local" / "state" / "darklitearch" / "backups.json"
        self.environment = os.environ.copy()
        self.environment["HOME"] = str(self.home)
        self.environment["DLA_BACKUP_STATE"] = str(self.state)

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def helper(self, *arguments: str, check: bool = True) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(BACKUP), *arguments],
            check=check,
            env=self.environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )

    def session(self, scope: str = "user") -> str:
        result = self.helper("session", "--scope", scope)
        self.assertRegex(
            result.stdout.strip(),
            r"^\d{8}T\d{6}Z-" + re.escape(scope) + r"-\d+-[0-9a-f]{8}$",
        )
        return result.stdout.strip()

    def record(
        self,
        destination: Path,
        session_id: str,
        scope: str = "user",
        *extra: str,
    ) -> None:
        self.helper(
            "record",
            "--state-file",
            str(self.state),
            "--session-id",
            session_id,
            "--scope",
            scope,
            "--destination",
            str(destination),
            *extra,
        )

    def restore(self, scope: str = "user", *extra: str) -> None:
        self.helper(
            "restore",
            "--state-file",
            str(self.state),
            "--scope",
            scope,
            *extra,
        )

    def test_session_id_is_timestamped_and_scoped(self) -> None:
        self.session("user")
        self.session("system")

    def test_missing_destination_is_removed_on_restore(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)

        session_id = self.session()
        self.record(destination, session_id)
        destination.write_text("new\n", encoding="utf-8")

        self.restore()
        self.assertFalse(destination.exists())

    def test_existing_file_is_restored_with_its_content(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("original\n", encoding="utf-8")

        session_id = self.session()
        self.record(destination, session_id)
        destination.write_text("installed\n", encoding="utf-8")

        self.restore()
        self.assertEqual(destination.read_text(encoding="utf-8"), "original\n")

    def test_latest_session_is_used_for_each_destination(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("first\n", encoding="utf-8")

        first_session = self.session()
        self.record(destination, first_session)
        destination.write_text("second\n", encoding="utf-8")

        second_session = self.session()
        self.record(destination, second_session)
        destination.write_text("third\n", encoding="utf-8")

        self.restore()
        self.assertEqual(destination.read_text(encoding="utf-8"), "second\n")

    def test_symlink_target_is_restored(self) -> None:
        target = self.home / "target.txt"
        target.write_text("target\n", encoding="utf-8")
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.symlink_to(target)

        session_id = self.session()
        self.record(destination, session_id)
        destination.unlink()
        destination.write_text("replacement\n", encoding="utf-8")

        self.restore()
        self.assertTrue(destination.is_symlink())
        self.assertEqual(os.readlink(destination), str(target))

    def test_preserve_if_missing_does_not_remove_a_later_file(self) -> None:
        destination = self.home / ".config" / "profiles.ini"
        destination.parent.mkdir(parents=True)

        session_id = self.session()
        self.record(destination, session_id, "user", "--preserve-if-missing")
        destination.write_text("created later\n", encoding="utf-8")

        self.restore()
        self.assertTrue(destination.exists())
        self.assertEqual(destination.read_text(encoding="utf-8"), "created later\n")

    def test_second_restore_does_not_fall_back_to_an_older_backup(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("first\n", encoding="utf-8")

        first_session = self.session()
        self.record(destination, first_session)
        destination.write_text("second\n", encoding="utf-8")

        second_session = self.session()
        self.record(destination, second_session)

        self.restore()
        self.assertEqual(destination.read_text(encoding="utf-8"), "second\n")
        self.restore()
        self.assertEqual(destination.read_text(encoding="utf-8"), "second\n")

    def test_default_registry_is_under_home_state(self) -> None:
        environment = self.environment.copy()
        environment.pop("DLA_BACKUP_STATE", None)
        session_result = subprocess.run(
            [sys.executable, str(BACKUP), "session", "--scope", "user"],
            check=True,
            env=environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
        session_id = session_result.stdout.strip()
        self.assertRegex(session_id, r"^\d{8}T\d{6}Z-user-")
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("original\n", encoding="utf-8")
        subprocess.run(
            [
                sys.executable,
                str(BACKUP),
                "record",
                "--session-id",
                session_id,
                "--scope",
                "user",
                "--destination",
                str(destination),
            ],
            check=True,
            env=environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
        default_state = (
            self.home / ".local" / "state" / "darklitearch" / "backups.json"
        )
        self.assertTrue(default_state.is_file())

    def test_invalid_session_id_fails_without_a_traceback(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("original\n", encoding="utf-8")
        result = self.helper(
            "record",
            "--state-file",
            str(self.state),
            "--session-id",
            "../escape",
            "--scope",
            "user",
            "--destination",
            str(destination),
            check=False,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("Traceback", result.stdout)
        self.assertIn("invalid session ID", result.stdout)

    def test_concurrent_records_do_not_lose_entries(self) -> None:
        destination_root = self.home / ".config" / "concurrent"
        destination_root.mkdir(parents=True)
        session_id = self.session()
        processes = []
        for number in range(8):
            destination = destination_root / f"config-{number}.conf"
            destination.write_text(f"value-{number}\n", encoding="utf-8")
            processes.append(
                subprocess.Popen(
                    [
                        sys.executable,
                        str(BACKUP),
                        "record",
                        "--state-file",
                        str(self.state),
                        "--session-id",
                        session_id,
                        "--scope",
                        "user",
                        "--destination",
                        str(destination),
                    ],
                    env=self.environment,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                )
            )
        for process in processes:
            output, _ = process.communicate(timeout=10)
            self.assertEqual(process.returncode, 0, output)

        registry = json.loads(self.state.read_text(encoding="utf-8"))
        entries = registry["sessions"][0]["entries"]
        self.assertEqual(len(entries), 8)

    def test_baseline_restore_removes_a_reinstalled_managed_file(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("original\n", encoding="utf-8")

        first_session = self.session()
        self.record(destination, first_session)
        destination.write_text("installed\n", encoding="utf-8")

        second_session = self.session()
        self.record(destination, second_session)

        self.helper(
            "restore",
            "--state-file",
            str(self.state),
            "--scope",
            "user",
            "--baseline",
        )
        self.assertEqual(destination.read_text(encoding="utf-8"), "original\n")

    def test_registry_contains_timestamped_session_and_scopes(self) -> None:
        destination = self.home / ".config" / "example.conf"
        destination.parent.mkdir(parents=True)
        destination.write_text("original\n", encoding="utf-8")

        user_session = self.session("user")
        self.session("system")
        self.record(destination, user_session, "user")

        registry = json.loads(self.state.read_text(encoding="utf-8"))
        self.assertEqual(registry["version"], 1)
        self.assertEqual(len(registry["sessions"]), 1)
        scopes = {session["scope"] for session in registry["sessions"]}
        self.assertEqual(scopes, {"user"})

    def test_uninstall_restores_files_and_removes_managed_symlinks(self) -> None:
        destination = self.home / ".config" / "sway" / "config"
        destination.parent.mkdir(parents=True)
        destination.write_text("original\n", encoding="utf-8")

        session_id = self.session()
        self.record(destination, session_id)
        destination.write_text("installed\n", encoding="utf-8")

        local_bin = self.home / ".local" / "bin"
        local_bin.mkdir(parents=True)
        managed_link = local_bin / "dla-example"
        self.record(managed_link, session_id)
        managed_link.symlink_to(self.base / "darklitearch" / "bin" / "dla")

        environment = self.environment.copy()
        environment["DLA_UNINSTALL_NO_PACKAGE"] = "1"
        result = subprocess.run(
            [sys.executable, str(UNINSTALL), "--yes"],
            check=False,
            env=environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(destination.read_text(encoding="utf-8"), "original\n")
        self.assertFalse(managed_link.exists())
        self.assertFalse(managed_link.is_symlink())


if __name__ == "__main__":
    unittest.main()
