///|
fn stage_a_schema(text : String) -> YangSchema raise {
  let result = Ok(build_schema([schema_source("stage-a.yang", text)], limits())) catch {
    error => Err(error)
  }
  match result {
    Ok(schema) => schema
    Err(error) =>
      fail(
        error.diagnostic().message_zh +
        " at=" +
        error.diagnostic().location.unwrap().source_name,
      )
  }
}

///|
test "stage A range declarations are ordered disjoint and narrowing" {
  let schema = stage_a_schema(
    "module range-stages { yang-version 1.1; namespace \"urn:a:range\"; prefix r; typedef base { type int32 { range \"1..4 | 10..20\"; } } leaf value { type base { range \"11..max\"; } } leaf unsigned { type uint64 { range \"9223372036854775808..max\"; } } }",
  )
  let number = schema.roots[0].type_ref.unwrap()
  assert_eq(number.constraints.ranges, ["11..max", "1..4 | 10..20"])
  assert_eq(parse_yang_value(number, "11"), Signed(11L))
  expect_value_failure(number, "10", "outside_declared_range", None)
  expect_value_failure(number, "21", "outside_declared_range", None)
  let unsigned = schema.roots[1].type_ref.unwrap()
  assert_eq(
    parse_yang_value(unsigned, "18446744073709551615"),
    Unsigned(18446744073709551615UL),
  )
  expect_value_failure(unsigned, "1", "outside_declared_range", None)
  for
    declaration in [
      "typedef bad { type base { range \"11..100\"; } }", "typedef bad { type base { range \"3..1\"; } }",
      "typedef bad { type base { range \"20..10\"; } }", "leaf bad { type int32 { range \"1..3 | 2..5\"; } }",
    ] {
    expect_schema_failure(
      [
        schema_source(
          "bad-range",
          "module bad-range { yang-version 1.1; namespace \"urn:a:bad\"; prefix b; typedef base { type int32 { range \"1..4 | 10..20\"; } } " +
          declaration +
          " }",
        ),
      ],
      YangSyntaxError,
      None,
    )
  }
}

///|
test "stage A length pattern and typedef layers are enforced" {
  let schema = stage_a_schema(
    "module string-stages { yang-version 1.1; namespace \"urn:a:string\"; prefix s; typedef base { type string { length \"1..255\"; pattern '[a-zA-Z_][a-zA-Z0-9\\-_.]*'; } } leaf value { type base { length \"1 | 3..4\"; pattern '[xX][mM][lL].*' { modifier invert-match; } } } leaf unicode { type string { length 2; } } leaf bytes { type binary { length 3; } } }",
  )
  let type_ref = schema.roots[0].type_ref.unwrap()
  assert_eq(type_ref.constraints.lengths, ["1 | 3..4", "1..255"])
  assert_eq(type_ref.constraints.patterns.length(), 2)
  assert_eq(parse_yang_value(type_ref, "a"), Text("a"))
  assert_eq(parse_yang_value(type_ref, "abc"), Text("abc"))
  expect_value_failure(type_ref, "ab", "outside_declared_length", None)
  expect_value_failure(type_ref, "9abc", "pattern_mismatch", None)
  expect_value_failure(type_ref, "xml", "pattern_mismatch", None)
  assert_eq(
    parse_yang_value(schema.roots[1].type_ref.unwrap(), "你好"),
    Text("你好"),
  )
  expect_value_failure(
    schema.roots[1].type_ref.unwrap(),
    "a",
    "outside_declared_length",
    None,
  )
  assert_eq(
    parse_yang_value(schema.roots[2].type_ref.unwrap(), "TWFu"),
    Binary("TWFu"),
  )
  expect_value_failure(
    schema.roots[2].type_ref.unwrap(),
    "TQ==",
    "outside_declared_length",
    None,
  )
  for expression in ["[", "a{2,1}", "[z-a]", "a**"] {
    expect_schema_failure(
      [
        schema_source(
          "bad-pattern",
          "module bad-pattern { yang-version 1.1; namespace \"urn:a:bad-pattern\"; prefix p; leaf value { type string { pattern '" +
          expression +
          "'; } } }",
        ),
      ],
      YangSyntaxError,
      None,
    )
  }
}

///|
test "stage A rejects inconsistent mandatory defaults cardinality and config" {
  for
    declaration in [
      "leaf x { type string; mandatory true; default bad; }", "leaf-list x { type string; min-elements 1; default bad; }",
      "list x { min-elements 2; max-elements 1; }", "leaf-list x { type string; min-elements nope; }",
      "leaf-list x { type string; max-elements 0; }", "leaf x { type string; mandatory maybe; }",
      "leaf x { type string; ordered-by wat; }",
    ] {
    expect_schema_failure(
      [
        schema_source(
          "bad-node",
          "module bad-node { yang-version 1.1; namespace \"urn:a:bad-node\"; prefix b; " +
          declaration +
          " }",
        ),
      ],
      YangSyntaxError,
      None,
    )
  }
  let schema = stage_a_schema(
    "module defaults { yang-version 1.1; namespace \"urn:a:defaults\"; prefix d; typedef port { type uint16; default 22; } leaf value { type port; } container state { config false; leaf count { type uint32; } } }",
  )
  assert_eq(schema.roots[0].effective_defaults(), ["22"])
  assert_eq(schema.roots[1].effective_config(true), false)
  assert_eq(schema.roots[1].children[0].effective_config(false), false)
}
