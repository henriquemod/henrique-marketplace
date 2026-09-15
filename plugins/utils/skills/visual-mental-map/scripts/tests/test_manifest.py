"""The manifest contract: schema 2 only, four styles, BCP-47 language, known label keys, a placed legend."""

import json
import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import validate_manifest, document_labels

SKILL = Path(__file__).resolve().parents[2]


def manifest():
    return {
        "schema_version": 2, "title": "Payment controls dispatch", "audience": "A developer", "objective": "Explain the gate.",
        "project": "project", "summary": ["Only paid orders proceed."],
        "sections": [{"id": "payment", "title": "Confirm payment", "paragraphs": ["Payment releases packing."],
                      "diagram": {"view": "payment", "alt": "Two boxes.", "caption": "A release condition.", "scope": "Success only."}}],
        "pages": [{"columns": [1], "rows": [1, 1], "cells": [
            {"row": 0, "column": 0, "content": ["intro", "payment.text"]},
            {"row": 1, "column": 0, "content": ["payment.diagram"]},
        ]}],
    }


class ManifestContract(unittest.TestCase):
    def test_a_visual_section_accepts_an_empty_paragraph_array(self):
        data = manifest()
        data["sections"][0]["paragraphs"] = []
        self.assertEqual(validate_manifest(data), [data["sections"][0]["diagram"]])

    def test_a_text_only_section_still_requires_paragraphs(self):
        data = manifest()
        data["sections"].append({"id": "empty", "title": "No explanation"})
        data["pages"][0]["cells"][1]["content"].append("empty.text")
        with self.assertRaisesRegex(ValueError, "section.paragraphs must be a non-empty array"):
            validate_manifest(data)

    def test_an_optional_scope_cannot_be_blank_when_supplied(self):
        data = manifest()
        data["sections"][0]["diagram"]["scope"] = " "
        with self.assertRaisesRegex(ValueError, "diagram.scope must be a non-empty string"):
            validate_manifest(data)

    def test_a_version_1_manifest_is_refused_with_the_last_skill_that_built_it(self):
        with self.assertRaisesRegex(ValueError, "version 1.1.0"):
            validate_manifest(dict(manifest(), schema_version=1))

    def test_refuses_a_style_outside_the_four_shipped_ones(self):
        with self.assertRaisesRegex(ValueError, "style must be one of"):
            validate_manifest(dict(manifest(), style="essay"))

    def test_refuses_a_label_key_the_template_never_reads(self):
        with self.assertRaisesRegex(ValueError, "labels must map"):
            validate_manifest(dict(manifest(), labels={"figur": "Abbildung"}))

    def test_refuses_a_language_that_is_not_a_bcp47_tag(self):
        with self.assertRaisesRegex(ValueError, "BCP-47"):
            validate_manifest(dict(manifest(), language="portuguese"))

    def test_refuses_the_same_view_used_by_two_sections(self):
        data = manifest()
        data["sections"].append({"id": "dispatch", "title": "Dispatch", "paragraphs": ["Dispatch follows."],
                                 "diagram": dict(data["sections"][0]["diagram"])})
        data["pages"][0]["rows"] = [1, 1, 1]
        data["pages"][0]["cells"].append({"row": 2, "column": 0, "content": ["dispatch.text", "dispatch.diagram"]})
        with self.assertRaisesRegex(ValueError, "Use each view once"):
            validate_manifest(data)

    def test_refuses_a_source_url_that_is_not_http(self):
        data = manifest()
        data["sources"] = [{"id": "notes", "title": "Notes", "reference": "Page 2", "url": "file:///etc/hosts"}]
        data["pages"][0]["cells"][1]["content"].append("sources")
        with self.assertRaisesRegex(ValueError, "https or http"):
            validate_manifest(data)

    def test_every_shipped_example_manifest_still_validates(self):
        examples = sorted((SKILL / "assets" / "example").glob("*.json"))
        self.assertEqual([p.name for p in examples], ["analysis.json", "experienced.json", "mosaic.json", "pyramid.json"])
        rejected = []
        for path in examples:
            try:
                validate_manifest(json.loads(path.read_text(encoding="utf-8")))
            except ValueError as error:
                rejected.append(f"{path.name}: {error}")
        self.assertEqual(rejected, [])

    def test_a_declared_legend_must_be_placed_in_a_cell(self):
        with self.assertRaisesRegex(ValueError, "missing=\\['legend'\\]"):
            validate_manifest(dict(manifest(), legend=True))

    def test_portuguese_documents_get_portuguese_furniture_labels(self):
        labels = document_labels(dict(manifest(), language="pt-BR"))
        self.assertEqual((labels["figure"], labels["sources"], labels["answer"]), ("Figura", "Fontes", "Resposta"))

    def test_explicit_labels_override_the_language_table(self):
        labels = document_labels(dict(manifest(), language="pt-BR", sources_title="Referências", labels={"figure": "Fig."}))
        self.assertEqual((labels["figure"], labels["sources"], labels["legend"]), ("Fig.", "Referências", "Legenda"))


if __name__ == "__main__":
    unittest.main()
