import datetime as dt
import json
import pathlib
import sqlite3
import tempfile
import unittest

import corrections_review as cr

NOW = dt.datetime(2027, 1, 4, tzinfo=dt.timezone.utc)


class ReviewTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        root = pathlib.Path(self.tmp.name)
        self.db, self.out, self.state = root / "db", root / "candidates.md", root / "state"
        self.known = root / "known.md"
        self.known.write_text("| 既知の指摘 | 共通 | 1 | 2026-12-01 |")
        db = sqlite3.connect(self.db)
        db.execute("CREATE TABLE orchestration_v2_projection_messages(thread_id, role, created_at, payload_json)")
        db.execute("CREATE TABLE orchestration_v2_projection_threads(thread_id, title, deleted_at)")
        db.execute("INSERT INTO orchestration_v2_projection_threads VALUES('t1', '画面の相談', NULL)")
        for at, by, source, text in [
            ("2027-01-02T01:00:00.000Z", "user", "web", "そうじゃなくて\n短くして"),
            ("2027-01-02T02:00:00.000Z", "agent", "mcp", "AIからの依頼"),
            ("2027-01-02T03:00:00.000Z", "user", "server", "定期処理の文"),
            ("2027-01-02T04:00:00.000Z", "user", "mobile", "password: hunter2"),
            ("2026-12-01T00:00:00.000Z", "user", "web", "古い発言"),
        ]:
            db.execute("INSERT INTO orchestration_v2_projection_messages VALUES('t1', 'user', ?, ?)",
                       (at, json.dumps({"createdBy": by, "creationSource": source, "text": text})))
        db.commit()
        db.close()

    def review(self, ask):
        return cr.review(self.db, self.known, self.out, self.state, "env", ask, NOW)

    def test_only_recent_words_typed_by_the_person_reach_the_model(self):
        seen = []
        self.review(lambda prompt: seen.append(prompt) or [])
        self.assertIn("2027-01-02 画面の相談）そうじゃなくて 短くして", seen[0])
        self.assertIn("既知の指摘", seen[0])
        for hidden in ("AIからの依頼", "定期処理の文", "hunter2", "古い発言"):
            self.assertNotIn(hidden, seen[0])

    def test_candidate_quotes_the_stored_words_and_links_the_thread(self):
        self.assertEqual(self.review(lambda _: [{"id": 0, "rule": "短く書く", "known": ""}]), 1)
        text = self.out.read_text()
        self.assertIn("そうじゃなくて 短くして", text)
        self.assertIn("t3-thread://v2/env/t1", text)

    def test_unknown_id_is_an_error_and_the_period_is_read_again(self):
        with self.assertRaises(ValueError):
            self.review(lambda _: [{"id": 9, "rule": "x", "known": ""}])
        self.assertFalse(self.state.exists())
        self.assertFalse(self.out.exists())

    def test_success_moves_the_period_forward(self):
        self.review(lambda _: [])
        self.assertEqual(self.review(lambda _: self.fail("同じ期間を二度読んだ")), 0)


if __name__ == "__main__":
    unittest.main()
