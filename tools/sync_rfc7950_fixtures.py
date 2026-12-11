import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def write_json(relative, value):
    path = ROOT / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


na_path = ROOT / "fixtures/rfc7950/na-inventory.json"
na_cases = json.loads(na_path.read_text(encoding="utf-8"))
promoted = []
for case in na_cases:
    if case["case_id"] == "rfc7950-4-2-7-choice-empty":
        promoted.append({
            "case_id": case["case_id"], "category": "normal", "kind": "yangxml",
            "standard": case["standard"], "input": case["input"],
            "yang": "container food { choice snack { case sports-arena { leaf pretzel { type empty; } leaf beer { type empty; } } case late-night { leaf chocolate { type enumeration { enum dark; enum milk; enum first-available; } } } } }",
            "expected": {"status": "success", "root": {"local_name": "food", "namespace_uri": ""}, "choice": "snack", "case": "sports-arena", "values": ["", ""]},
            "na_reason": None,
            "derivation": "input 和 yang 分别是 RFC 7950 §4.2.7 的连续 XML/YANG 原文。执行器仅为片段补充标准 module 包装与空数据 namespace；不修改数据元素、choice/case 或 empty 类型。",
        })
    elif case["case_id"] == "rfc7950-7-9-6-choice-empty":
        promoted.append({
            "case_id": case["case_id"], "category": "round-trip", "kind": "yangxml",
            "standard": case["standard"], "input": case["input"],
            "yang": "container protocol { choice name { case a { leaf udp { type empty; } } case b { leaf tcp { type empty; } } } }",
            "expected": {"status": "success", "root": {"local_name": "protocol", "namespace_uri": ""}, "choice": "name", "case": "b", "values": [""]},
            "na_reason": None,
            "derivation": "input 和 yang 分别是 RFC 7950 §7.9.6 的连续 XML/YANG 原文。执行器仅为片段补充标准 module 包装与空数据 namespace；不改变 empty 值和所选 case。",
        })
    elif case["case_id"] == "rfc7950-9-11-4-empty":
        promoted.append({
            "case_id": case["case_id"], "category": "normal", "kind": "yangxml",
            "standard": case["standard"], "input": case["input"],
            "yang": "leaf enable-qos { type empty; }",
            "expected": {"status": "success", "root": {"local_name": "enable-qos", "namespace_uri": ""}, "type": "empty", "value": ""},
            "na_reason": None,
            "derivation": "input 和 yang 分别是 RFC 7950 §9.11.4 的连续 XML/YANG 原文。执行器仅为片段补充标准 module 包装与空数据 namespace。",
        })
    elif case["case_id"] == "rfc7950-9-12-4-union-fragment":
        promoted.append({
            "case_id": case["case_id"], "category": "round-trip", "kind": "yangxml-fragment", "fragment": True,
            "standard": case["standard"], "input": case["input"],
            "yang": "list filter { key name; leaf name { type string; } } leaf outbound-filter { type union { type leafref { path \"/filter/name\"; } type enumeration { enum default-filter; } } }",
            "expected": {"status": "success", "fragment_roots": [{"root_name": "filter", "namespace_uri": ""}, {"root_name": "outbound-filter", "namespace_uri": ""}], "type": "union", "value": "http", "member_type": "leafref"},
            "na_reason": None,
            "derivation": "input 和 yang 分别是 RFC 7950 §9.12.4 的连续 XML/YANG 原文；省略号只省略 list 的非关键节点。执行器仅补充标准 module 包装与空数据 namespace。该例验证词法与目标类型，不宣称完成 leafref 实例存在性求值。",
        })
    else:
        na_cases[na_cases.index(case)] = case
remove = {case["case_id"] for case in promoted}
na_cases = [case for case in na_cases if case["case_id"] not in remove]
write_json("fixtures/rfc7950/na-inventory.json", na_cases)
for case in promoted:
    write_json("fixtures/rfc7950/" + case["case_id"] + ".json", case)

path_yang = "module rfc-instance-path { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; leaf target { type instance-identifier { require-instance false; } } container system { list user { key \"name\"; leaf name { type string; } leaf type { type string; } } } }"
write_json("fixtures/rfc7950/rfc7950-9-13-4-instance-identifier-user.json", {
    "case_id": "rfc7950-9-13-4-instance-identifier-user", "category": "normal", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13.4"},
    "input": "<target xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\">/ex:system/ex:user[ex:name='fred']/ex:type</target>", "yang": path_yang,
    "expected": {"status": "success", "type": "instance-identifier", "value": "/ex:system/ex:user[ex:name='fred']/ex:type", "path_steps": 3, "path_namespace": "urn:example:system", "require_instance": False, "xpath_evaluation": False},
    "na_reason": None,
    "derivation": "词法值逐字取自 RFC 7950 §9.13.4 列表项叶例；XML 包装、默认空数据 namespace、ex 前缀声明与最小 schema 是明确补充的测试上下文，不冒充 RFC 连续 XML 原文。仅做路径/schema 校验，不求值实例存在性。",
})

custom_yang = "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }"
custom = [
    {"case_id": "custom-type-empty-content-invalid", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.11"}, "input": "<enabled>not-empty</enabled>", "yang": "leaf enabled { type empty; }", "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "empty", "value": "not-empty", "reason": "empty_contains_text"}, "na_reason": None, "derivation": "自造非法内容；依据 RFC 7950 §9.11 无值语义。"},
    {"case_id": "custom-type-empty-whitespace-invalid", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.11"}, "input": "<enabled> </enabled>", "yang": "leaf enabled { type empty; }", "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "empty", "value": " ", "reason": "empty_contains_text"}, "na_reason": None, "derivation": "自造空白内容负例；空白文本仍是 empty 节点的内容。"},
    {"case_id": "custom-type-union-int32-normal", "category": "normal", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12.4"}, "input": "<value>42</value>", "yang": "leaf value { type union { type int32; type enumeration { enum unbounded; } } }", "expected": {"status": "success", "type": "union", "value": "42", "member_type": "int32"}, "na_reason": None, "derivation": "RFC §9.12.4 的 int32/enumeration 成员组合；值、元素名、namespace 与 module 包装为自造。"},
    {"case_id": "custom-type-union-enum-normal", "category": "normal", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12.4"}, "input": "<value>unbounded</value>", "yang": "leaf value { type union { type int32; type enumeration { enum unbounded; } } }", "expected": {"status": "success", "type": "union", "value": "unbounded", "member_type": "enumeration"}, "na_reason": None, "derivation": "RFC §9.12.4 的 int32/enumeration 成员组合；元素、namespace 与 module 包装为自造。"},
    {"case_id": "custom-type-union-invalid", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12.4"}, "input": "<value>other</value>", "yang": "leaf value { type union { type int32; type enumeration { enum unbounded; } } }", "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "union", "value": "other", "reason": "no_union_member_match", "member_types": "int32,enumeration"}, "na_reason": None, "derivation": "RFC §9.12.4 成员组合上的自造非法值；不改变成员顺序。"},
    {"case_id": "custom-type-union-empty-round-trip", "category": "round-trip", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12"}, "input": "<value/>", "yang": "leaf value { type union { type empty; type string; } }", "expected": {"status": "success", "type": "union", "value": "", "member_type": "empty"}, "na_reason": None, "derivation": "自造 empty+string union 往返；成员顺序确保空值匹配 empty。"},
    {"case_id": "custom-type-union-typedef-round-trip", "category": "round-trip", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12.1"}, "input": "<value>100</value>", "yang": "typedef threshold { type int32 { range \"0..100\"; } } leaf value { type union { type threshold; type enumeration { enum unbounded; } } }", "expected": {"status": "success", "type": "union", "value": "100", "member_type": "int32"}, "na_reason": None, "derivation": "自造受限 typedef 成员与 enum 的 union；验证成员自身 range 保留且编码遵循成员类型。"},
    {"case_id": "custom-type-union-typedef-invalid", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12.1"}, "input": "<value>101</value>", "yang": "typedef threshold { type int32 { range \"0..100\"; } } leaf value { type union { type threshold; type enumeration { enum unbounded; } } }", "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "union", "value": "101", "reason": "no_union_member_match", "member_types": "threshold,enumeration"}, "na_reason": None, "derivation": "自造受限 typedef 成员负例；101 超出 range，且不在枚举中。"},
    {"case_id": "custom-type-instance-identifier-two-keys", "category": "round-trip", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13.4"}, "input": "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><enabled/><limit>unbounded</limit><target>/ex:root/ex:server[ex:ip='192.0.2.1'][ex:port='80'][ex:enabled='']</target></root>", "yang": custom_yang, "expected": {"status": "success", "type": "instance-identifier", "value": "/ex:root/ex:server[ex:ip='192.0.2.1'][ex:port='80'][ex:enabled='']", "path_steps": 2, "path_namespace": "urn:example:system", "path_key": "192.0.2.1", "xpath_evaluation": False}, "na_reason": None, "derivation": "§9.13.4 双键路径词法加入 §9.13 的 empty 键 ''，并增加 target/root 包装、namespace 和 schema；这些组合均为显式派生，不是 RFC 连续原文。"},
    {"case_id": "custom-type-instance-identifier-leaf-list", "category": "normal", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13.4"}, "input": "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:cipher[.='blowfish-cbc']</target></root>", "yang": custom_yang, "expected": {"status": "success", "type": "instance-identifier", "value": "/ex:root/ex:cipher[.='blowfish-cbc']", "path_steps": 2, "xpath_evaluation": False}, "na_reason": None, "derivation": "RFC §9.13.4 leaf-list 路径词法值与显式自造 schema/XML 包装组合。"},
    {"case_id": "custom-type-instance-identifier-position", "category": "normal", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13.4"}, "input": "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:stats/ex:port[3]</target></root>", "yang": custom_yang, "expected": {"status": "success", "type": "instance-identifier", "value": "/ex:root/ex:stats/ex:port[3]", "path_steps": 3, "xpath_evaluation": False}, "na_reason": None, "derivation": "RFC §9.13.4 无键列表位置谓词的词法值与显式自造 schema/XML 包装组合；不验证目标实例是否存在。"},
    {"case_id": "custom-type-instance-identifier-prefix-invalid", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13.2"}, "input": "<root xmlns=\"urn:example:system\"><target>/bad:root</target></root>", "yang": custom_yang, "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "instance-identifier", "value": "/bad:root", "reason": "unknown_namespace_prefix:bad"}, "na_reason": None, "derivation": "自造未声明前缀负例；验证 §9.13.2 的 XML 命名空间约束。"},
    {"case_id": "custom-type-instance-identifier-missing-key", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13"}, "input": "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:server[ex:ip='192.0.2.1']</target></root>", "yang": custom_yang, "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "instance-identifier", "reason": "missing_key_predicate:port"}, "na_reason": None, "derivation": "自造三键列表缺少 port/enabled 的负例；首个缺失 key 为 port。"},
    {"case_id": "custom-type-instance-identifier-position-invalid", "category": "bounds", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.13"}, "input": "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:server[0]</target></root>", "yang": custom_yang, "expected": {"status": "local_failure", "error_code": "YANG_VALUE_TYPE_ERROR", "type": "instance-identifier", "reason": "invalid_identifier:19"}, "na_reason": None, "derivation": "自造零位置与键列表组合负例；零首先违反 RFC §14 positive-integer-value 词法。"},
    {"case_id": "custom-type-union-instance-identifier-round-trip", "category": "round-trip", "kind": "yangxml", "standard": {"rfc": "RFC 7950", "section": "9.12"}, "input": "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><typed-target>/ex:root/ex:enabled</typed-target></root>", "yang": custom_yang, "expected": {"status": "success", "type": "union", "value": "/ex:root/ex:enabled", "member_type": "instance-identifier", "path_steps": 2, "xpath_evaluation": False}, "na_reason": None, "derivation": "自造 union 内嵌 instance-identifier 组合，验证 XML 命名空间上下文与语义往返。"},
]
write_json("fixtures/custom/yang-rfc7950-types.json", custom)

cases = []
for path in sorted((ROOT / "fixtures").rglob("*.json")):
    data = json.loads(path.read_text(encoding="utf-8"))
    for case in data if isinstance(data, list) else [data]:
        case["input_size"] = {"text_chars": len(case["input"])}
        cases.append(case)
assert len(cases) == len({case["case_id"] for case in cases})
print("fixtures", len(cases), "files", len(list((ROOT / 'fixtures').rglob('*.json'))))
print("new custom cases", len(custom))
