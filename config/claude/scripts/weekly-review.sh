#!/usr/bin/env bash
# launchd の com.user.weekly-review（月曜 06:00）から起動する。
# 名前を変えないのは、launchd の設定がこの場所を指しているため。
exec /usr/bin/python3 -B "$HOME/.claude/scripts/corrections_review.py" >>"$HOME/.claude/scripts/weekly-review.log" 2>&1
