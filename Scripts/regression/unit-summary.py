#!/usr/bin/env python3
"""Summarises a unit-test xcresult against unit-baseline.json.

Prints totals, then every failure not in the baseline, every bundle that ran fewer
tests than the baseline (a target that silently stopped running is a regression too),
and baseline failures that now pass. Exits 1 when anything new failed or went missing.
"""
import json
import subprocess
import sys

result_path, baseline_path = sys.argv[1], sys.argv[2]
baseline = json.load(open(baseline_path))

raw = subprocess.run(
    ["xcrun", "xcresulttool", "get", "test-results", "tests", "--path", result_path],
    capture_output=True, text=True,
)
if raw.returncode != 0:
    print(f"UNIT  no results: {raw.stderr.strip()[:200]}")
    sys.exit(1)

counts = {}  # bundle -> {"passed", "failed", "skipped"}
failures = {}  # "Bundle/Class/test" -> first failure message


def walk(node, bundle=None, path=()):
    kind = node.get("nodeType")
    if kind == "Unit test bundle":
        bundle = node["name"]
        counts.setdefault(bundle, {"passed": 0, "failed": 0, "skipped": 0})
    if kind == "Test Case" and bundle:
        outcome = node.get("result", "").lower()
        key = "passed" if outcome == "passed" else "skipped" if outcome == "skipped" else "failed"
        counts[bundle][key] += 1
        if key == "failed":
            test_id = "/".join((bundle,) + path + (node["name"],))
            messages = [c["name"] for c in node.get("children", []) if c.get("nodeType") == "Failure Message"]
            failures[test_id] = messages[0].splitlines()[0][:160] if messages else outcome
        return
    child_path = path + (node["name"],) if kind == "Test Suite" else path
    for child in node.get("children", []):
        walk(child, bundle, child_path)


for node in json.loads(raw.stdout)["testNodes"]:
    walk(node)

total = {k: sum(c[k] for c in counts.values()) for k in ("passed", "failed", "skipped")}
base_total = baseline["totals"]
print(f"UNIT  {total['passed']} passed / {total['failed']} failed / {total['skipped']} skipped"
      f"  (baseline {base_total['passed']}/{base_total['failed']}/{base_total['skipped']})")

known = set(baseline.get("known_failures", []))
flaky = baseline.get("known_flaky_messages", {})
flaky_hits = {t: note for t, m in failures.items() for p, note in flaky.items() if p in m}
new_failures = sorted(set(failures) - known - set(flaky_hits))
fixed = sorted(known - set(failures))
missing = []
for bundle, expected in sorted(baseline["bundles"].items()):
    ran = counts.get(bundle, {"passed": 0, "failed": 0, "skipped": 0})
    if sum(ran.values()) < expected:
        missing.append(f"{bundle}: ran {sum(ran.values())}, baseline {expected}")

for test_id in new_failures:
    print(f"NEW FAIL  {test_id}: {failures[test_id]}")
for test_id, note in sorted(flaky_hits.items()):
    print(f"FLAKY     {test_id}  [{note}]")
for line in missing:
    print(f"MISSING   {line}")
for test_id in fixed:
    print(f"NOW PASS  {test_id} (baseline failure)")
for bundle in sorted(set(counts) - set(baseline["bundles"])):
    print(f"NEW BUNDLE {bundle}: {sum(counts[bundle].values())} tests")

sys.exit(1 if new_failures or missing else 0)
