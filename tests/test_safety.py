"""Checks that the safety scan passes the addon and catches what it should."""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import check_safety  # noqa: E402


def problems(files):
    with tempfile.TemporaryDirectory() as folder:
        for name, text in files.items():
            with open(os.path.join(folder, name), "w", encoding="utf-8") as handle:
                handle.write(text)
        return check_safety.scan(folder)


TOC = "## Interface: 16001\nA.lua\n"


class SafetyScan(unittest.TestCase):
    def test_the_addon_is_clean(self):
        self.assertEqual(check_safety.scan(os.path.join(ROOT, "SpellSmith")), [])

    def test_catches_risky_calls(self):
        for call in ["loadstring(x)()", "RunScript(x)", "SendChatMessage('hi')", "C_ChatInfo.SendAddonMessage('a','b')",
                     "SendMail('a','b')", "SetTradeMoney(1)", "C_AuctionHouse.PostItem()", "DeleteCursorItem()",
                     "_G['Send' .. 'Mail']('a')", "local s = '/run ReloadUI()'", "GuildUninvite('a')"]:
            self.assertTrue(problems({"A.lua": call + "\n", "A.toc": TOC}), call)

    def test_ignores_comments(self):
        self.assertEqual(problems({"A.lua": "-- never use loadstring here\n", "A.toc": TOC}), [])

    def test_catches_unexpected_and_unlisted_files(self):
        self.assertTrue(problems({"A.lua": "", "A.toc": TOC, "tool.exe": "x"}))
        self.assertTrue(problems({"A.lua": "", "B.lua": "", "A.toc": TOC}))


if __name__ == "__main__":
    unittest.main()
