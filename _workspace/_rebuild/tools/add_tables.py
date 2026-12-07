#!/usr/bin/env python3
"""One-off patch: four more named rule numbers (B-17 DIGEST_DAYS and DEFAULT_REMINDER_MINUTE, B-22 SESSION_IDLE_SECONDS and
TIMER_EXTEND_SECONDS) and generated tables for BUSINESS-RULES.md, so that a number or a text in that document cannot drift from the rule.
Each edit is (old, new); the old text must occur exactly once or nothing is written. Do not run it twice."""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ORACLE = os.path.join(ROOT, "FoodSafe-Build-Kit", "tools", "rules_reference.py")
MUTATOR = os.path.join(ROOT, "_rebuild", "tools", "mutate_oracle.py")
OEDITS, MEDITS = [], []


def oedit(old, new):
    OEDITS.append((old, new))


def medit(old, new):
    MEDITS.append((old, new))


oedit(r'''  python3 -I tools/rules_reference.py --print-event-codes   print the table of event codes (markdown)
''', r'''  python3 -I tools/rules_reference.py --print-event-codes   print the table of event codes (markdown)
  python3 -I tools/rules_reference.py --print-rule-tables   print the generated tables of BUSINESS-RULES.md (markdown)
''')

oedit(r'''K_MISSING = 1  # B-08: the number of missing required lines an "Almost Ready" recipe may have
''', r'''K_MISSING = 1  # B-08: the number of missing required lines an "Almost Ready" recipe may have
DIGEST_DAYS = 14  # B-17: the days ahead, today included, that the daily reminder covers
DEFAULT_REMINDER_MINUTE = 1080  # B-17: the minute of the day (18:00) of the reminder of a new install
TIMER_EXTEND_SECONDS = 60  # B-22: what `+1 min` adds to a timer
SESSION_IDLE_SECONDS = 6 * 3600  # B-22: a cooking session untouched for longer than this, with no running timer, is discarded
''')

oedit(r'''def digest_schedule(items: List[Item], today: date, now_minute: int, reminder_minute: int = 1080) -> List[Tuple[str, str, str]]:''',
      r'''def digest_schedule(items: List[Item], today: date, now_minute: int, reminder_minute: int = DEFAULT_REMINDER_MINUTE) -> List[Tuple[str, str, str]]:''')
oedit(r'''    for k in range(14):
        d = today + timedelta(days=k)''', r'''    for k in range(DIGEST_DAYS):
        d = today + timedelta(days=k)''')
oedit(r'''    return Timer(t.started, t.duration + 60, t.ends + 60)''', r'''    return Timer(t.started, t.duration + TIMER_EXTEND_SECONDS, t.ends + TIMER_EXTEND_SECONDS)''')
oedit(r'''    return now - last_touched > 6 * 3600 and not any(t.ends > now for t in timers)''', r'''    return now - last_touched > SESSION_IDLE_SECONDS and not any(t.ends > now for t in timers)''')

oedit(r'''DOC_BLOCKS = [
''', r'''def _table_marks(tag: str) -> Tuple[str, str]:
    return ("<!-- BEGIN GENERATED TABLE %s (python3 tools/rules_reference.py --print-rule-tables) -->" % tag, "<!-- END GENERATED TABLE %s -->" % tag)


def _table_block(tag: str, header: List[str], rows: List[List[str]]) -> str:
    begin, end = _table_marks(tag)
    out = [begin, "", "| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    out += ["| " + " | ".join(r) + " |" for r in rows]
    return "\n".join(out + ["", end])


def table_policy() -> str:
    def row(rule, name, value, meaning):
        return [rule, "`%s`" % name, value, meaning]
    hh, mm = divmod(DEFAULT_REMINDER_MINUTE, 60)
    rows = [
        row("B-02", "EXPIRING_SOON_CARD_MAX_DAYS", str(EXPIRING_SOON_CARD_MAX_DAYS), "days left at or below this: the item counts on the Home card `Expiring Soon`"),
        row("B-02", "ALERT_MAX_DAYS", str(ALERT_MAX_DAYS), "days left from 0 to this: the item is in the Home banner, in the daily reminder and in the use-first set of the recipe order"),
        row("B-03", "SOON_BADGE_MAX_DAYS", str(SOON_BADGE_MAX_DAYS), "days left from 0 to this: the row carries the badge `Soon`; below 0 it carries `Expired`"),
        row("B-08", "K_MISSING", str(K_MISSING), "the most required lines that may be missing in an `Almost Ready` recipe"),
        row("B-12, B-27", "QUERY_TRIM", "space, tab, line feed, carriage return", "the four characters trimmed from both ends of a typed query; no other white space is trimmed"),
        row("B-17", "DIGEST_DAYS", str(DIGEST_DAYS), "the days, today included, that the daily reminder covers; one request for each day that has something to say"),
        row("B-17", "DEFAULT_REMINDER_MINUTE", "%d (%02d:%02d)" % (DEFAULT_REMINDER_MINUTE, hh, mm), "the minute of the day of the reminder of a new install"),
        row("B-22", "TIMER_EXTEND_SECONDS", str(TIMER_EXTEND_SECONDS), "what `+1 min` adds to a timer"),
        row("B-22", "SESSION_IDLE_SECONDS", "%d (%d h)" % (SESSION_IDLE_SECONDS, SESSION_IDLE_SECONDS // 3600), "a cooking session untouched for longer than this, with no running timer, is discarded"),
        row("B-22", "ALARM_SYNC_TOLERANCE_SECONDS", str(ALARM_SYNC_TOLERANCE_SECONDS), "a system alarm whose fire date is this far or farther from the end of its timer is stale"),
        row("B-25", "REPORT_ATTACHMENT_MAX_BYTES", "%d (%d KiB)" % (REPORT_ATTACHMENT_MAX_BYTES, REPORT_ATTACHMENT_MAX_BYTES // 1024), "the most the report attaches"),
        row("B-25", "REPORT_EVENT_LINES", str(REPORT_EVENT_LINES), "the newest event lines a report carries"),
        row("B-25", "REPORT_NOTE_MAX", str(REPORT_NOTE_MAX), "the most scalars of the note"),
        row("B-25", "REPORT_FACT_MAX", str(REPORT_FACT_MAX), "the most scalars of a fact"),
        row("B-26", "LOG_MAX_LINES", str(LOG_MAX_LINES), "the newest lines that the log on the phone keeps"),
        row("B-26", "EVENT_DETAIL_MAX", str(EVENT_DETAIL_MAX), "the most scalars of the detail of an event"),
    ]
    return _table_block("policy", ["Rule", "Name", "Value", "Meaning"], rows)


def table_expiry() -> str:
    rows = [[str(d), badge(d) or "-", expiry_text(d), expiry_text(d, True), expires_in_text(d), expires_in_text(d, True)]
            for d in (-30, -3, -2, -1, 0, 1, 2, 3, 4, 5, 29, 30, 59, 60, 89, 90, 179, 364, 365, 729, 730)]
    return _table_block("expiry", ["Days left", "Badge", "Row text", "Row text, estimated", "Detail text", "Detail text, estimated"], rows)


def table_amounts() -> str:
    units = ["g", "ml", "L", "pcs", "cloves"]
    rows = [[v] + [amount_text(F(v), u) for u in units]
            for v in ("0.04", "0.05", "0.24", "0.25", "0.74", "0.75", "0.994", "0.995", "1", "1.24", "1.25", "9.94", "9.95", "10", "10.4", "10.5", "99.5", "250", "1234.5")]
    return _table_block("amounts", ["Exact value"] + ["In %s" % u for u in units], rows)


def table_timer_label() -> str:
    t = start_timer(0, 100000)
    rows = [[s, timer_label(t, F(100000) - F(s))] for s in ("0", "0.5", "1", "59", "59.5", "60", "61", "599", "3599", "3600", "3601", "7200")]
    return _table_block("timer-label", ["Seconds left (exact)", "Label"], rows)


def table_idle() -> str:
    rows = [[str(s), idle_text(s)] for s in (0, 1, 59, 60, 61, 119, 120, 3599, 3600, 3660, 7140, 7200, 86400)]
    return _table_block("idle", ["Seconds", "Text"], rows)


def table_stepper() -> str:
    rows = []
    for unit, vals in [("g", ["1", "2", "9", "10", "10.5", "11", "20", "500"]), ("ml", ["1", "10", "11"]), ("L", ["0.1", "0.2", "1"]),
                       ("pcs", ["0.5", "1", "1.5"]), ("cloves", ["0.5", "1"])]:
        for v in vals:
            down = stepper_down(F(v), unit)
            rows.append([unit, v, dec(stepper_up(F(v), unit)), "none" if down is None else dec(down)])
    return _table_block("stepper", ["Unit", "Value", "Up", "Down"], rows)


RULE_TABLES = [("policy", table_policy), ("expiry", table_expiry), ("amounts", table_amounts), ("timer-label", table_timer_label),
               ("idle", table_idle), ("stepper", table_stepper)]


def rule_tables_markdown() -> str:
    return "\n\n".join(write() for _, write in RULE_TABLES)


DOC_BLOCKS = [
''')

oedit(r'''    ("03-ENGINEERING/FIELD-QUALITY.md", CODES_BEGIN, CODES_END, event_codes_markdown),
]''', r'''    ("03-ENGINEERING/FIELD-QUALITY.md", CODES_BEGIN, CODES_END, event_codes_markdown),
] + [("01-PRODUCT/BUSINESS-RULES.md", _table_marks(tag)[0], _table_marks(tag)[1], write) for tag, write in RULE_TABLES]''')

oedit(r'''    ap.add_argument("--print-event-codes", action="store_true", help="print the table of event codes (markdown)")
''', r'''    ap.add_argument("--print-event-codes", action="store_true", help="print the table of event codes (markdown)")
    ap.add_argument("--print-rule-tables", action="store_true", help="print the generated tables of BUSINESS-RULES.md (markdown)")
''')
oedit(r'''(args.print_event_codes, event_codes_markdown)]''', r'''(args.print_event_codes, event_codes_markdown),
                (args.print_rule_tables, rule_tables_markdown)]''')

medit(r'''"doc_blocks", "_splice", "_doc_path", "_spliced_docs", "update_docs", "check_docs", "check_dir", "_resolve", "main"}''',
      r'''"doc_blocks", "_splice", "_doc_path", "_spliced_docs", "update_docs", "check_docs", "check_dir", "_resolve", "main",
              "_table_marks", "_table_block", "table_policy", "table_expiry", "table_amounts", "table_timer_label", "table_idle",
              "table_stepper", "rule_tables_markdown"}''')
medit(r'''RULE_CONSTS = {"EXPIRING_SOON_CARD_MAX_DAYS", "ALERT_MAX_DAYS", "SOON_BADGE_MAX_DAYS", "K_MISSING", "QUERY_TRIM", "KIND", "TO_BASE",''',
      r'''RULE_CONSTS = {"EXPIRING_SOON_CARD_MAX_DAYS", "ALERT_MAX_DAYS", "SOON_BADGE_MAX_DAYS", "K_MISSING", "QUERY_TRIM", "KIND", "TO_BASE",
               "DIGEST_DAYS", "DEFAULT_REMINDER_MINUTE", "TIMER_EXTEND_SECONDS", "SESSION_IDLE_SECONDS",''')


def apply(path, edits):
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    bad = []
    for i, (old, new) in enumerate(edits, 1):
        n = text.count(old)
        if n != 1:
            bad.append((path, i, n, old[:90].replace("\n", " | ")))
            continue
        text = text.replace(old, new, 1)
    return text, bad


def main():
    o_text, o_bad = apply(ORACLE, OEDITS)
    m_text, m_bad = apply(MUTATOR, MEDITS)
    if o_bad or m_bad:
        for b in o_bad + m_bad:
            print("%s: EDIT %d matched %d times: %s" % b)
        print("nothing written")
        return 1
    for path, text in ((ORACLE, o_text), (MUTATOR, m_text)):
        with open(path, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text)
    print("applied %d + %d edits" % (len(OEDITS), len(MEDITS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
