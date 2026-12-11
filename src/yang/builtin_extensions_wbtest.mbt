///|
fn all_builtin_module() -> String {
  "module all-builtins { yang-version 1.1; namespace \"urn:all-builtins\"; prefix ab; leaf empty-value { type empty; } leaf union-value { type union { type int32; type enumeration { enum unbounded; } } } leaf instance-path { type instance-identifier { require-instance false; } } }"
}

///|
test "all 19 RFC 7950 builtin names round-trip and three new schemas build" {
  let names = [
    "int8", "int16", "int32", "int64", "uint8", "uint16", "uint32", "uint64", "decimal64",
    "string", "boolean", "enumeration", "bits", "binary", "leafref", "identityref",
    "empty", "union", "instance-identifier",
  ]
  for name in names {
    assert_eq(BuiltinType::parse(name).unwrap().as_string(), name)
  }
  assert_eq(BuiltinType::parse("xpath"), None)
  let schema = build_schema(
    [schema_source("all-builtins", all_builtin_module())],
    limits(),
  )
  assert_eq(schema.roots[0].type_ref.unwrap().builtin, Empty)
  let union = schema.roots[1].type_ref.unwrap()
  assert_eq(union.constraints.members.length(), 2)
  assert_eq(union.constraints.members[0].builtin, Int32)
  assert_eq(union.constraints.members[1].builtin, Enumeration)
  let path = schema.roots[2].type_ref.unwrap()
  assert_eq(path.builtin, InstanceIdentifier)
  assert_eq(path.constraints.require_instance, Some(false))
}

///|
test "RFC 9.12 union matches members in declaration order and rejects invalid values" {
  let schema = build_schema(
    [schema_source("union", all_builtin_module())],
    limits(),
  )
  let union = schema.roots[1].type_ref.unwrap()
  match parse_yang_value(union, "42") {
    UnionValue(value) => {
      assert_eq(value.member_type.builtin, Int32)
      assert_eq(value.value, Signed(42L))
    }
    _ => fail("expected int32 union member")
  }
  match parse_yang_value(union, "unbounded") {
    UnionValue(value) => {
      assert_eq(value.member_type.builtin, Enumeration)
      assert_eq(value.value, Enumeration("unbounded"))
    }
    _ => fail("expected enumeration union member")
  }
  expect_value_failure(union, "other", "no_union_member_match", None)
  let empty_union = {
    ..union,
    constraints: {
      ..union.constraints,
      members: [
        {
          ..schema.roots[0].type_ref.unwrap(),
          constraints: {
            ..schema.roots[0].type_ref.unwrap().constraints,
            members: [],
          },
        },
        union.constraints.members[0],
      ],
    },
  }
  match parse_yang_value(empty_union, "") {
    UnionValue(value) => assert_eq(value.member_type.builtin, Empty)
    _ => fail("RFC 7950 permits empty as a union member")
  }
}

///|
test "new builtin declarations reject forbidden restrictions and defaults" {
  let declarations = [
    "type union;", "type union { range \"1..2\"; }", "type empty { range \"1..2\"; }",
    "type instance-identifier { range \"1..2\"; }", "type instance-identifier { require-instance maybe; }",
    "type empty; default \"\";", "type empty { length 1; }",
  ]
  for index, declaration in declarations {
    expect_schema_failure(
      [
        schema_source(
          "constraints",
          "module constraints { yang-version 1.1; namespace \"urn:constraints\"; prefix c; leaf value { " +
          declaration +
          " } }",
        ),
      ],
      if (index >= 1 && index <= 3) || index == 6 {
        YangUnsupportedStatement
      } else {
        YangSyntaxError
      },
      None,
    )
  }
  let schema = build_schema(
    [
      schema_source(
        "typedef-union", "module typedef-union { yang-version 1.1; namespace \"urn:typedef-union\"; prefix t; typedef threshold { type int32 { range \"0..100\"; } } leaf value { type union { type threshold; type enumeration { enum unbounded; } } } }",
      ),
    ],
    limits(),
  )
  let union = schema.roots[0].type_ref.unwrap()
  assert_eq(union.constraints.members[0].constraints.range, Some("0..100"))
  expect_value_failure(union, "101", "no_union_member_match", None)
  match parse_yang_value(union, "100") {
    UnionValue(value) =>
      assert_eq(value.member_type.typedef_name, Some("threshold"))
    _ => fail("expected typedef union member")
  }
}

///|
test "RFC 9.13 instance identifier grammar parses all predicate forms" {
  let schema = build_schema(
    [schema_source("path", all_builtin_module())],
    limits(),
  )
  let type_ref = schema.roots[2].type_ref.unwrap()
  let path = parse_yang_value(
    type_ref, "/ex:system/ex:user[ex:name='fred']/ex:type",
  )
  match path {
    InstanceIdentifier(value) => {
      assert_eq(value.steps.length(), 3)
      assert_eq(value.steps[1].predicates, [
        Key(
          { prefix: Some("ex"), local_name: "name", namespace_uri: None, },
          "fred",
        ),
      ])
      assert_eq(value.lexical, "/ex:system/ex:user[ex:name='fred']/ex:type")
    }
    _ => fail("expected instance identifier")
  }
  for
    text in [
      "/ex:system/ex:server[ex:ip='192.0.2.1'][ex:port='80']", "/ex:system/ex:service[ex:name='foo'][ex:enabled='']",
      "/ex:system/ex:services/ex:ssh/ex:cipher[.= 'blowfish-cbc']", "/ex:stats/ex:port[3]",
      "/ex:root/ex:value[ex:name=\"a/b[c]\"]",
    ] {
    assert_true(parse_yang_value(type_ref, text) is InstanceIdentifier(_))
  }
  match parse_yang_value(type_ref, "/system") {
    InstanceIdentifier(value) => {
      assert_eq(value.steps[0].name.prefix, None)
      assert_eq(value.steps[0].name.namespace_uri, None)
    }
    _ =>
      fail("lexical grammar accepts an unprefixed name; XML mapping rejects it")
  }
  expect_value_failure(type_ref, "", "path_step_required:0", None)
  let cases = [
    ("/ex:user[0]", "invalid_identifier:9"),
    ("/ex:user[ex:name='x'", "unterminated_predicate:20"),
    ("/ex:user[ex:name='x][ex:port='80']", "unterminated_predicate:30"),
    ("/ex:user[ex:name='x", "unterminated_quoted_string:19"),
    ("/ex:user[ex:name='x'][ex:name='y']", "duplicate_key_predicate:34"),
    ("/ex:user[ex:name=unquoted]", "quoted_string_required:17"),
    ("/ex:user[.='x'][ex:name='y']", "mixed_predicate_kinds:28"),
    ("/ex:user[1][2]", "multiple_non_key_predicates:14"),
    ("/ex:user[1][ex:name='x']", "mixed_predicate_kinds:24"),
  ]
  for case_ in cases {
    expect_value_failure(type_ref, case_.0, case_.1, None)
  }
}
