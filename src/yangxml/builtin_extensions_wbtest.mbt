///|
fn extended_type_source() -> String {
  "module extended-types { yang-version 1.1; namespace \"urn:example:system\"; prefix ex; container root { leaf enabled { type empty; } leaf limit { type union { type int32; type enumeration { enum unbounded; } } } leaf target { type instance-identifier { require-instance false; } } leaf typed-target { type union { type instance-identifier; type string; } } list server { key \"ip port enabled\"; leaf ip { type string; } leaf port { type uint16; } leaf enabled { type empty; } } leaf-list cipher { type string; } container stats { list port { leaf index { type uint8; } } } } }"
}

///|
fn extended_type_schema() -> @yang.YangSchema raise {
  @yang.build_schema(
    [{ name: "extended-types", text: extended_type_source(), }],
    mapping_limits(),
  )
}

///|
fn extended_xml(target : String) -> String {
  "<root xmlns=\"urn:example:system\" xmlns:ex=\"urn:example:system\"><enabled/><limit>unbounded</limit><target>" +
  target +
  "</target></root>"
}

///|
fn extended_instance(target : String) -> DataInstance raise {
  parse_instance(
    extended_type_schema(),
    { name: "extended.xml", text: extended_xml(target), },
    mapping_limits(),
  )
}

///|
test "RFC empty and union XML values encode and semantically round-trip" {
  let instance = run_fixture_success(
    "rfc7950-new-types",
    extended_type_source(),
    extended_xml("/ex:root/ex:enabled"),
    Some("root"),
    Some("urn:example:system"),
  )
  match instance.roots[0] {
    Container(root) => {
      match root.children[0] {
        Leaf(leaf) => assert_eq(leaf.value, @yang.YangValue::Empty)
        _ => fail("expected empty leaf")
      }
      match root.children[1] {
        Leaf(leaf) =>
          match leaf.value {
            @yang.YangValue::UnionValue(union) => {
              assert_eq(
                union.member_type.builtin,
                @yang.BuiltinType::Enumeration,
              )
              assert_eq(union.value, @yang.YangValue::Enumeration("unbounded"))
            }
            _ => fail("expected union value")
          }
        _ => fail("expected union leaf")
      }
    }
    _ => fail("expected root container")
  }
  let encoded = encode_instance(instance, mapping_limits())
  assert_true(
    encoded.contains("<enabled/>") || encoded.contains("<enabled></enabled>"),
  )
  assert_true(encoded.contains("<limit>unbounded</limit>"))
  assert_true(encoded.contains("xmlns:ex=\"urn:example:system\""))
}

///|
test "instance identifier predicates preserve URI semantics across XML prefixes" {
  let first = extended_instance("/ex:root/ex:enabled")
  let second = parse_instance(
    extended_type_schema(),
    {
      name: "second.xml",
      text: "<root xmlns=\"urn:example:system\" xmlns:alt=\"urn:example:system\"><enabled/><limit>100</limit><target>/alt:root/alt:enabled</target></root>",
    },
    mapping_limits(),
  )
  match first.roots[0] {
    Container(first_root) =>
      match second.roots[0] {
        Container(second_root) => {
          assert_true(
            first_root.children[2].semantic_eq(second_root.children[2]),
          )
          match first_root.children[2] {
            Leaf(value) =>
              match value.value {
                @yang.YangValue::InstanceIdentifier(path) =>
                  assert_eq(
                    path.steps[0].name.namespace_uri,
                    Some("urn:example:system"),
                  )
                _ => fail("expected structured instance identifier")
              }
            _ => fail("expected target leaf")
          }
        }
        _ => fail("expected second root")
      }
    _ => fail("expected first root")
  }
  for
    text in [
      "/ex:root/ex:server[ex:ip='192.0.2.1'][ex:port='80'][ex:enabled='']", "/ex:root/ex:cipher[.='blowfish-cbc']",
      "/ex:root/ex:stats/ex:port[3]",
    ] {
    let instance = extended_instance(text)
    let encoded = encode_instance(instance, mapping_limits())
    let reparsed = parse_instance(
      extended_type_schema(),
      { name: "roundtrip.xml", text: encoded, },
      mapping_limits(),
    )
    assert_true(instance.semantic_eq(reparsed))
  }
}

///|
test "union validates namespace context before accepting a later member" {
  let instance = extended_instance("/ex:root/ex:enabled")
  let root = create_instance(instance.schema, [
    Container(
      ContainerValue::make(data_name("urn:example:system", "root"), [
        Leaf(
          LeafValue::make(
            data_name("urn:example:system", "enabled"),
            @yang.YangValue::Empty,
          ),
        ),
        Leaf(
          LeafValue::make(
            data_name("urn:example:system", "limit"),
            @yang.YangValue::Signed(42L),
          ),
        ),
        Leaf(
          LeafValue::make(
            data_name("urn:example:system", "typed-target"),
            match instance.roots[0] {
              Container(value) =>
                match value.children[2] {
                  Leaf(target) => target.value
                  _ => fail("missing path")
                }
              _ => fail("missing root")
            },
          ),
        ),
      ]),
    ),
  ])
  let encoded = encode_instance(root, mapping_limits())
  assert_true(encoded.contains("<limit>42</limit>"))
  assert_true(encoded.contains("xmlns:ex=\"urn:example:system\""))
  assert_true(
    root.semantic_eq(
      parse_instance(
        extended_type_schema(),
        { name: "typed-roundtrip.xml", text: encoded, },
        mapping_limits(),
      ),
    ),
  )
}

///|
test "empty union and instance identifier XML failures are deterministic" {
  for
    item in [
      (
        "<root xmlns=\"urn:example:system\"><enabled>yes</enabled></root>",
        [("type", "empty"), ("reason", "empty_contains_text")],
      ),
      (
        "<root xmlns=\"urn:example:system\"><enabled> </enabled></root>",
        [("type", "empty"), ("reason", "empty_contains_text")],
      ),
      (
        "<root xmlns=\"urn:example:system\"><enabled><nested/></enabled></root>",
        [("type", "empty"), ("reason", "leaf_contains_element")],
      ),
      (
        "<root xmlns=\"urn:example:system\"><limit>unknown</limit></root>",
        [
          ("type", "union"),
          ("reason", "no_union_member_match"),
          ("member_types", "int32,enumeration"),
        ],
      ),
      (
        "<root xmlns=\"urn:example:system\"><target>/bad:root</target></root>",
        [
          ("type", "instance-identifier"),
          ("reason", "unknown_namespace_prefix:bad"),
        ],
      ),
      (
        "<root xmlns=\"urn:example:system\"><target>/root</target></root>",
        [
          ("type", "instance-identifier"),
          ("reason", "explicit_namespace_prefix_required"),
        ],
      ),
    ] {
    run_fixture_failure(
      "new-type-invalid",
      extended_type_source(),
      item.0,
      "YANG_VALUE_TYPE_ERROR",
      item.1,
    )
  }
}
