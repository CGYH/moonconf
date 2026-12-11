// Generated from committed fixtures by tools/sync_rfc7950_types.py.

///|
test "custom-type-empty-content-invalid" {
  run_fixture_failure(
    "custom-type-empty-content-invalid",
    "leaf enabled { type empty; }",
    "<enabled>not-empty</enabled>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "empty"),
      ("value", "not-empty"),
      ("reason", "empty_contains_text"),
    ],
  )
}

///|
test "custom-type-empty-whitespace-invalid" {
  run_fixture_failure(
    "custom-type-empty-whitespace-invalid",
    "leaf enabled { type empty; }",
    "<enabled> </enabled>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "empty"), ("value", " "), ("reason", "empty_contains_text")],
  )
}

///|
test "custom-type-union-int32-normal" {
  let instance = run_fixture_success(
    "custom-type-union-int32-normal",
    "leaf value { type union { type int32; type enumeration { enum unbounded; } } }",
    "<value>42</value>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "union")
  assert_eq(
    project_fixture_field(instance, "/member_type"),
    Some(Text("int32")),
  )
  assert_eq(project_fixture_field(instance, "/value"), Some(Text("42")))
}

///|
test "custom-type-union-enum-normal" {
  let instance = run_fixture_success(
    "custom-type-union-enum-normal",
    "leaf value { type union { type int32; type enumeration { enum unbounded; } } }",
    "<value>unbounded</value>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "union")
  assert_eq(
    project_fixture_field(instance, "/member_type"),
    Some(Text("enumeration")),
  )
  assert_eq(project_fixture_field(instance, "/value"), Some(Text("unbounded")))
}

///|
test "custom-type-union-invalid" {
  run_fixture_failure(
    "custom-type-union-invalid",
    "leaf value { type union { type int32; type enumeration { enum unbounded; } } }",
    "<value>other</value>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "union"),
      ("value", "other"),
      ("reason", "no_union_member_match"),
      ("member_types", "int32,enumeration"),
    ],
  )
}

///|
test "custom-type-union-empty-round-trip" {
  let instance = run_fixture_success(
    "custom-type-union-empty-round-trip",
    "leaf value { type union { type empty; type string; } }",
    "<value/>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "union")
  assert_eq(
    project_fixture_field(instance, "/member_type"),
    Some(Text("empty")),
  )
  assert_eq(project_fixture_field(instance, "/value"), Some(Text("")))
}

///|
test "custom-type-union-typedef-round-trip" {
  let instance = run_fixture_success(
    "custom-type-union-typedef-round-trip",
    "typedef threshold { type int32 { range \"0..100\"; } } leaf value { type union { type threshold; type enumeration { enum unbounded; } } }",
    "<value>100</value>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "union")
  assert_eq(
    project_fixture_field(instance, "/member_type"),
    Some(Text("int32")),
  )
  assert_eq(project_fixture_field(instance, "/value"), Some(Text("100")))
}

///|
test "custom-type-union-typedef-invalid" {
  run_fixture_failure(
    "custom-type-union-typedef-invalid",
    "typedef threshold { type int32 { range \"0..100\"; } } leaf value { type union { type threshold; type enumeration { enum unbounded; } } }",
    "<value>101</value>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "union"),
      ("value", "101"),
      ("reason", "no_union_member_match"),
      ("member_types", "threshold,enumeration"),
    ],
  )
}

///|
test "custom-type-instance-identifier-two-keys" {
  let instance = run_fixture_success(
    "custom-type-instance-identifier-two-keys",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><enabled/><limit>unbounded</limit><target>/ex:root/ex:server[ex:ip='192.0.2.1'][ex:port='80'][ex:enabled='']</target></root>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "instance-identifier")
  assert_eq(
    project_fixture_field(instance, "/path_key"),
    Some(Text("192.0.2.1")),
  )
  assert_eq(
    project_fixture_field(instance, "/path_namespace"),
    Some(Text("urn:example:system")),
  )
  assert_eq(project_fixture_field(instance, "/path_steps"), Some(Number(2)))
  assert_eq(
    project_fixture_field(instance, "/value"),
    Some(
      Text("/ex:root/ex:server[ex:ip='192.0.2.1'][ex:port='80'][ex:enabled='']"),
    ),
  )
  assert_eq(
    project_fixture_field(instance, "/xpath_evaluation"),
    Some(Boolean(false)),
  )
}

///|
test "custom-type-instance-identifier-leaf-list" {
  let instance = run_fixture_success(
    "custom-type-instance-identifier-leaf-list",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:cipher[.='blowfish-cbc']</target></root>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "instance-identifier")
  assert_eq(project_fixture_field(instance, "/path_steps"), Some(Number(2)))
  assert_eq(
    project_fixture_field(instance, "/value"),
    Some(Text("/ex:root/ex:cipher[.='blowfish-cbc']")),
  )
  assert_eq(
    project_fixture_field(instance, "/xpath_evaluation"),
    Some(Boolean(false)),
  )
}

///|
test "custom-type-instance-identifier-position" {
  let instance = run_fixture_success(
    "custom-type-instance-identifier-position",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:stats/ex:port[3]</target></root>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "instance-identifier")
  assert_eq(project_fixture_field(instance, "/path_steps"), Some(Number(3)))
  assert_eq(
    project_fixture_field(instance, "/value"),
    Some(Text("/ex:root/ex:stats/ex:port[3]")),
  )
  assert_eq(
    project_fixture_field(instance, "/xpath_evaluation"),
    Some(Boolean(false)),
  )
}

///|
test "custom-type-instance-identifier-prefix-invalid" {
  run_fixture_failure(
    "custom-type-instance-identifier-prefix-invalid",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\"><target>/bad:root</target></root>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "instance-identifier"),
      ("value", "/bad:root"),
      ("reason", "unknown_namespace_prefix:bad"),
    ],
  )
}

///|
test "custom-type-instance-identifier-missing-key" {
  run_fixture_failure(
    "custom-type-instance-identifier-missing-key",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:server[ex:ip='192.0.2.1']</target></root>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "instance-identifier"), ("reason", "missing_key_predicate:port")],
  )
}

///|
test "custom-type-instance-identifier-position-invalid" {
  run_fixture_failure(
    "custom-type-instance-identifier-position-invalid",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><target>/ex:root/ex:server[0]</target></root>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "instance-identifier"), ("reason", "invalid_identifier:19")],
  )
}

///|
test "custom-type-union-instance-identifier-round-trip" {
  let instance = run_fixture_success(
    "custom-type-union-instance-identifier-round-trip",
    "module extended-fixture { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }",
    "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><typed-target>/ex:root/ex:enabled</typed-target></root>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "union")
  assert_eq(
    project_fixture_field(instance, "/member_type"),
    Some(Text("instance-identifier")),
  )
  assert_eq(project_fixture_field(instance, "/path_steps"), Some(Number(2)))
  assert_eq(
    project_fixture_field(instance, "/value"),
    Some(Text("/ex:root/ex:enabled")),
  )
  assert_eq(
    project_fixture_field(instance, "/xpath_evaluation"),
    Some(Boolean(false)),
  )
}

///|
test "rfc7950-4-2-7-choice-empty" {
  let instance = run_fixture_success(
    "rfc7950-4-2-7-choice-empty",
    "container food { choice snack { case sports-arena { leaf pretzel { type empty; } leaf beer { type empty; } } case late-night { leaf chocolate { type enumeration { enum dark; enum milk; enum first-available; } } } } }",
    "<food>\n  <pretzel/>\n  <beer/>\n</food>",
    Some("food"),
    Some(""),
  )
  assert_fixture_values(instance, ["", ""])
  assert_eq(
    project_fixture_field(instance, "/case"),
    Some(Text("sports-arena")),
  )
  assert_eq(project_fixture_field(instance, "/choice"), Some(Text("snack")))
}

///|
test "rfc7950-7-9-6-choice-empty" {
  let instance = run_fixture_success(
    "rfc7950-7-9-6-choice-empty",
    "container protocol { choice name { case a { leaf udp { type empty; } } case b { leaf tcp { type empty; } } } }",
    "<protocol>\n  <tcp/>\n</protocol>",
    Some("protocol"),
    Some(""),
  )
  assert_fixture_values(instance, [""])
  assert_eq(project_fixture_field(instance, "/case"), Some(Text("b")))
  assert_eq(project_fixture_field(instance, "/choice"), Some(Text("name")))
}

///|
test "rfc7950-9-11-4-empty" {
  let instance = run_fixture_success(
    "rfc7950-9-11-4-empty",
    "leaf enable-qos { type empty; }",
    "<enable-qos/>",
    Some("enable-qos"),
    Some(""),
  )
  assert_fixture_value_type(instance, "empty")
  assert_eq(project_fixture_field(instance, "/value"), Some(Text("")))
}

///|
test "rfc7950-9-12-4-union-fragment" {
  // Multi-root execution is covered by the CLI acceptance runner.
  let schema = fixture_schema(
    "rfc7950-9-12-4-union-fragment", "list filter { key name; leaf name { type string; } } leaf outbound-filter { type union { type leafref { path \"/filter/name\"; } type enumeration { enum default-filter; } } }",
  )
  assert_true(schema.roots.length() > 0)
}

///|
test "rfc7950-9-13-4-instance-identifier-user" {
  let instance = run_fixture_success(
    "rfc7950-9-13-4-instance-identifier-user",
    "module rfc-instance-path { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; leaf target { type instance-identifier { require-instance false; } } container system { list user { key \"name\"; leaf name { type string; } leaf type { type string; } } } }",
    "<target xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\">/ex:system/ex:user[ex:name='fred']/ex:type</target>",
    None,
    None,
  )
  assert_fixture_value_type(instance, "instance-identifier")
  assert_eq(
    project_fixture_field(instance, "/path_namespace"),
    Some(Text("urn:example:system")),
  )
  assert_eq(project_fixture_field(instance, "/path_steps"), Some(Number(3)))
  assert_eq(
    project_fixture_field(instance, "/require_instance"),
    Some(Boolean(false)),
  )
  assert_eq(
    project_fixture_field(instance, "/value"),
    Some(Text("/ex:system/ex:user[ex:name='fred']/ex:type")),
  )
  assert_eq(
    project_fixture_field(instance, "/xpath_evaluation"),
    Some(Boolean(false)),
  )
}
