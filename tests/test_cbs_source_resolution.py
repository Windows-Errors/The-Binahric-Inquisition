"""Synthetic comparator regressions; not a Windows servicing test."""
import copy
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source/references/cbs-source-resolution"
DIST = ROOT / "plugins/windows-update-recovery/references/cbs-source-resolution"
FIXTURES = ROOT / "tests/fixtures/cbs-source-resolution"
SPEC = importlib.util.spec_from_file_location("match_sources", SOURCE / "match_sources.py")
MATCH = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MATCH)


def fixture(name):
    return json.loads((FIXTURES / (name + ".json")).read_text(encoding="utf-8"))


def profiles(tx):
    return {p["id"] for p in tx["profiles"]}


class SourceResolutionTests(unittest.TestCase):
    def test_checkpoint_multiple_identities_and_versions(self):
        tx, related = MATCH.analyze(fixture("checkpoint-multiple-versions"))["transactions"]
        b, n, s = tx["requests"]
        self.assertEqual(b["status"], "exact-extracted-candidate")
        self.assertEqual(b["exactCandidates"][0]["sourceBuild"], "26100.1742")
        self.assertEqual(b["identity"]["version"], "10.0.26100.1")
        self.assertEqual(n["status"], "reference-only")
        self.assertEqual(s["status"], "exact-extracted-candidate")
        self.assertEqual(s["exactCandidates"][0]["sourceBuild"], "26100.10013")
        self.assertEqual(tx["context"]["targetBuild"], "26300.10248")
        self.assertTrue({"checkpoint-manifest", "feature-dependency", "metadata-only"} <= profiles(tx))
        self.assertIsNone(related["repository"])
        self.assertEqual(tx["repository"], MATCH.ERROR_REPO)
        self.assertFalse(b["repairSourceVerified"])
        self.assertEqual(tx["verification"]["storeHealth"], "unverified")

    def test_reject_independent_identity_dimensions(self):
        b, n, s = MATCH.analyze(fixture("checkpoint-multiple-versions"))["transactions"][0]["requests"]
        def rejected(req, id):
            return next(c["differences"] for c in req["rejectedCandidates"] if c["id"] == id)
        self.assertIn("version", rejected(b, "newer-wrong"))
        self.assertIn("architecture", rejected(n, "satellite-member"))
        self.assertIn("language", rejected(s, "wrong-satellite"))

    def test_reverse_delta_not_payload_or_forward(self):
        tx = MATCH.analyze(fixture("reverse-delta"))["transactions"][0]
        r = tx["requests"][0]
        self.assertEqual(r["status"], "exact-listing-only")
        self.assertEqual([c["id"] for c in r["exactCandidates"]], ["reverse-listed"])
        rejected = {c["id"]: c["differences"] for c in r["rejectedCandidates"]}
        self.assertIn("artifactType", rejected["current-payload"])
        self.assertIn("artifactPath", rejected["forward-delta"])
        self.assertIn("componentSuffix", rejected["wrong-suffix"])
        self.assertIn("version", rejected["wrong-version"])
        self.assertIn("reverse-differential", profiles(tx))
        self.assertNotIn("feature-dependency", profiles(tx))
        self.assertIsNone(tx["repository"])
        self.assertEqual(tx["verification"]["storeHealth"], "corruption-reported")

    def test_mismatched_fod(self):
        tx = MATCH.analyze(fixture("fod-mismatch"))["transactions"][0]
        self.assertEqual(tx["requests"][0]["status"], "no-exact-candidate")
        self.assertTrue({"feature-dependency", "source-identity-mismatch"} <= profiles(tx))

    def test_commit_is_not_repair(self):
        first, second, third = MATCH.analyze(fixture("removal-and-commit"))["transactions"]
        self.assertIn("removal-with-commit", profiles(first))
        self.assertTrue(first["verification"]["committed"])
        self.assertEqual(first["verification"]["storeHealth"], "unverified")
        self.assertFalse(first["verification"]["repairVerified"])
        self.assertEqual(second["verification"]["storeHealth"], "corruption-reported")
        self.assertNotIn("removal-with-commit", profiles(second))
        self.assertIn("managed-hotpatch", profiles(third))
        self.assertIn("insufficient-identity", profiles(third))

    def test_conflicting_hashes_fail_closed(self):
        tx = MATCH.analyze(fixture("conflicting-hash"))["transactions"][0]
        self.assertEqual(tx["requests"][0]["status"], "conflicting-extracted-hashes")
        self.assertIn("conflicting-artifacts", profiles(tx))
        self.assertFalse(tx["verification"]["repairVerified"])

    def test_missing_identity_fields_are_not_guessed(self):
        for key in ("language", "version", "architecture", "token"):
            with self.subTest(key=key):
                case = fixture("fod-mismatch")
                del case["transactions"][0]["requests"][0]["identity"][key]
                with self.assertRaises(ValueError):
                    MATCH.analyze(case)

    def test_payload_profile_and_exact_artifact(self):
        case = fixture("fod-mismatch")
        req = case["transactions"][0]["requests"][0]
        req.update(artifactType="payload", artifactPath="synthetic.dll")
        candidate = case["candidates"][0]
        candidate.update(identity=copy.deepcopy(req["identity"]), artifactType="payload", artifactPath="synthetic.dll")
        tx = MATCH.analyze(case)["transactions"][0]
        self.assertIn("missing-payload", profiles(tx))
        self.assertNotIn("checkpoint-manifest", profiles(tx))
        self.assertEqual(tx["requests"][0]["status"], "exact-extracted-candidate")

    def test_extracted_requires_digest(self):
        case = fixture("fod-mismatch")
        del case["candidates"][0]["sha256"]
        with self.assertRaises(ValueError):
            MATCH.analyze(case)

    def test_symbol_and_hresult_conflict(self):
        case = fixture("fod-mismatch")
        case["transactions"][0]["symbol"] = "CBS_E_STORE_CORRUPTION"
        with self.assertRaises(ValueError):
            MATCH.analyze(case)

    def test_duplicate_candidate_rejected(self):
        case = fixture("fod-mismatch")
        case["candidates"].append(copy.deepcopy(case["candidates"][0]))
        with self.assertRaises(ValueError):
            MATCH.analyze(case)

    def test_conflicting_health_observations(self):
        case = fixture("removal-and-commit")
        case["transactions"][1]["observations"].append({"kind":"store-healthy","evidence":"Synthetic contradictory report"})
        tx = MATCH.analyze(case)["transactions"][1]
        self.assertEqual(tx["verification"]["storeHealth"], "conflicting-observations")
        self.assertFalse(tx["verification"]["repairVerified"])

    def test_generated_reference_parity(self):
        for name in ("README.md", "profiles.json", "match_sources.py"):
            self.assertEqual((SOURCE / name).read_bytes(), (DIST / name).read_bytes(), name)

    def test_distributed_cli(self):
        run = subprocess.run([sys.executable, "-B", str(DIST / "match_sources.py"), str(FIXTURES / "reverse-delta.json")], capture_output=True, text=True, check=True)
        self.assertEqual(json.loads(run.stdout), MATCH.analyze(fixture("reverse-delta")))


if __name__ == "__main__":
    unittest.main()
