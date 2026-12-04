# Working tool (not shipped in the kit). Usage: python3 -I _rebuild/tools/policy_teeth.py FoodSafe-Build-Kit  (changes each policy constant by one step and counts the vectors with unchanged input and a changed expected value)
import sys, json, types, collections
root = sys.argv[1]
src = open(root + "/tools/rules_reference.py").read()
base = json.load(open(root + "/03-ENGINEERING/fixtures/rules-vectors.json"))["rules"]
def run(s):
    mod = types.ModuleType("rr_teeth")
    mod.__dict__["__file__"] = root + "/tools/rules_reference.py"
    exec(compile(s, root + "/tools/rules_reference.py", "exec"), mod.__dict__)
    out = json.loads(json.dumps(mod.vectors(), sort_keys=True))
    return out["rules"] if "rules" in out else out
same = run(src)
def key(rule, v): return (rule, v["name"])
def index(rules):
    d = {}
    for rule, lst in rules.items():
        for v in lst: d[key(rule, v)] = v
    return d
B = index(base)
S = index(same)
print("unchanged source: vectors", len(S), "| equal to committed file:", all(k in B and json.dumps(B[k], sort_keys=True) == json.dumps(S[k], sort_keys=True) for k in S) and len(S) == len(B))
changes = [
 ("alertMaxDays", "ALERT_MAX_DAYS = 2", "ALERT_MAX_DAYS = 3"),
 ("expiringSoonCardMaxDays", "EXPIRING_SOON_CARD_MAX_DAYS = 1", "EXPIRING_SOON_CARD_MAX_DAYS = 2"),
 ("soonBadgeMaxDays", "SOON_BADGE_MAX_DAYS = 3", "SOON_BADGE_MAX_DAYS = 4"),
 ("kMissing", "K_MISSING = 1  #", "K_MISSING = 2  #"),
 ("digestDays", "DIGEST_DAYS = 14", "DIGEST_DAYS = 13"),
 ("defaultReminderMinute", "DEFAULT_REMINDER_MINUTE = 1080", "DEFAULT_REMINDER_MINUTE = 1081"),
 ("timerExtendSeconds", "TIMER_EXTEND_SECONDS = 60", "TIMER_EXTEND_SECONDS = 61"),
 ("sessionIdleSeconds", "SESSION_IDLE_SECONDS = 6 * 3600", "SESSION_IDLE_SECONDS = 6 * 3600 + 1"),
 ("alarmSyncToleranceSeconds", "ALARM_SYNC_TOLERANCE_SECONDS = 1 ", "ALARM_SYNC_TOLERANCE_SECONDS = 2 "),
 ("reportAttachmentMaxBytes", "REPORT_ATTACHMENT_MAX_BYTES = 262144", "REPORT_ATTACHMENT_MAX_BYTES = 262145"),
 ("reportEventLines", "REPORT_EVENT_LINES = 40 ", "REPORT_EVENT_LINES = 41 "),
 ("reportNoteMax", "REPORT_NOTE_MAX = 500 ", "REPORT_NOTE_MAX = 501 "),
 ("reportFactMax", "REPORT_FACT_MAX = 60 ", "REPORT_FACT_MAX = 61 "),
 ("logMaxLines", "LOG_MAX_LINES = 200 ", "LOG_MAX_LINES = 201 "),
 ("eventDetailMax", "EVENT_DETAIL_MAX = 64 ", "EVENT_DETAIL_MAX = 65 "),
 ("queryTrim without CR", 'QUERY_TRIM = " \\t\\n\\r"', 'QUERY_TRIM = " \\t\\n"'),
]
for name, old, new in changes:
    assert src.count(old) == 1, (name, src.count(old))
    try:
        M = index(run(src.replace(old, new)))
    except Exception as e:
        print("%-28s CRASH %s" % (name, type(e).__name__)); continue
    fail = collections.Counter(); input_changed = 0
    for k, v in B.items():
        m = M.get(k)
        if m is None or json.dumps(m["input"], sort_keys=True) != json.dumps(v["input"], sort_keys=True):
            input_changed += 1; continue
        if json.dumps(m["expected"], sort_keys=True) != json.dumps(v["expected"], sort_keys=True):
            fail[k[0]] += 1
    print("%-28s unchanged input, expected changes: %2d  %s | input changed or missing: %d" % (name, sum(fail.values()), dict(sorted(fail.items())), input_changed))
