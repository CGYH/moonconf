///|
fn rfc_module(body : String) -> String {
  "module rfc-fixture {\n  yang-version 1.1;\n  namespace \"urn:rfc:fixture\";\n  prefix rf;\n" +
  body +
  "\n}"
}

///|
test "rfc7950-4-2-5-typedef retains uint8 range and validates values" {
  let schema = build_schema(
    [
      schema_source(
        "rfc7950-4-2-5-typedef",
        rfc_module(
          "typedef percent {\n  type uint8 {\n    range \"0 .. 100\";\n  }\n}\n\nleaf completed {\n  type percent;\n}",
        ),
      ),
    ],
    limits(),
  )
  let type_ref = schema.roots[0].type_ref.unwrap()
  assert_eq(type_ref.builtin, UInt8)
  assert_eq(type_ref.typedef_name, Some("percent"))
  assert_eq(type_ref.constraints.range, Some("0 .. 100"))
  assert_eq(parse_yang_value(type_ref, "20"), Unsigned(20UL))
  expect_value_failure(type_ref, "101", "outside_declared_range", None)
}

///|
test "rfc7950-4-2-6-grouping-uses expands with explicit inet imports" {
  let schema = build_schema(
    [
      schema_source(
        "rfc7950-4-2-6-grouping-uses",
        rfc_module(
          "import inet-types { prefix inet; }\n" +
          "grouping target {\n  leaf address {\n    type inet:ip-address;\n    description \"Target IP address.\";\n  }\n  leaf port {\n    type inet:port-number;\n    description \"Target port number.\";\n  }\n}\n\ncontainer peer {\n  container destination {\n    uses target;\n  }\n}",
        ),
      ),
      schema_source(
        "inet-types", "module inet-types { yang-version 1.1; namespace \"urn:inet:types\"; prefix inet; typedef ip-address { type string; } typedef port-number { type uint16; } }",
      ),
    ],
    limits(),
  )
  assert_eq(schema.roots.length(), 1)
  assert_eq(schema.roots[0].name, "peer")
  let destination = schema_child(schema.roots[0], "destination")
  assert_eq(destination.children.length(), 2)
  let address = schema_child(destination, "address")
  assert_eq(address.type_ref.unwrap().builtin, String)
  assert_eq(address.origin, ["uses:rfc-fixture:target"])
  assert_eq(
    address.type_ref.unwrap().definition_location.unwrap().source_name,
    "inet-types",
  )
  assert_eq(schema_child(destination, "port").type_ref.unwrap().builtin, UInt16)
}

///|
test "rfc7950-9-7-5-bits inherits named bit declarations" {
  let schema = build_schema(
    [
      schema_source(
        "rfc7950-9-7-5-bits",
        rfc_module(
          "typedef mybits-type {\n  type bits {\n    bit disable-nagle {\n      position 0;\n    }\n    bit auto-sense-speed {\n      position 1;\n    }\n    bit ten-mb-only {\n      position 2;\n    }\n  }\n}\n\nleaf mybits {\n  type mybits-type;\n  default \"auto-sense-speed\";\n}",
        ),
      ),
    ],
    limits(),
  )
  let type_ref = schema.roots[0].type_ref.unwrap()
  assert_eq(type_ref.builtin, Bits)
  assert_eq(type_ref.constraints.bit_values, [
    "disable-nagle", "auto-sense-speed", "ten-mb-only",
  ])
  assert_eq(
    parse_yang_value(type_ref, "disable-nagle ten-mb-only"),
    Bits(["disable-nagle", "ten-mb-only"]),
  )
}

///|
test "rfc7950-9-10-5-identityref-des preserves base and qualified value" {
  let schema = build_schema(
    [
      schema_source(
        "rfc7950-9-10-5-identityref-des",
        rfc_module(
          "leaf crypto {\n  type identityref {\n    base \"crypto:crypto-alg\";\n  }\n}",
        ),
      ),
    ],
    limits(),
  )
  let type_ref = schema.roots[0].type_ref.unwrap()
  assert_eq(type_ref.constraints.bases, ["crypto:crypto-alg"])
  match parse_yang_value(type_ref, "des:des3") {
    Identityref(name) => {
      assert_eq(name.prefix, Some("des"))
      assert_eq(name.local_name, "des3")
    }
    _ => fail("expected RFC identityref value")
  }
}
