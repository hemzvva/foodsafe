#!/usr/bin/env python3
"""Mutation check of the rules oracle (a working tool, not shipped in the kit; PLAN-REBUILD.md section 2b drops the kit's mutation tool).

Question it answers: if the Swift port got one small thing wrong, would some test vector notice? It makes one small deliberate
mistake at a time in the rule code of `FoodSafe-Build-Kit/tools/rules_reference.py` (flip a comparison, move a number by one, flip
and/or, drop a `not`, drop one element of a sort key, change a written text, ...), rebuilds the vectors, and compares them with the
real ones. A mistake that changes no vector would pass the Swift test-suite unseen (a missing vector). The hand-checked self-test
is run too: a mistake it does not catch means the oracle itself is not pinned down by hand-derived values.

Usage (python3 -I):  python3 -I _rebuild/tools/mutate_oracle.py [--out FILE] [--only FUNCTION] [--limit N] [--list-sites]
Output: one JSON line per mistake in FILE (default _rebuild/evidence/mutation-run.jsonl) and a summary on the screen.
Statuses: killed (vectors and self-test both notice), vectors-only (self-test does not notice), selftest-only (VECTORS DO NOT
NOTICE: a vector gap), survived (neither notices: an equivalent mistake or a gap in both), crash (the oracle stops: not informative).
"""
import ast
import copy
import json
import multiprocessing
import os
import signal
import sys
import time
import types

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ORACLE = os.path.join(ROOT, "FoodSafe-Build-Kit", "tools", "rules_reference.py")
DEFAULT_OUT = os.path.join(ROOT, "_rebuild", "evidence", "mutation-run.jsonl")

# top-level functions of the oracle that are test machinery or document writers, not rules
SKIP_FUNCS = {"_aid", "_t", "_s", "_num", "_step_json", "alarm_case_input_json", "alarm_cases_markdown", "report_cases",
              "report_example_markdown", "event_codes_markdown", "I", "L", "S", "build_c1", "_item", "build_kitchens", "selftest",
              "_iso", "item_json", "content_json", "build_c2", "build_c3", "vectors", "emit_files", "fixtures_markdown",
              "doc_blocks", "_splice", "_doc_path", "_spliced_docs", "update_docs", "check_docs", "check_dir", "_resolve", "main",
              "_table_marks", "_table_block", "table_policy", "table_expiry", "table_amounts", "table_timer_label", "table_idle",
              "table_stepper", "rule_tables_markdown"}
RULE_CLASSES = {"Match", "Content"}
# module level constants that carry a rule (numbers, text tables)
RULE_CONSTS = {"EXPIRING_SOON_CARD_MAX_DAYS", "ALERT_MAX_DAYS", "SOON_BADGE_MAX_DAYS", "K_MISSING", "QUERY_TRIM", "KIND", "TO_BASE",
               "DIGEST_DAYS", "DEFAULT_REMINDER_MINUTE", "TIMER_EXTEND_SECONDS", "SESSION_IDLE_SECONDS",
               "TIER_ORDER", "TIER_TITLE", "ALARM_SYNC_TOLERANCE_SECONDS", "REPORT_FIRST_LINE", "REPORT_ATTACHMENT_MAX_BYTES",
               "REPORT_EVENT_LINES", "REPORT_NOTE_MAX", "REPORT_FACT_MAX", "LOG_MAX_LINES", "EVENT_DETAIL_MAX", "REPORT_CHANNELS",
               "EVENT_CODES", "PERMISSION_WORDS", "_DETAIL_OK"}

CMP_FLIP = {ast.Lt: ast.LtE, ast.LtE: ast.Lt, ast.Gt: ast.GtE, ast.GtE: ast.Gt, ast.Eq: ast.NotEq, ast.NotEq: ast.Eq,
            ast.In: ast.NotIn, ast.NotIn: ast.In, ast.Is: ast.IsNot, ast.IsNot: ast.Is}
BIN_FLIP = {ast.Add: ast.Sub, ast.Sub: ast.Add, ast.Mult: ast.Div, ast.Div: ast.Mult, ast.FloorDiv: ast.Mult, ast.Mod: ast.Mult,
            ast.Pow: ast.Mult}
NAME_SWAP = {"min": "max", "max": "min", "any": "all", "all": "any"}
ATTR_SWAP = {"floor": "ceil", "ceil": "floor", "startswith": "endswith", "endswith": "startswith", "strip": "lstrip", "rstrip": "lstrip",
             "lstrip": "rstrip"}


def _copy_with(node, **changes):
    n = copy.deepcopy(node)
    for k, v in changes.items():
        setattr(n, k, v)
    return n


class Mutator(ast.NodeTransformer):
    """Walks the rule parts of the module in a fixed order. `target` counts the mistakes; the one that is reached is applied."""

    def __init__(self, target, only=None):
        self.target = target
        self.only = only
        self.count = 0
        self.hit = None
        self.roots = set()
        self.func = None          # the top level name being walked
        self.sites = []           # (index, function, line, description) when listing

    # -- which parts are walked
    def visit_Module(self, node):
        new_body = []
        for child in node.body:
            name = None
            if isinstance(child, ast.FunctionDef) and child.name not in SKIP_FUNCS and child.lineno < self.limit_line:
                name = child.name
            elif isinstance(child, ast.ClassDef) and child.name in RULE_CLASSES:
                name = child.name
            elif isinstance(child, ast.Assign) and len(child.targets) == 1 and isinstance(child.targets[0], ast.Name) \
                    and child.targets[0].id in RULE_CONSTS:
                name = child.targets[0].id
            if name is not None and (self.only is None or self.only == name):
                self.func = name
                child = self.visit(child)
            new_body.append(child)
        node.body = new_body
        return node

    limit_line = 10 ** 9

    def alternatives(self, node):
        """[(description, replacement)] for this node, in a fixed order."""
        out = []
        if isinstance(node, ast.Compare):
            for i, op in enumerate(node.ops):
                flipped = CMP_FLIP.get(type(op))
                if flipped:
                    ops = list(node.ops)
                    ops[i] = flipped()
                    out.append(("comparison %s -> %s" % (type(op).__name__, flipped.__name__), _copy_with(node, ops=ops)))
        elif isinstance(node, ast.Constant):
            v = node.value
            if isinstance(v, bool):
                out.append(("%s -> %s" % (v, not v), ast.Constant(value=not v)))
            elif isinstance(v, int):
                out.append(("number %d -> %d" % (v, v + 1), ast.Constant(value=v + 1)))
                out.append(("number %d -> %d" % (v, v - 1), ast.Constant(value=v - 1)))
            elif isinstance(v, str) and not getattr(node, "_doc", False):
                out.append(("text %r -> %r" % (v[:30], (v + "Z")[:32]), ast.Constant(value=v + "Z")))
                if len(v) >= 2:
                    out.append(("text %r loses its last character" % v[:30], ast.Constant(value=v[:-1])))
        elif isinstance(node, ast.BinOp):
            flipped = BIN_FLIP.get(type(node.op))
            if flipped:
                out.append(("operator %s -> %s" % (type(node.op).__name__, flipped.__name__), _copy_with(node, op=flipped())))
        elif isinstance(node, ast.BoolOp):
            other = ast.Or if isinstance(node.op, ast.And) else ast.And
            out.append(("%s -> %s" % (type(node.op).__name__, other.__name__), _copy_with(node, op=other())))
        elif isinstance(node, ast.UnaryOp) and isinstance(node.op, (ast.Not, ast.USub)):
            out.append(("%s dropped" % type(node.op).__name__, copy.deepcopy(node.operand)))
        elif isinstance(node, (ast.If, ast.IfExp)):
            out.append(("condition negated", _copy_with(node, test=ast.UnaryOp(op=ast.Not(), operand=copy.deepcopy(node.test)))))
        elif isinstance(node, (ast.Continue, ast.Break)):
            out.append(("%s removed" % type(node).__name__.lower(), ast.Pass()))
        elif isinstance(node, ast.AugAssign):
            out.append(("update statement removed", ast.Pass()))
        elif isinstance(node, ast.Call):
            f = node.func
            if isinstance(f, ast.Name) and f.id in NAME_SWAP:
                out.append(("%s -> %s" % (f.id, NAME_SWAP[f.id]), _copy_with(node, func=ast.Name(id=NAME_SWAP[f.id], ctx=ast.Load()))))
            elif isinstance(f, ast.Attribute) and f.attr in ATTR_SWAP:
                out.append((".%s -> .%s" % (f.attr, ATTR_SWAP[f.attr]), _copy_with(node, func=_copy_with(f, attr=ATTR_SWAP[f.attr]))))
        elif isinstance(node, ast.Tuple) and len(node.elts) >= 2 and isinstance(node.ctx, ast.Load) and getattr(node, "_key", False):
            for i in range(len(node.elts)):
                elts = [copy.deepcopy(e) for j, e in enumerate(node.elts) if j != i]
                out.append(("element %d of the key dropped" % (i + 1), _copy_with(node, elts=elts)))
        return out

    def visit(self, node):
        if isinstance(node, ast.Module):
            return self.visit_Module(node)
        if isinstance(node, ast.Expr) and isinstance(node.value, ast.Constant) and isinstance(node.value.value, str):
            return node  # a docstring
        if isinstance(node, ast.Lambda) and isinstance(node.body, ast.Tuple):
            node.body._key = True
        if isinstance(node, ast.FunctionDef) and node.name in ("key", "_name_key"):
            for sub in ast.walk(node):
                if isinstance(sub, ast.Return) and isinstance(sub.value, ast.Tuple):
                    sub.value._key = True
        for desc, replacement in self.alternatives(node):
            idx = self.count
            self.count += 1
            if self.sites is not None:
                self.sites.append((idx, self.func, getattr(node, "lineno", 0), desc))
            if idx == self.target:
                self.hit = (idx, self.func, getattr(node, "lineno", 0), desc)
                return ast.copy_location(replacement, node) if hasattr(node, "lineno") else replacement
        return self.generic_visit(node)


class Timeout(Exception):
    pass


def _alarm(signum, frame):
    raise Timeout()


def load_source():
    with open(ORACLE, encoding="utf-8") as fh:
        return fh.read()


def find_limit_line(tree):
    for n in tree.body:
        if isinstance(n, ast.FunctionDef) and n.name == "I":
            return n.lineno
    return 10 ** 9


def run_module(code, name):
    mod = types.ModuleType(name)
    mod.__file__ = ORACLE
    sys.modules[name] = mod
    try:
        exec(code, mod.__dict__)
    finally:
        pass
    return mod


def flatten(v):
    """{rule: [(input json, expected json)]} for comparison."""
    out = {}
    for rule, cases in v.items():
        out[rule] = [(json.dumps(c.get("input"), sort_keys=True), json.dumps(c.get("expected"), sort_keys=True), c.get("name")) for c in cases]
    return out


def compare(base, now):
    """Returns (changed expected count, changed input count, names of the first few changed vectors)."""
    exp_changed = inp_changed = 0
    names = []
    for rule in sorted(set(base) | set(now)):
        a, b = base.get(rule, []), now.get(rule, [])
        if len(a) != len(b):
            exp_changed += abs(len(a) - len(b)) or 1
            names.append("%s: %d vectors became %d" % (rule, len(a), len(b)))
        for x, y in zip(a, b):
            if x[0] != y[0]:
                inp_changed += 1
                if len(names) < 4:
                    names.append("%s %s (input)" % (rule, x[2]))
            elif x[1] != y[1]:
                exp_changed += 1
                if len(names) < 4:
                    names.append("%s %s" % (rule, x[2]))
    return exp_changed, inp_changed, names


_STATE = {}


def _init_worker(only, lenient=False):
    _STATE["lenient"] = lenient
    src = load_source()
    tree = ast.parse(src)
    _STATE["tree"] = tree
    _STATE["only"] = only
    _STATE["limit"] = find_limit_line(tree)
    mod = run_module(compile(tree, ORACLE, "exec"), "rr_base_%d" % os.getpid())
    _STATE["base"] = flatten(mod.vectors())
    signal.signal(signal.SIGALRM, _alarm)


def _mutate_tree(target):
    tree = copy.deepcopy(_STATE["tree"])
    m = Mutator(target, _STATE["only"])
    m.limit_line = _STATE["limit"]
    m.sites = None
    tree = m.visit(tree)
    ast.fix_missing_locations(tree)
    return tree, m


def run_one(target):
    t0 = time.time()
    rec = {"index": target}
    try:
        tree, m = _mutate_tree(target)
        if m.hit is None:
            rec["status"] = "nohit"
            return rec
        rec.update({"function": m.hit[1], "line": m.hit[2], "change": m.hit[3]})
        name = "rr_mut_%d_%d" % (os.getpid(), target)
        signal.setitimer(signal.ITIMER_REAL, 3.0)
        try:
            mod = run_module(compile(tree, ORACLE, "exec"), name)
            if _STATE.get("lenient"):
                # a mutant that makes the oracle refuse a long or negative decimal is re-run with a number writer that writes the fraction instead,
                # so that the list of vectors that differ is complete (a port with the same mistake would write a wrong number, not stop)
                strict_dec = mod.dec

                def lenient_dec(v, _strict=strict_dec):
                    try:
                        return _strict(v)
                    except ValueError:
                        return "%d/%d" % (v.numerator, v.denominator)
                mod.dec = lenient_dec
            try:
                now = flatten(mod.vectors())
            except Exception as e:  # the oracle cannot even write its vectors
                rec["status"] = "crash"
                rec["detail"] = "vectors: %s: %s" % (type(e).__name__, str(e)[:80])
                return rec
            exp_changed, inp_changed, names = compare(_STATE["base"], now)
            vec_noticed = exp_changed > 0 or inp_changed > 0
            try:
                mod.selftest()
                st_noticed = False
            except AssertionError:
                st_noticed = True
            except Exception as e:
                st_noticed = True
                rec["selftest_crash"] = "%s: %s" % (type(e).__name__, str(e)[:60])
            rec.update({"vectors_changed": exp_changed, "inputs_changed": inp_changed, "first": names, "selftest_noticed": st_noticed})
            if vec_noticed and st_noticed:
                rec["status"] = "killed"
            elif vec_noticed:
                rec["status"] = "vectors-only"
            elif st_noticed:
                rec["status"] = "selftest-only"
            else:
                rec["status"] = "survived"
        finally:
            signal.setitimer(signal.ITIMER_REAL, 0)
            sys.modules.pop(name, None)
    except Timeout:
        rec["status"] = "crash"
        rec["detail"] = "timeout"
    except Exception as e:
        rec["status"] = "crash"
        rec["detail"] = "%s: %s" % (type(e).__name__, str(e)[:80])
    rec["ms"] = int((time.time() - t0) * 1000)
    return rec


def list_sites(only):
    src = load_source()
    tree = ast.parse(src)
    m = Mutator(-1, only)
    m.limit_line = find_limit_line(tree)
    m.visit(tree)
    return m.sites


def main(argv):
    out = DEFAULT_OUT
    only = None
    limit = None
    if "--out" in argv:
        out = argv[argv.index("--out") + 1]
    if "--only" in argv:
        only = argv[argv.index("--only") + 1]
    if "--limit" in argv:
        limit = int(argv[argv.index("--limit") + 1])
    rerun = argv[argv.index("--lenient-crashes") + 1] if "--lenient-crashes" in argv else None
    sites = list_sites(only)
    if "--list-sites" in argv:
        for s in sites:
            print(s)
        print(len(sites), "mistakes")
        return 0
    todo = [s[0] for s in sites]
    if rerun:
        # only the mutants that stopped the oracle over a number it refuses to write, taken from an earlier run file
        with open(rerun, encoding="utf-8") as fh:
            earlier = [json.loads(line) for line in fh]
        wanted = {r["index"] for r in earlier if r["status"] == "crash" and ("short decimal" in str(r.get("detail")) or "negative number" in str(r.get("detail")))}
        todo = [t for t in todo if t in wanted]
    if limit:
        todo = todo[:limit]
    print("%d mistakes to try" % len(todo), flush=True)
    t0 = time.time()
    results = []
    with multiprocessing.Pool(2, initializer=_init_worker, initargs=(only, bool(rerun))) as pool:
        for i, rec in enumerate(pool.imap(run_one, todo, chunksize=20), 1):
            results.append(rec)
            if i % 500 == 0:
                print("  %d done, %.0fs" % (i, time.time() - t0), flush=True)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        for rec in results:
            fh.write(json.dumps(rec, ensure_ascii=False, sort_keys=True) + "\n")
    counts = {}
    for rec in results:
        counts[rec["status"]] = counts.get(rec["status"], 0) + 1
    print("statuses:", json.dumps(counts, sort_keys=True), "in %.0fs" % (time.time() - t0))
    print("written", out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
