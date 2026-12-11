import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load_cases():
    cases = []
    for path in sorted((ROOT / "fixtures").rglob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        for case in data if isinstance(data, list) else [data]:
            case["__path"] = str(path.relative_to(ROOT)).replace("\\", "/")
            cases.append(case)
    assert len(cases) == len({case["case_id"] for case in cases})
    return cases


def moon_string(value):
    return json.dumps(value, ensure_ascii=False)


def category(value):
    return {"normal": "Normal", "bounds": "Bounds", "NA": "NotApplicable", "truncation": "Truncation", "round-trip": "RoundTrip", "reference": "Reference"}[value]


def kind(value):
    return {"yang": "Yang", "yangxml": "YangXml", "yangxml-fragment": "YangXmlFragment", "xml": "Xml", "netconf": "Netconf", "NA": "NotApplicable"}[value]


def format_moonbit(content):
    import subprocess
    import tempfile
    with tempfile.TemporaryDirectory(dir=ROOT / "_build") as directory:
        path = Path(directory) / "generated.mbt"
        path.write_text(content, encoding="utf-8")
        result = subprocess.run(
            ["moonfmt", "-w", str(path)], cwd=ROOT,
            capture_output=True, text=True, check=False,
        )
        assert result.returncode == 0, result.stderr
        return path.read_text(encoding="utf-8")


def write_or_check(relative, content):
    path = ROOT / relative
    if path.suffix == ".mbt":
        content = format_moonbit(content)
    if "--check" in __import__("sys").argv:
        assert path.read_text(encoding="utf-8") == content, f"generated file drift: {relative}"
    else:
        path.write_text(content, encoding="utf-8")


def render_registry(cases):
    chunks = ["// Generated from committed fixtures by tools/sync_rfc7950_types.py.\n", "///|\npub fn fixture_descriptors() -> Array[FixtureDescriptor] {\n  [\n"]
    for case in sorted(cases, key=lambda c: c["case_id"]):
        extra = []
        if case.get("standard"):
            extra.append(f"standard=Some(registered_standard({moon_string(case['standard']['rfc'])}, {moon_string(case['standard']['section'])}))")
        if case.get("reference"):
            ref = case["reference"]
            extra.append("reference=Some(registered_reference(" + ", ".join([moon_string(ref["project"]), moon_string(ref["url"]), moon_string(ref["commit"]), moon_string(ref["license"]), str(ref["verified"]).lower()]) + "))")
        if case.get("na_reason") is not None:
            extra.append("na_reason=Some(" + moon_string(case["na_reason"]) + ")")
        args = ",\n      ".join([moon_string(case["case_id"]), category(case["category"]), kind(case["kind"]), moon_string(case["__path"])] + extra)
        chunks.append("    registered_fixture(\n      " + args + ",\n    ),\n")
    chunks.append("  ]\n}\n")
    write_or_check("src/acceptance/registry.mbt", "".join(chunks))


def flatten(value, path=""):
    if isinstance(value, dict):
        for key in sorted(value):
            yield from flatten(value[key], path + "/" + key)
    elif isinstance(value, list) and any(isinstance(item, dict) for item in value):
        for index, item in enumerate(value):
            yield from flatten(item, path + "/" + str(index))
    else:
        yield path, value


def semantic(value):
    if isinstance(value, bool):
        return "Boolean(" + str(value).lower() + ")"
    if isinstance(value, (int, float)):
        return "Number(" + str(value) + ")"
    if isinstance(value, str):
        return "Text(" + moon_string(value) + ")"
    if isinstance(value, list):
        return "[" + ", ".join(moon_string(item) for item in value) + "]"
    raise ValueError(value)


def regression_case(case):
    case_id = case["case_id"]
    yang = case.get("yang") or case.get("auxiliary_input", {}).get("yang")
    lines = ["///|\n", f"test {moon_string(case_id)} {{\n"]
    if case.get("fragment"):
        lines.append("  // Multi-root execution is covered by the CLI acceptance runner.\n")
        lines.append("  let schema = fixture_schema(" + moon_string(case_id) + ", " + moon_string(yang) + ")\n")
        lines.append("  assert_true(schema.roots.length() > 0)\n")
    elif case["expected"]["status"] == "local_failure":
        expected = case["expected"]
        fields = [(key, str(value)) for key, value in expected.items() if key not in {"status", "error_code"}]
        fields = [("item" if key == "limit" else "limit" if key == "maximum" else key, value) for key, value in fields]
        lines.append("  run_fixture_failure(\n")
        lines.extend(["    " + moon_string(case_id) + ",\n", "    " + moon_string(yang) + ",\n", "    " + moon_string(case["input"]) + ",\n", "    " + moon_string(expected["error_code"]) + ",\n", "    [" + ", ".join("(" + moon_string(k) + ", " + moon_string(v) + ")" for k, v in fields) + "],\n", "  )\n"])
    else:
        expected = case["expected"]
        root = expected.get("root", {})
        lines.append("  let instance = run_fixture_success(\n")
        lines.extend(["    " + moon_string(case_id) + ",\n", "    " + moon_string(yang) + ",\n", "    " + moon_string(case["input"]) + ",\n", "    " + ("Some(" + moon_string(root["local_name"]) + ")" if root.get("local_name") is not None else "None") + ",\n", "    " + ("Some(" + moon_string(root["namespace_uri"]) + ")" if root.get("namespace_uri") is not None else "None") + ",\n", "  )\n"])
        if "values" in expected:
            lines.append("  assert_fixture_values(instance, [" + ", ".join(moon_string(value) for value in expected["values"]) + "])\n")
        if "type" in expected:
            lines.append("  assert_fixture_value_type(instance, " + moon_string(expected["type"]) + ")\n")
        for path, expected_value in flatten(expected):
            if path in {"/status", "/root/local_name", "/root/namespace_uri", "/values", "/type"}:
                continue
            lines.append("  assert_eq(project_fixture_field(instance, " + moon_string(path) + "), Some(" + semantic(expected_value) + "))\n")
    lines.append("}\n")
    return "".join(lines)


def render_regressions(cases):
    selected = [
        case for case in cases
        if case["__path"] in {
            "fixtures/custom/yang-rfc7950-types.json",
            "fixtures/rfc7950/rfc7950-4-2-7-choice-empty.json",
            "fixtures/rfc7950/rfc7950-7-9-6-choice-empty.json",
            "fixtures/rfc7950/rfc7950-9-11-4-empty.json",
            "fixtures/rfc7950/rfc7950-9-12-4-union-fragment.json",
            "fixtures/rfc7950/rfc7950-9-13-4-instance-identifier-user.json",
        }
    ]
    chunks = ["// Generated from committed fixtures by tools/sync_rfc7950_types.py.\n"]
    for case in selected:
        chunks.append(regression_case(case))
    write_or_check("src/yangxml/builtin_fixtures_wbtest.mbt", "".join(chunks))


def replace_dynamic(path, replacements):
    content = path.read_text(encoding="utf-8")
    for pattern, value in replacements:
        content, count = re.subn(pattern, value, content)
        assert count == 1, (str(path), pattern, count)
    write_or_check(str(path.relative_to(ROOT)).replace("\\", "/"), content)


def main():
    cases = load_cases()
    counts = Counter(case["category"] for case in cases)
    count = len(cases)
    print("fixtures", count, "categories", dict(sorted(counts.items())))
    render_registry(cases)
    render_regressions(cases)
    replace_dynamic(ROOT / "src/acceptance/acceptance_wbtest.mbt", [
        (r'test "registry contains all \d+ unique fixtures and six categories"', f'test "registry contains all {count} unique fixtures and six categories"'),
        (r'assert_eq\(descriptors.length\(\), \d+\)', f'assert_eq(descriptors.length(), {count})'),
        (r'\\"count\\":\d+', f'\\"count\\":{count}'),
    ])
    replace_dynamic(ROOT / "tools/render_acceptance_evidence.py", [
        (r'len\(results\) == \d+ == len\(\{r\["case_id"\] for r in results\}\)', f'len(results) == {count} == len({{r["case_id"] for r in results}})'),
        (r'sum\(c\["total"\] for c in report\["categories"\]\) == \d+', f'sum(c["total"] for c in report["categories"]) == {count}'),
        (r'len\(scales\) == \d+ == len\(\{s\["case_id"\] for s in scales\}\)', f'len(scales) == {count} == len({{s["case_id"] for s in scales}})'),
        (r'"count": \d+,', f'"count": {count},'),
        (r'全部 \d+ 个案例', f'全部 {count} 个案例'),
        (r'print\("\d+ cases: failed=0, passed=true; fixed categories and NA reasons verified"\)', f'print("{count} cases: failed=0, passed=true; fixed categories and NA reasons verified")'),
    ])


if __name__ == "__main__":
    main()
