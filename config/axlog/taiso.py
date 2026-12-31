"""When pm-taiso questions were answered. Never the text typed to its AI."""

import datetime as dt
import sqlite3
from contextlib import closing

from axplugins.common import JST, timestamp


def read(inputs, since):
    start = int(dt.datetime.combine(since, dt.time.min, JST).timestamp() * 1000)
    with closing(sqlite3.connect(inputs["db"].as_uri() + "?mode=ro", uri=True)) as db:
        for uuid, qid, ts, correct, confidence, retry in db.execute(
            "SELECT uuid, qid, ts, correct, confidence, retry FROM reviews WHERE ts >= ?", (start,)
        ):
            yield {
                "id": uuid,
                "time": timestamp(ts),
                "kind": "taiso.answered",
                "question": qid,
                "correct": bool(correct),
                "confidence": confidence,
                "retry": bool(retry),
            }
        for uuid, qid, ts in db.execute("SELECT uuid, qid, ts FROM asks WHERE ts >= ?", (start,)):
            yield {"id": uuid, "time": timestamp(ts), "kind": "taiso.asked", "question": qid}
