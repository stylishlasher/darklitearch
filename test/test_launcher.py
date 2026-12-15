#!/usr/bin/env python3
"""Regression tests for the DarkLiteArch launcher helpers."""

from __future__ import annotations

import importlib.machinery
import importlib.util
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent


def load_script(name: str, path: Path):
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    if spec is None:
        raise RuntimeError(f"could not load {path}")
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    loader.exec_module(module)
    return module


launcher = load_script("dla_launcher_test", ROOT / "bin" / "dla-launcher")
clipboard = load_script("dla_clipboard_test", ROOT / "bin" / "dla-clipboard")
emoji = load_script("dla_emoji_test", ROOT / "bin" / "dla-emoji")


class LauncherTests(unittest.TestCase):
    def test_arithmetic_uses_allowlisted_ast(self) -> None:
        self.assertEqual(launcher.evaluate_arithmetic("36 * 41"), 1476)
        self.assertEqual(launcher.evaluate_arithmetic("round(2.6)"), 3)
        self.assertEqual(launcher.evaluate_arithmetic("10 / 4"), 2.5)

    def test_arithmetic_rejects_code_execution(self) -> None:
        for expression in (
            "2 + __import__('os').system('id')",
            "2 + open('/etc/passwd').read()",
            "[1, 2, 3]",
        ):
            with self.subTest(expression=expression):
                with self.assertRaises(launcher.ExpressionError):
                    launcher.evaluate_arithmetic(expression)

    def test_arithmetic_rejects_non_numeric_input(self) -> None:
        self.assertIsNone(launcher.evaluate_arithmetic("arch linux"))
        self.assertIsNone(launcher.evaluate_arithmetic("hello world"))

    def test_duckduckgo_query_excludes_spam_sites(self) -> None:
        url = launcher.duckduckgo_url("arch linux")
        self.assertTrue(url.startswith("https://duckduckgo.com/?q="))
        self.assertIn("-site%3Apinterest.com", url)
        self.assertIn("-site%3Apinimg.com", url)

    def test_desktop_exec_removes_field_codes(self) -> None:
        self.assertEqual(
            launcher.parse_desktop_exec("footclient %F --title %U"),
            ("footclient", "--title"),
        )

    def test_every_fuzzel_command_uses_explicit_config(self) -> None:
        config = launcher.FuzzelConfig(Path("/tmp/fuzzel.conf"))
        command = launcher.fuzzel_command(config, "> ", "Search")
        self.assertIn("--config", command)
        self.assertEqual(command[command.index("--config") + 1], "/tmp/fuzzel.conf")

        clipboard_commands: list[list[str]] = []

        def clipboard_run(command: list[str], input_data: bytes | None = None):
            clipboard_commands.append(command)
            return launcher.subprocess.CompletedProcess(command, 0, b"encoded\n", b"")

        clipboard_config = clipboard.FuzzelConfig(Path("/tmp/fuzzel.conf"))
        with mock.patch.object(clipboard.shutil, "which", return_value="/usr/bin/fuzzel"), \
             mock.patch.object(clipboard, "run_process", side_effect=clipboard_run):
            self.assertEqual(
                clipboard.select_history_entry([b"encoded"], clipboard_config),
                b"encoded",
            )
        clipboard_command = clipboard_commands[0]
        self.assertEqual(
            clipboard_command[clipboard_command.index("--config") + 1],
            "/tmp/fuzzel.conf",
        )

        emoji_commands: list[list[str]] = []
        symbol, name, keywords = emoji.EMOJI[0]
        label = f"{symbol}  {name} {keywords}".rstrip()

        def emoji_run(command, **kwargs):
            emoji_commands.append(command)
            return launcher.subprocess.CompletedProcess(
                command,
                0,
                (label + "\n").encode(),
                b"",
            )

        emoji_config = emoji.FuzzelConfig(Path("/tmp/fuzzel.conf"))
        with mock.patch.object(emoji.shutil, "which", return_value="/usr/bin/fuzzel"), \
             mock.patch.object(emoji.subprocess, "run", side_effect=emoji_run):
            self.assertEqual(emoji.choose_emoji(emoji_config), symbol)
        emoji_command = emoji_commands[0]
        self.assertEqual(
            emoji_command[emoji_command.index("--config") + 1],
            "/tmp/fuzzel.conf",
        )


if __name__ == "__main__":
    unittest.main()
