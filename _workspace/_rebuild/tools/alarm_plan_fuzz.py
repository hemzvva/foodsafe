# Working tool (not shipped in the kit). Usage: python3 -I _rebuild/tools/alarm_plan_fuzz.py FoodSafe-Build-Kit/tools SEED COUNT  (applies the alarm plan, plans again, expects an empty second plan)
import random, sys
from fractions import Fraction as F
sys.path.insert(0, sys.argv[1])
import rules_reference as R

def apply(timers, system, plan, auth):
    timers = {t.step: t for t in timers}
    system = {a.id: a for a in system}
    final_auth = auth
    cancelled_ids = set()
    k = 0
    for call in plan:
        if call[0] == "request":
            final_auth = random.choice(["authorized", "denied"])
    for call in plan:
        if call[0] == "cancel":
            system.pop(call[1], None)
        elif call[0] == "forget":
            t = timers[call[1]]
            timers[call[1]] = R.AlarmTimer(t.step, t.ends, None, t.title)
    for call in plan:
        if call[0] == "schedule":
            _, step, fire, title = call
            t = timers[step]
            if final_auth == "authorized":
                k += 1
                nid = "n%d" % k
                system[nid] = R.SysAlarm(nid, fire)
                timers[step] = R.AlarmTimer(t.step, t.ends, nid, t.title)
            else:
                timers[step] = R.AlarmTimer(t.step, t.ends, None, t.title)
    return list(timers.values()), list(system.values()), final_auth

def scenario(rng):
    now = F(1000)
    pool = ["a%d" % i for i in range(6)]
    n = rng.randint(0, 5)
    steps = rng.sample(range(0, 8), n)
    timers = []
    for s in steps:
        ends = F(rng.randint(-100, 3000)) + rng.choice([F(0), F(1, 2)])
        alarm = rng.choice([None] + pool)
        timers.append(R.AlarmTimer(s, ends, alarm, "T%d" % s))
    system = []
    for i in rng.sample(pool, rng.randint(0, 6)):
        fire = rng.choice([None, F(rng.randint(500, 4000))])
        if fire is not None and timers and rng.random() < 0.6:
            t = rng.choice(timers)
            fire = t.ends + rng.choice([F(0), F(1, 2), F(1), F(5), F(-1, 2), F(-3)])
        system.append(R.SysAlarm(i, fire))
    return now, timers, system, rng.choice(["authorized", "denied", "notDetermined"])

seed = int(sys.argv[2]); N = int(sys.argv[3])
rng = random.Random(seed); random.seed(seed)
bad = 0; first = None; planned = 0; nonempty = 0
for i in range(N):
    now, timers, system, auth = scenario(rng)
    plan = R.alarm_plan(timers, now, system, auth)
    if plan: nonempty += 1
    planned += len(plan)
    t2, s2, a2 = apply(timers, system, plan, auth)
    again = R.alarm_plan(t2, now, s2, a2)
    if again:
        bad += 1
        if first is None: first = (timers, system, auth, plan, again)
print("scenarios", N, "with a non-empty first plan", nonempty, "calls planned", planned, "second plan not empty", bad)
if first: print(first)
