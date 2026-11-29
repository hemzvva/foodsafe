
    # B-26 the event log: dates, details, lines, the closed list, the newest lines, the limits
    for epoch_ in [0, 86399, 951782400, 1709164800, 1776504067, 4107542399, 4107542400, 253402300799, 253402300800, -1]:
        add("B-26", "date text %d" % epoch_, {"kind": "utc", "epoch": epoch_}, utc_text(epoch_))
    for raw_ in ["NSCocoaErrorDomain:134030", "a b\nc", "café", "café", "a|b", "", "ok", "n=3", "a=b-c_d.e:f", "tab\there",
                 "日本語", "\U0001F600", "x" * 100, "Z" * 64, "Z" * 65]:
        add("B-26", "detail %r (%d scalars)" % (raw_[:12], len(raw_)), {"kind": "detail", "raw": raw_}, detail_text(raw_))
    for epoch_, code_, det_ in [(1776504067, "alarm.schedule", "ok"), (1776504067, "app.launch", ""), (1776504067, "cook.finish", "used=7"),
                                (1776504067, "cook.explode", ""), (-1, "app.launch", ""), (0, "app.memory", ""),
                                (1776504067, "store.save.fail", "update:NSCocoaErrorDomain:134030"), (1776504067, "alarm.schedule", "my error!"),
                                (1776504067, "", "x"), (1776504067, "APP.LAUNCH", ""), (253402300800, "state.invalid", "step-order")]:
        add("B-26", "event line %s %s" % (code_ or "(empty code)", epoch_), {"kind": "eventLine", "epoch": epoch_, "code": code_, "detail": det_},
            event_line(epoch_, code_, det_))
    add("B-26", "the closed list of event codes", {"kind": "eventCodes"}, list(EVENT_CODE_NAMES))
    for n_lines_, keep_ in [(0, 3), (2, 3), (3, 3), (5, 3), (4, 0), (1, 1), (250, 200), (200, 200), (201, 200)]:
        lines_ = ["l%d" % k for k in range(n_lines_)]
        add("B-26", "log keep %d lines, newest %d" % (n_lines_, keep_), {"kind": "logKeep", "lines": lines_, "max": keep_}, log_keep(lines_, keep_))
    add("B-26", "the limits of the log", {"kind": "limits"}, {"logMaxLines": LOG_MAX_LINES, "detailMax": EVENT_DETAIL_MAX})

    # B-25 the problem report: facts, notes, attachments, the limits, the whole text
    for raw_ in ["iPhone16,2", "  iPhone\t16 \n", "", None, "   ", "a\u0000b", "a\u007fb", "café", "\U0001F600 ok", "x" * 60, "x" * 61, "x" * 59 + " z", "x" * 100]:
        add("B-25", "fact %r (%d scalars)" % (None if raw_ is None else raw_[:12], 0 if raw_ is None else len(raw_)), {"kind": "fact", "raw": raw_}, fact_text(raw_))
    for raw_ in ["hello", "  hello\r\nworld \r\n", "", None, "\r", " \t\n ", "a\rb", "a\r\nb\r\n\r\nc", "line one\n\nline two", "tab\there",
                 "y" * 500, "y" * 501, "y" * 600, "y" * 499 + " z"]:
        add("B-25", "note %r (%d scalars)" % (None if raw_ is None else raw_[:12], 0 if raw_ is None else len(raw_)), {"kind": "note", "raw": raw_}, note_text(raw_))
    for sizes_, limit_ in [([], 262144), ([300000, 10], 262144), ([262144], 262144), ([262145], 262144), ([200000, 62144, 1], 262144),
                           ([200000, 62144], 262144), ([5], 262144), ([0, 0], 10), ([100, 200, 300], 250), ([100, 200, 300], 300), ([100, 200, 300], 600),
                           ([10, 300000, 5], 262144)]:
        state_, n_files_, n_bytes_ = attachment_plan(sizes_, limit_)
        add("B-25", "attachments %r within %d" % (sizes_, limit_), {"kind": "attachment", "sizes": sizes_, "limit": limit_},
            {"state": state_, "files": n_files_, "bytes": n_bytes_})
    add("B-25", "the limits and words of the report", {"kind": "limits"}, {
        "firstLine": REPORT_FIRST_LINE, "attachmentMaxBytes": REPORT_ATTACHMENT_MAX_BYTES, "eventLines": REPORT_EVENT_LINES,
        "noteMax": REPORT_NOTE_MAX, "factMax": REPORT_FACT_MAX, "channels": list(REPORT_CHANNELS), "permissionWords": list(PERMISSION_WORDS)})
    for name_, rec_ in report_cases():
        add("B-25", "report: " + name_, {"kind": "report", "report": rec_}, {"text": build_report(rec_)})
    return V


