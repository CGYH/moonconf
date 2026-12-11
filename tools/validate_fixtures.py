#!/usr/bin/env python3
"""Validate committed moonconf fixture structure without executing protocol code."""

import json
from collections import Counter
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
FIXTURES = ROOT / "fixtures"
EXPECTED_CATEGORIES = {"normal", "bounds", "NA", "truncation", "round-trip", "reference"}
REPRESENTATIVES = {
    "rfc6241-hello",
    "rfc6241-get-config",
    "rfc6241-edit-config-error",
}


def load_cases():
    files = sorted(FIXTURES.rglob("*.json"))
    assert files, "no JSON fixtures found"
    cases = []
    for path in files:
        data = json.loads(path.read_text(encoding="utf-8"))
        entries = data if isinstance(data, list) else [data]
        for entry in entries:
            assert isinstance(entry, dict), f"non-object case in {path}"
            entry["__path"] = str(path.relative_to(ROOT)).replace("\\", "/")
            cases.append(entry)
    return files, cases


def validate_xml_text(text):
    frames = [part.strip() for part in text.split("]]>]]>") if part.strip()]
    assert frames, "expected at least one XML frame"
    for frame in frames:
        ET.fromstring(frame)


def main():
    files, cases = load_cases()
    ids = [case.get("case_id") for case in cases]
    assert all(isinstance(case_id, str) and case_id for case_id in ids)
    assert len(ids) == len(set(ids)), "duplicate case_id"
    by_id = {case["case_id"]: case for case in cases}
    assert REPRESENTATIVES <= set(ids), "representative fixture missing"
    assert EXPECTED_CATEGORIES <= {case.get("category") for case in cases}

    for case in cases:
        assert case.get("expected", {}).get("status"), case["case_id"]
        assert "input" in case and "na_reason" in case, case["case_id"]
        if case["category"] == "NA":
            assert case["expected"]["status"] == "na", case["case_id"]
            assert case["na_reason"], case["case_id"]
        else:
            assert case["na_reason"] is None, case["case_id"]
        reference = case.get("reference")
        if case["category"] == "reference":
            assert reference and reference.get("verified") is True, case["case_id"]
            assert len(reference.get("commit", "")) == 40, case["case_id"]
            assert reference.get("license") and reference.get("url"), case["case_id"]

        text = case["input"]
        lowered = text.lower()
        assert "<cleartext-private-key>" not in lowered, case["case_id"]
        assert "-----begin" not in lowered and "private key-----" not in lowered
        if "input_size" in case:
            assert case["input_size"]["text_chars"] == len(text), case["case_id"]

    for case_id in REPRESENTATIVES | {
        "reference-libnetconf2-config-excerpt",
        "reference-sysrepo-subscriptions-xml",
    }:
        validate_xml_text(by_id[case_id]["input"])

    edit_error = by_id["rfc6241-edit-config-error"]
    assert edit_error["expected"]["status"] == "protocol_error"
    assert edit_error["expected"]["errors"][0]["error_info"]
    assert "编辑组合" in edit_error["derivation"]

    counts = Counter(case["category"] for case in cases)
    print(f"JSON files: {len(files)}")
    print(f"Cases: {len(cases)}; unique IDs: {len(set(ids))}")
    print("Categories:", dict(sorted(counts.items())))
    print("Representative/reference XML validation: PASS")
    print("Fixture structure, sizes and secret exclusions: PASS")


if __name__ == "__main__":
    main()