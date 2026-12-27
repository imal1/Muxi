import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from verify_tests import verify_bundles, verify_coverage


def bundle(kind, name, result="Passed"):
    return {
        "nodeType": kind, "name": name,
        "children": [{"nodeType": "Test Suite", "children": [
            {"nodeType": "Test Case", "name": "testExample()", "result": result}
        ]}],
    }


class VerificationTests(unittest.TestCase):
    def test_command_requires_both_readable_reports(self):
        with tempfile.TemporaryDirectory() as directory:
            def run():
                return subprocess.run(
                    [sys.executable, "-B", Path(__file__).with_name("verify_tests.py"), directory],
                    capture_output=True, text=True,
                )

            self.assertNotEqual(run().returncode, 0)
            Path(directory, "tests.json").write_text(json.dumps({"testNodes": [
                bundle("Unit test bundle", "MuxiTests.xctest"),
                bundle("UI test bundle", "MuxiUITests.xctest"),
            ]}))
            self.assertNotEqual(run().returncode, 0)
            coverage = Path(directory, "coverage.json")
            coverage.write_text("{")
            self.assertNotEqual(run().returncode, 0)
            for covered in [97, 98, 100]:
                coverage.write_text(json.dumps({"targets": [{
                    "name": "Muxi.app", "coveredLines": covered, "executableLines": 100,
                }]}))
                result = run()
                self.assertEqual(result.returncode == 0, covered >= 98, result.stderr)
                self.assertIn(f"{covered}/100", result.stdout)

    def test_summary_keeps_test_failures_and_coverage_regressions_together(self):
        with tempfile.TemporaryDirectory() as directory:
            Path(directory, "tests.json").write_text(json.dumps({"testNodes": [
                bundle("Unit test bundle", "MuxiTests", "Failed"),
                bundle("UI test bundle", "MuxiUITests", "Skipped"),
            ]}))
            Path(directory, "coverage.json").write_text(json.dumps({"targets": [
                {"name": "Muxi.app", "coveredLines": 97, "executableLines": 100},
            ]}))
            result = subprocess.run(
                [sys.executable, "-B", Path(__file__).with_name("verify_tests.py"), directory],
                capture_output=True, text=True,
            )
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("97/100", result.stdout)
            for problem in ["MuxiTests / testExample", "MuxiUITests / testExample", "below 98%"]:
                self.assertIn(problem, result.stderr)

    def test_both_bundles_must_run(self):
        unit = bundle("Unit test bundle", "MuxiTests")
        ui = bundle("UI test bundle", "MuxiUITests")
        verify_bundles({"testNodes": [{"nodeType": "Test Plan", "children": [unit, ui]}]})
        for nodes in [[], [unit], [ui], [unit, dict(ui, children=[])], [unit, dict(ui, name="Other")]]:
            with self.subTest(nodes=nodes), self.assertRaises(ValueError):
                verify_bundles({"testNodes": nodes})

    def test_skipped_and_failed_cases_are_not_successes(self):
        for result in ["Failed", "Skipped", "unknown", None]:
            with self.subTest(result=result), self.assertRaisesRegex(ValueError, "did not pass"):
                verify_bundles({"testNodes": [
                    bundle("Unit test bundle", "MuxiTests"),
                    bundle("UI test bundle", "MuxiUITests", result),
                ]})

    def test_only_the_full_application_target_counts(self):
        other = {"name": "MuxiTests.xctest", "executableLines": 100, "coveredLines": 100}
        app = {"name": "Muxi.app", "executableLines": 100, "coveredLines": 98}
        verify_coverage({"targets": [app, dict(other, coveredLines=0)]})
        for targets in [[], [other], [app, app], [other, dict(app, coveredLines=97)]]:
            with self.subTest(targets=targets), self.assertRaises(ValueError):
                verify_coverage({"targets": targets})

    def test_rejects_invalid_counts_and_rounding_up_to_98(self):
        for covered, total in [(0, 0), (-1, 100), (101, 100), (98.1, 100), (97999, 100000)]:
            with self.subTest(covered=covered, total=total), self.assertRaises(ValueError):
                verify_coverage({"targets": [{
                    "name": "Muxi.app", "coveredLines": covered, "executableLines": total,
                    "lineCoverage": 0.98,
                }]})


if __name__ == "__main__":
    unittest.main(buffer=True)
