import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from downloads import refresh, START, END


def release(tag, files=("dmg", "zip"), draft=False):
    return dict(tag_name=tag, draft=draft, published_at="2026-01-01",
                assets=[dict(name=f"RoastBridge-{tag}.{ext}", state="uploaded", size=5) for ext in files])


class DownloadTests(unittest.TestCase):
    page = f"Intro\n{START}\n{END}\nGuide"

    def test_select_download(self):
        releases = [release("v0.1.9"), release("v0.1.10-alpha"), release("v1.0.0", draft=True),
                    release("v0.2.0", ["zip"]), release("unexpected")]
        result = refresh(self.page, releases)
        self.assertIn("v0.1.10-alpha.dmg", result)
        self.assertIn("v0.1.10-alpha.zip", result)
        self.assertEqual(refresh(result, releases), result)
        self.assertTrue(result.startswith("Intro") and result.endswith("Guide"))

    def test_stable_and_optional_zip(self):
        result = refresh(self.page, [release("v1.0.0-rc"), release("v1.0.0", ["dmg"])])
        self.assertIn("v1.0.0.dmg", result)
        self.assertNotIn(".zip", result)

    def test_no_download(self):
        with self.assertRaises(ValueError):
            refresh(self.page, [release("v1.0.0", [])])


if __name__ == "__main__":
    unittest.main()
