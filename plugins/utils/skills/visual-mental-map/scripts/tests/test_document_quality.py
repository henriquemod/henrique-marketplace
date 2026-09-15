import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import build_items, compose_pdf, FONTS, measure_bundle, validate_manifest
from document_quality import artifact_digest, review_bundle, write_diagnostics
from test_manifest import manifest


class DocumentQuality(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.root = Path(self.folder.name)
        self.data = manifest()
        self.data["groups"] = [{"name": "Payment release", "content": ["payment.text", "payment.diagram"]}]

    def measure(self):
        path = self.root / "analysis.json"
        path.write_text(json.dumps(self.data))
        output = self.root / "measured"
        measure_bundle(path, output)
        return json.loads((output / "assets" / "diagnostics.json").read_text())

    def full_bundle(self):
        from PIL import Image
        output = self.root / "built"
        images = output / "assets" / "images"
        images.mkdir(parents=True)
        Image.new("RGB", (400, 200), "white").save(images / "payment.png")
        views = {"payment": {"bounds": {"width": 200, "height": 100},
                             "nodes": [{"labelBBox": {"height": 24}}], "edges": []}}
        doc = build_items(self.data, [], views, images, {"elements": [], "relationships": []})
        measured = compose_pdf(doc, output, FONTS)
        quality = {"payment": {"warnings": []}, "document": {"warnings": []}}
        (output / "assets" / "quality.json").write_text(json.dumps(quality))
        write_diagnostics(self.data, doc, measured, quality, output, False)
        review = json.loads((output / "assets" / "review.json").read_text())
        review["visual_inspection"] = "Inspected every page at reading size; all text and labels are readable."
        for decision in review["decisions"]:
            decision["reason"] = "The short example intentionally leaves room below its opening."
        return output, review

    def test_unknown_group_content_is_rejected(self):
        self.data["groups"][0]["content"].append("missing.text")
        with self.assertRaisesRegex(ValueError, "unknown content.*missing.text"):
            validate_manifest(self.data)

    def test_duplicate_group_members_are_rejected(self):
        self.data["groups"][0]["content"].append("payment.text")
        with self.assertRaisesRegex(ValueError, "unique content"):
            validate_manifest(self.data)

    def test_blank_group_names_are_rejected(self):
        self.data["groups"][0]["name"] = " "
        with self.assertRaisesRegex(ValueError, "nonempty name"):
            validate_manifest(self.data)

    def test_a_split_explanation_reports_a_measured_fresh_page_candidate(self):
        self.data["pages"][0]["cells"].pop()
        self.data["pages"].append({"columns": [1], "rows": [1], "cells": [
            {"row": 0, "column": 0, "content": ["payment.diagram"]}]})
        report = self.measure()
        warning = next(d for d in report["diagnostics"] if d.get("group") == "Payment release")
        self.assertEqual(warning["pages"], [1, 2])
        self.assertEqual(warning["content"], ["payment.text", "payment.diagram"])
        self.assertTrue(warning["measurements"]["fits_fresh_page"])
        self.assertAlmostEqual(warning["measurements"]["width_pt"], 487.276, places=2)
        self.assertLess(warning["measurements"]["height_pt"], warning["measurements"]["available_height_pt"])

    def test_an_explanation_larger_than_a_page_requests_a_meaningful_split(self):
        self.data["sections"][0]["paragraphs"] = ["Payment must arrive before packing can start. " * 400]
        self.data["pages"][0]["cells"].pop()
        self.data["pages"].append({"columns": [1], "rows": [1], "cells": [
            {"row": 0, "column": 0, "content": ["payment.diagram"]}]})
        report = self.measure()
        warning = next(d for d in report["diagnostics"] if d.get("group") == "Payment release")
        self.assertFalse(warning["measurements"]["fits_fresh_page"])
        self.assertIn("meaningful boundary", warning["suggestion"])

    def test_measurement_retains_oversized_content_and_reports_structural_errors(self):
        self.data["summary"] = ["The full explanation stays in the artifact. " * 400]
        report = self.measure()
        self.assertTrue(any(d["severity"] == "error" for d in report["diagnostics"]))
        doc = json.loads((self.root / "measured/assets/document.json").read_text())
        self.assertEqual(doc["pages"][0]["cells"][0]["items"][1]["paragraphs"], self.data["summary"])

    def test_sparse_cells_and_large_gaps_have_measurements_and_repairs(self):
        report = self.measure()
        sparse = next(d for d in report["diagnostics"] if d["message"] == "Sparse content cell")
        gap = next(d for d in report["diagnostics"] if d["message"] == "Large gap between aligned cells")
        self.assertLess(sparse["measurements"]["used_fraction"], 0.45)
        self.assertGreater(gap["measurements"]["gap_pt"], 36)
        self.assertIn("row", gap["suggestion"])
        self.assertEqual(report["review_status"], "pending")

    def test_large_text_blocks_are_editorial_warnings(self):
        self.data["sections"][0]["paragraphs"] = ["Payment must precede packing. " * 100]
        report = self.measure()
        warning = next(d for d in report["diagnostics"] if d["message"] == "Large text block")
        self.assertEqual(warning["severity"], "warning")
        self.assertGreater(warning["measurements"]["height_pt"], warning["measurements"]["recommended_max_pt"])

    def test_headings_longer_than_three_lines_are_editorial_warnings(self):
        self.data["title"] = "Payment controls packing and dispatch across the entire delivery process " * 6
        report = self.measure()
        warning = next(d for d in report["diagnostics"] if d["message"] == "Heading exceeds three lines")
        self.assertEqual(warning["content"], ["intro"])
        self.assertGreater(warning["measurements"]["height_pt"], warning["measurements"]["three_line_height_pt"])

    def test_accepting_every_warning_records_reasons_and_a_ready_verdict(self):
        output, review = self.full_bundle()
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        result = review_bundle(output, path)
        self.assertEqual(result["status"], "ready")
        self.assertEqual(result["decisions"], review["decisions"])
        self.assertEqual(json.loads((output / "assets/review-status.json").read_text())["status"], "ready")

    def test_missing_reasons_cannot_be_accepted(self):
        output, review = self.full_bundle()
        review["decisions"][0]["reason"] = " "
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        with self.assertRaisesRegex(ValueError, "reason"):
            review_bundle(output, path)

    def test_an_omitted_warning_cannot_be_accepted(self):
        output, review = self.full_bundle()
        review["decisions"].pop()
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        with self.assertRaisesRegex(ValueError, "every warning exactly once"):
            review_bundle(output, path)

    def test_a_duplicate_decision_cannot_stand_in_for_another_warning(self):
        output, review = self.full_bundle()
        review["decisions"].append(review["decisions"][0])
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        with self.assertRaisesRegex(ValueError, "every warning exactly once"):
            review_bundle(output, path)

    def test_structural_errors_cannot_be_accepted_with_a_reason(self):
        output, review = self.full_bundle()
        report_path = output / "assets/diagnostics.json"
        report = json.loads(report_path.read_text())
        report["diagnostics"][0]["severity"] = "error"
        report["artifact_digest"] = artifact_digest(output, report["diagnostics"])
        review["artifact_digest"] = report["artifact_digest"]
        report_path.write_text(json.dumps(report))
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        with self.assertRaisesRegex(ValueError, "Structural errors cannot be accepted"):
            review_bundle(output, path)

    def test_visual_inspection_is_required_even_when_reasons_are_filled(self):
        output, review = self.full_bundle()
        review["visual_inspection"] = " "
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        with self.assertRaisesRegex(ValueError, "visual inspection"):
            review_bundle(output, path)

    def test_a_changed_pdf_invalidates_previous_acceptance(self):
        output, review = self.full_bundle()
        path = self.root / "decisions.json"
        path.write_text(json.dumps(review))
        review_bundle(output, path)
        with (output / "report.pdf").open("ab") as pdf:
            pdf.write(b'\n% revised\n')
        with self.assertRaisesRegex(ValueError, "changed|stale"):
            review_bundle(output, path)
        self.assertEqual(json.loads((output / "assets/review-status.json").read_text())["status"], "pending")

    def test_measurement_only_cannot_be_certified_as_deliverable(self):
        self.measure()
        output = self.root / "measured"
        with self.assertRaisesRegex(ValueError, "full build"):
            review_bundle(output, output / "assets/review.json")


if __name__ == "__main__":
    unittest.main()
