import datetime as dt
import json
import os
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
AXLOG = Path(os.environ.get("AXLOG_REPO", "~/dev/github.com/staticWagomU/axlog")).expanduser()
sys.path.insert(0, str(AXLOG / "signals"))

import links  # noqa: E402
import work  # noqa: E402
from axplugins import DEFAULT  # noqa: E402
from axplugins.common import JST  # noqa: E402


def ms(*when):
    return int(dt.datetime(*when, tzinfo=JST).timestamp() * 1000)


class TaisoTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.path = self.root / "taiso.sqlite"
        # The app keeps its connection open, so the reader meets a live WAL.
        self.db = sqlite3.connect(self.path, isolation_level=None)
        self.addCleanup(self.db.close)
        self.db.executescript("""PRAGMA journal_mode=WAL;
            CREATE TABLE reviews(uuid TEXT PRIMARY KEY, qid TEXT NOT NULL, ts INTEGER NOT NULL,
              choice INTEGER NOT NULL, correct INTEGER NOT NULL, confidence TEXT NOT NULL,
              retry INTEGER NOT NULL, xp INTEGER NOT NULL, due TEXT);
            CREATE TABLE asks(uuid TEXT PRIMARY KEY, qid TEXT NOT NULL, ts INTEGER NOT NULL,
              q TEXT NOT NULL, a TEXT NOT NULL);""")
        self.settings = {"taiso": {"plugin": str(HERE / "taiso.py"), "db": str(self.path)}}
        self.bound = DEFAULT.bind("desktop", self.settings)

    def answer(self, uuid, ts, correct=1, confidence="sure", retry=0):
        self.db.execute(
            "INSERT INTO reviews VALUES(?,?,?,?,?,?,?,?,?)",
            (uuid, "ipa-1", ts, 2, correct, confidence, retry, 10, None),
        )

    def read(self, day):
        return list(self.bound["taiso"].read(day))

    def test_answers_carry_what_a_learning_curve_needs(self):
        self.answer("a", ms(2026, 12, 31, 12, 30), correct=0, confidence="guess", retry=1)
        self.assertEqual(
            self.read(dt.date(2026, 12, 31)),
            [
                {
                    "id": "a",
                    "time": "2026-12-31T12:30:00.000+09:00",
                    "kind": "taiso.answered",
                    "question": "ipa-1",
                    "correct": False,
                    "confidence": "guess",
                    "retry": True,
                }
            ],
        )

    def test_question_to_the_ai_leaves_its_text_behind(self):
        self.db.execute(
            "INSERT INTO asks VALUES(?,?,?,?,?)",
            ("b", "ipa-1", ms(2026, 12, 31, 12, 31), "private question", "private reply"),
        )
        self.assertEqual(
            self.read(dt.date(2026, 12, 31)),
            [
                {
                    "id": "b",
                    "time": "2026-12-31T12:31:00.000+09:00",
                    "kind": "taiso.asked",
                    "question": "ipa-1",
                }
            ],
        )

    def test_since_is_a_jst_midnight(self):
        self.answer("before", ms(2026, 12, 30, 23, 59, 59))
        self.answer("after", ms(2026, 12, 31))
        self.assertEqual([e["id"] for e in self.read(dt.date(2026, 12, 31))], ["after"])

    def test_repeated_runs_store_once_and_reach_the_timeline(self):
        now = dt.datetime(2026, 12, 31, 13, tzinfo=JST)
        self.answer("a", ms(2026, 12, 31, 12, 30))
        for minute in (0, 10):
            later = now + dt.timedelta(minutes=minute)
            self.assertEqual(work.collect(self.root, "desktop", self.bound, later), 0)
        self.assertEqual(
            [
                e["kind"]
                for e in links.read(self.root, now.date(), DEFAULT.with_plugins(self.settings))
            ],
            ["taiso.answered"],
        )

    def test_a_changed_schema_is_reported_not_silently_empty(self):
        self.db.execute("ALTER TABLE reviews RENAME COLUMN correct TO passed")
        now = dt.datetime(2026, 12, 31, 13, tzinfo=JST)
        self.assertEqual(work.collect(self.root, "desktop", self.bound, now), 1)
        status = json.loads((self.root / "desktop-status.json").read_text())
        self.assertEqual(status["taiso"]["error"], "OperationalError")


if __name__ == "__main__":
    unittest.main()
