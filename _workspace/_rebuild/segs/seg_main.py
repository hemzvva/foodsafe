

# ============================================================================= DOCUMENT BLOCKS AND COMMAND LINE
# The generated blocks of the engineering documents: (path from the kit root, begin marker, end marker, the function that writes the block,
# markers included). A document that does not exist yet is skipped; a document that exists must hold each of its markers exactly once.
DOC_BLOCKS = [
    ("03-ENGINEERING/TESTING.md", BEGIN_MARK, END_MARK, fixtures_markdown),
    ("03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md", ALARM_BEGIN, ALARM_END, alarm_cases_markdown),
    ("03-ENGINEERING/FIELD-QUALITY.md", REPORT_BEGIN, REPORT_END, report_example_markdown),
    ("03-ENGINEERING/FIELD-QUALITY.md", CODES_BEGIN, CODES_END, event_codes_markdown),
]


def doc_blocks() -> List[Tuple[str, str, str, str]]:
    """The generated blocks, written fresh: (path, begin marker, end marker, text from the begin marker to the end marker)."""
    return [(path, begin, end, write()) for path, begin, end, write in DOC_BLOCKS]


def _splice(doc: str, begin: str, end: str, block: str) -> Optional[str]:
    """`doc` with the text from `begin` to the end of `end` replaced by `block`; None when the markers are not there once each, in order."""
    if doc.count(begin) != 1 or doc.count(end) != 1:
        return None
    i, j = doc.index(begin), doc.index(end)
    if j < i:
        return None
    return doc[:i] + block + doc[j + len(end):]


def _doc_path(rel: str) -> str:
    return os.path.join(KIT, *rel.split("/"))


def _spliced_docs() -> Tuple[Dict[str, str], Dict[str, str], List[str], List[str]]:
    """Returns (documents as they are, documents with fresh blocks, paths not written yet, problems)."""
    before: Dict[str, str] = {}
    after: Dict[str, str] = {}
    absent: List[str] = []
    problems: List[str] = []
    for path, begin, end, block in doc_blocks():
        full = _doc_path(path)
        if not os.path.exists(full):
            if path not in absent:
                absent.append(path)
            continue
        if path not in before:
            with open(full, encoding="utf-8") as fh:
                before[path] = after[path] = fh.read()
        new = _splice(after[path], begin, end, block)
        if new is None:
            problems.append("%s: the marker pair %s ... %s is missing, repeated or out of order" % (path, begin[:48], end[:32]))
        else:
            after[path] = new
    return before, after, absent, problems


def update_docs() -> int:
    """Rewrite the generated blocks of the engineering documents that exist. Returns the number of documents changed."""
    before, after, absent, problems = _spliced_docs()
    if problems:
        for p in problems:
            print("ERROR:", p)
        raise SystemExit(1)
    changed = 0
    for path in absent:
        print("skipped %s: the document is not written yet" % path)
    for path in sorted(after):
        if after[path] != before[path]:
            with open(_doc_path(path), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(after[path])
            changed += 1
            print("updated %s" % path)
    print("update-docs: %d document%s changed" % (changed, "" if changed == 1 else "s"))
    return changed


def check_docs() -> List[str]:
    """The problems of the generated blocks: a marker pair that is wrong, or a block that is out of date."""
    before, after, absent, problems = _spliced_docs()
    for path in absent:
        print("note: %s is not written yet" % path)
    for path in sorted(after):
        if after[path] != before[path]:
            problems.append("%s: a generated block is out of date (run --update-docs)" % path)
    return problems


def check_dir(directory: str) -> List[str]:
    """The problems of a fixtures folder: a file that is missing or differs from a fresh run."""
    problems: List[str] = []
    for name, want in sorted(emit_files().items()):
        full = os.path.join(directory, name)
        if not os.path.exists(full):
            problems.append("%s: missing" % name)
            continue
        with open(full, encoding="utf-8", newline="") as fh:
            if fh.read() != want:
                problems.append("%s: differs from a fresh run (run --emit)" % name)
    return problems


def _resolve(directory: str) -> str:
    """A relative folder is read from the kit root, so the command works from any current folder."""
    return directory if os.path.isabs(directory) else os.path.join(KIT, directory)


def main(argv: List[str]) -> int:
    import argparse
    ap = argparse.ArgumentParser(prog="rules_reference.py", allow_abbrev=False, description=__doc__.split("\n")[0])
    ap.add_argument("--emit", metavar="DIR", help="after the self-test, write the fixture files into DIR (relative to the kit root)")
    ap.add_argument("--check", metavar="DIR", help="after the self-test, compare DIR and the generated blocks of the documents with a fresh run")
    ap.add_argument("--update-docs", action="store_true", help="rewrite the generated blocks of the engineering documents")
    ap.add_argument("--print-fixtures", action="store_true", help="print the fixture tables (markdown)")
    ap.add_argument("--print-alarm-cases", action="store_true", help="print the table of alarm-plan cases (markdown)")
    ap.add_argument("--print-report-example", action="store_true", help="print the example problem report (markdown)")
    ap.add_argument("--print-event-codes", action="store_true", help="print the table of event codes (markdown)")
    args = ap.parse_args(argv)
    printers = [(args.print_fixtures, fixtures_markdown), (args.print_alarm_cases, alarm_cases_markdown),
                (args.print_report_example, report_example_markdown), (args.print_event_codes, event_codes_markdown)]
    asked = [write for flag, write in printers if flag]
    if asked:
        for write in asked:
            print(write())
        return 0
    try:
        n = selftest()
    except AssertionError as e:
        print("SELF-TEST FAILED: %s" % e)
        print("rules_reference: FAILED")
        return 1
    print("self-test: %d hand-checked cases passed" % n)
    failed = False
    if args.emit:
        folder = _resolve(args.emit)
        os.makedirs(folder, exist_ok=True)
        files = emit_files()
        for name, text in sorted(files.items()):
            with open(os.path.join(folder, name), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
        rules = vectors()
        print("emit: wrote %d files into %s; %d vectors for %d rules" % (len(files), folder, sum(len(v) for v in rules.values()), len(rules)))
    if args.update_docs:
        update_docs()
    if args.check:
        problems = check_dir(_resolve(args.check)) + check_docs()
        for p in problems:
            print("CHECK FAILED:", p)
        if problems:
            failed = True
        else:
            print("check: the fixture files and the generated blocks match a fresh run")
    print("rules_reference: %s (%d hand-checked cases)" % ("FAILED" if failed else "OK", n))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
