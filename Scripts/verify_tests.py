"""Validate the two Xcode test bundles and Muxi's unrounded line coverage."""

import json
import sys
from pathlib import Path


def cases(node):
    if node["nodeType"] == "Test Case":
        yield node
    for child in node.get("children", []):
        yield from cases(child)


def verify_bundles(report):
    required = {"Unit test bundle": "MuxiTests", "UI test bundle": "MuxiUITests"}
    counts = {name: 0 for name in required.values()}
    failures = []

    def visit(node):
        bundle = required.get(node["nodeType"])
        if bundle and node["name"] in (bundle, bundle + ".xctest"):
            for case in cases(node):
                if case.get("result") == "Passed":
                    counts[bundle] += 1
                else:
                    failures.append(f"{bundle} / {case['name']} did not pass ({case.get('result')})")
        else:
            for child in node.get("children", []):
                visit(child)

    for root in report["testNodes"]:
        visit(root)
    if failures:
        raise ValueError("\n".join(failures))
    for name, count in counts.items():
        if not count:
            raise ValueError(f"No tests ran in {name}")
        print(f"{name} passed {count} tests")


def verify_coverage(report):
    targets = [target for target in report["targets"] if target["name"] == "Muxi.app"]
    if len(targets) != 1:
        raise ValueError(f"Expected one Muxi.app coverage target, found {len(targets)}")
    target = targets[0]
    covered = target["coveredLines"]
    total = target["executableLines"]
    if type(covered) is not int or type(total) is not int or total <= 0 or not 0 <= covered <= total:
        raise ValueError("Invalid executable or covered line count for Muxi.app")
    print(f"Muxi.app covered {covered}/{total} executable lines ({covered / total:.4%})")
    if covered * 100 < 98 * total:
        raise ValueError("Muxi.app line coverage is below 98%")


if __name__ == "__main__":
    directory = Path(sys.argv[1])
    problems = []
    # A failing test should not hide a simultaneous coverage regression.
    for filename, check in [("tests.json", verify_bundles), ("coverage.json", verify_coverage)]:
        try:
            check(json.loads((directory / filename).read_text()))
        except (OSError, ValueError, KeyError, TypeError) as error:
            problems.append(f"{filename} — {error}")
    if problems:
        sys.stdout.flush()
        sys.exit("Test gate failed.\n" + "\n".join(problems))
