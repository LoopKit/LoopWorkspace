#!/usr/bin/env python3
"""Per-scenario result from a LoopUITests xcodebuild log.

CucumberSwift runs each step as its own test case and, after a step fails, reports the
remaining steps of that scenario as passed without running them. So a scenario is
failed if any step failed, and steps after the first failure are listed as not run.
"""
import re, sys, collections

case = re.compile(r"^Test Case '-\[(?P<feature>[^|\]]+)\|(?P<scenario>\S+?)(?P<n>\d*) (?P<step>\w+)\]' (?P<res>passed|failed)")
skip = re.compile(r"DIY-SKIP (?P<title>.*?) @(?P<tag>\S+): (?P<why>.*)$")
scenarios = collections.OrderedDict()
skipped = collections.OrderedDict()
for line in open(sys.argv[1], errors="replace"):
    s = skip.search(line)
    if s:
        skipped[s['title'] or s['tag']] = f"@{s['tag']}: {s['why']}"
    m = case.match(line)
    if m:
        key = f"{m['feature']} / {m['scenario']}"
        scenarios.setdefault(key, []).append((m['step'], m['res']))

failed = 0
for key, steps in scenarios.items():
    first = next((i for i, (_, r) in enumerate(steps) if r == "failed"), None)
    if first is None:
        print(f"PASS  {key}  ({len(steps)} steps)")
    else:
        failed += 1
        print(f"FAIL  {key}  at step {first + 1}/{len(steps)} {steps[first][0]}; {len(steps) - first - 1} later steps not run")
for title, why in skipped.items():
    print(f"SKIP  {title}  ({why})")
print(f"scenarios: {len(scenarios)}  passed: {len(scenarios) - failed}  failed: {failed}  skipped (DIY): {len(skipped)}")
sys.exit(1 if failed else 0)
