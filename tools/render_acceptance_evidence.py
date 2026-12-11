#!/usr/bin/env python3
"""Run moonconf CLI and reproduce committed deterministic acceptance evidence."""

import argparse
from collections import Counter
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "_build"
DOCS = ROOT / "docs"
CATEGORIES = ["normal", "bounds", "NA", "truncation", "round-trip", "reference"]
REPRESENTATIVES = {
    "rfc6241-hello": "success",
    "rfc6241-get-config": "success",
    "rfc6241-edit-config-error": "protocol_error",
}


def run_cli(arguments):
    command = ["moon", "run", "cmd/moonconf", "--target", "native", "--", *arguments]
    result = subprocess.run(command, cwd=ROOT, capture_output=True, check=False)
    assert result.returncode == 0, (arguments, result.returncode, result.stderr[-2000:])
    assert not result.stderr, (arguments, result.stderr[-2000:])
    return result.stdout, json.loads(result.stdout)


def validate_report(report):
    results = report["results"]
    assert report["passed"] is True
    assert report["profile"] == "moonconf-p0-v1"
    assert len(results) == 245 == len({r["case_id"] for r in results})
    assert [c["category"] for c in report["categories"]] == CATEGORIES
    counts = Counter((r["category"], r["verdict"]) for r in results)
    for category in report["categories"]:
        name = category["category"]
        assert category["total"] == category["passed"] + category["failed"] + category["not_applicable"]
        assert category["passed"] == counts[name, "pass"]
        assert category["failed"] == counts[name, "fail"] == 0
        assert category["not_applicable"] == counts[name, "na"]
    assert sum(c["total"] for c in report["categories"]) == 245
    assert all(r["na_reason"] for r in results if r["verdict"] == "na")
    assert all(r["path"].startswith("fixtures/") for r in results)
    assert all((ROOT / r["path"]).is_file() for r in results)
    assert report["toolchain"]["verified"] is True


def fixture_scales():
    scales = []
    for path in sorted((ROOT / "fixtures").rglob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        for case in data if isinstance(data, list) else [data]:
            declared = case.get("input_size", {}).get("text_chars")
            if declared is not None:
                assert declared == len(case["input"]), case["case_id"]
            scales.append({
                "case_id": case["case_id"],
                "category": case["category"],
                "path": str(path.relative_to(ROOT)).replace("\\", "/"),
                "text_chars": len(case["input"]),
                "max_xml_depth": case.get("input_size", {}).get("xml_depth"),
                "max_frames": case.get("input_size", {}).get("frames"),
            })
    assert len(scales) == 245 == len({s["case_id"] for s in scales})
    return scales


def render_compliance(report):
    by_id = {r["case_id"]: r for r in report["results"]}
    rules = [
        ("YANG 语句、revision、显式依赖", "spec 5.1.1.1～5.1.1.6", ["custom-yang-module-all-p0", "custom-yang-import-missing", "custom-yang-include-missing", "custom-yang-grouping-missing"]),
        ("RFC 7950 §9 全部 19 种内置类型、精确值及非法值", "spec 5.1.1.2～5.1.1.3；RFC 7950 §9.1～§9.13", ["custom-type-int64-overflow", "custom-type-uint64-bounds", "custom-type-decimal64-precision-invalid", "custom-type-identityref-invalid", "rfc7950-9-11-4-empty", "rfc7950-9-12-4-union-fragment", "rfc7950-9-13-4-instance-identifier-user"]),
        ("YANG/XML 命名空间、key、choice、空容器", "spec 5.2.1.1～5.2.1.6", ["custom-yangxml-namespace-mismatch", "custom-yangxml-list-key-conflict", "custom-yangxml-choice-conflict", "custom-yangxml-semantic-round-trip"]),
        ("hello、rpc/reply、message-id、经典分帧", "spec 5.3.1.1～5.3.1.7", ["rfc6241-hello", "custom-netconf-message-id-mismatch", "custom-netconf-consecutive-frames"]),
        ("get、get-config、edit-config 与 edit operation", "spec 5.4.1.1～5.4.1.2", ["custom-operation-get-round-trip", "custom-operation-get-config-round-trip", "custom-operation-edit-merge-round-trip", "custom-operation-edit-replace-round-trip", "custom-operation-edit-create-round-trip", "custom-operation-edit-delete-round-trip"]),
        ("copy/delete-config、lock/unlock、close-session", "spec 5.4.1.3～5.4.1.6", ["custom-operation-copy-config-round-trip", "custom-operation-delete-config-round-trip", "custom-operation-lock-round-trip", "custom-operation-unlock-round-trip", "custom-operation-close-session-round-trip", "custom-operation-edit-invalid-enum"]),
        ("rpc-error 全字段、枚举、多错误与错误分轨", "spec 5.5.1.1～5.5.1.5", ["rfc6241-edit-config-error", "custom-rpc-error-all-fields", "custom-rpc-error-multiple-order", "custom-rpc-error-type-invalid", "custom-rpc-error-severity-invalid"]),
        ("安全、限制、截断与确定性", "spec 4.1～4.3", ["custom-xml-truncated-root", "custom-yang-truncated-body", "custom-xml-depth-limit", "custom-netconf-frame-count-limit", "custom-netconf-error-count-limit"]),
        ("参考样例与范围外 NA", "spec 5.6.1", ["reference-libnetconf2-config-excerpt", "reference-sysrepo-subscriptions-xml"]),
    ]
    lines = [
        "# 当前版本合规与范围矩阵", "",
        "本文件由 `python tools/render_acceptance_evidence.py` 根据真实 native CLI 结果生成。",
        "结论仅限当前版本，不代表 RFC 全量实现、IETF 认证或真实设备互操作。", "",
        "| 当前能力 | 规格条目 | 公共实现 | fixture / 结果 | 状态 |",
        "|---|---|---|---|---|",
    ]
    interfaces = {
        "YANG 语句、revision、显式依赖": "`parse_yang` / `build_schema`",
        "RFC 7950 §9 全部 19 种内置类型、精确值及非法值": "`parse_yang_value` / `build_schema`",
        "YANG/XML 命名空间、key、choice、空容器": "`parse_instance` / `create_instance` / `encode_instance`",
        "hello、rpc/reply、message-id、经典分帧": "`decode_frames` / `encode_message` / `associate_reply`",
        "get、get-config、edit-config 与 edit operation": "operation codec / `encode_message`",
        "copy/delete-config、lock/unlock、close-session": "operation codec / `encode_message`",
        "rpc-error 全字段、枚举、多错误与错误分轨": "`NetconfMessage` / `RpcError` / acceptance envelope",
        "安全、限制、截断与确定性": "`ProcessingLimits` / XML adapter / `run_suite`",
        "参考样例与范围外 NA": "`FixtureDescriptor` / 固定参考证据",
    }
    for name, spec_ref, ids in rules:
        entries = []
        for case_id in ids:
            assert case_id in by_id, case_id
            result = by_id[case_id]
            entries.append(f"`{case_id}`={result['status']}/{result['verdict']}")
        lines.append(f"| {name} | {spec_ref} | {interfaces[name]} | {'<br>'.join(entries)} | 通过 |")
    lines += ["", "## 六类实测统计", "", "| 类别 | 通过 | 失败 | NA | 合计 |", "|---|---:|---:|---:|---:|"]
    for category in report["categories"]:
        lines.append(f"| {category['category']} | {category['passed']} | {category['failed']} | {category['not_applicable']} | {category['total']} |")
    lines += [
        "", "全部 245 个案例的独立结果、差异、输入和复现命令见 `acceptance-report.json`。",
        "RFC/NA 的逐例来源见 `rfc-example-inventory.md`、`rfc6241-inventory.md` 与",
        "`rfc7950-inventory.md`。参考项目固定 commit 与许可证见 `../THIRD_PARTY.md`。", "",
        "## 范围外与限制", "",
        "- SSH/TLS、RESTCONF、notification/event、真实 datastore、网络会话与凭据管理。",
        "- 本版本不包含 chunked framing、augment、rpc/action YANG 建模或通用 XPath 求值。",
        "- leafref 仅解析目标 schema 类型，不求值 XPath、current() 或实例存在性。",
        "- instance-identifier 已实现路径词法、限定名/谓词、namespace 绑定及路径/schema 校验；本版本不做目标实例存在性求值。",
        "- when/must/unique 的 XPath 实例求值不在本版本范围内；未求值的 when 条件显式失败。",
        "- 处理上限是防失控边界；未宣称延迟、吞吐量或资源占用 SLA。",
        "- 合法 rpc-error 是协议错误数据；本地解析失败另行诊断，二者不混计。", "",
        "## 包内契约补充证据", "",
        "- DTD/ENTITY/XXE 预拒绝：`../src/xml/xml_wbtest.mbt`。",
        "- 八操作缺字段、未知操作和离线执行拒绝：`../src/operation/operation_wbtest.mbt`。",
        "- 单失败继续、无依据 NA 拒绝、重复 ID 与模糊工具链失败：",
        "  `../src/acceptance/acceptance_wbtest.mbt`；六类固定统计与 JSON 确定性同处断言。",
        "- 每个已发布 fixture 的文本规模与实际 native CLI 环境见 `fixture-scales.json`；",
        "  声明的节点/深度/帧数等边界由对应 bounds 案例及包内测试覆盖，未声明字段保留 null。",
        "- 四目标 `moon test --target all` 的原始结果见 `../docs/acceptance.md` 当前版本记录。",
        "",
    ]
    return "\n".join(lines)


def write_or_check(path, content, check):
    text = content if isinstance(content, str) else json.dumps(content, ensure_ascii=False, indent=2) + "\n"
    if check:
        assert path.read_text(encoding="utf-8") == text, f"evidence drift: {path}"
    else:
        path.write_text(text, encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    BUILD.mkdir(exist_ok=True)
    raw, report = run_cli(["acceptance"])
    (BUILD / "task11_acceptance.json").write_bytes(raw)
    validate_report(report)
    _, repeated = run_cli(["acceptance"])
    validate_report(repeated)
    assert repeated == report
    for case_id, status in REPRESENTATIVES.items():
        _, envelope = run_cli(["fixture", case_id])
        assert envelope["case_id"] == case_id and envelope["status"] == status
        assert envelope["verdict"] == "pass" and envelope["input"] and envelope["toolchain"]["verified"]
    outputs = {
        DOCS / "acceptance-report.json": report,
        DOCS / "fixture-scales.json": {
            "environment": "native CLI on Windows; same audited fixtures used by all core targets",
            "toolchain": report["toolchain"],
            "count": 245,
            "fixtures": fixture_scales(),
        },
        DOCS / "compliance.md": render_compliance(report),
    }
    for path, content in outputs.items():
        write_or_check(path, content, args.check)
    print("245 cases: failed=0, passed=true; fixed categories and NA reasons verified")
    print("Three representative envelopes verified; repeat acceptance semantically identical")
    print("Documentation evidence " + ("matches real CLI output" if args.check else "written"))


if __name__ == "__main__":
    main()
