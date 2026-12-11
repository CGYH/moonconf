///|
fn roundtrip_schema() -> @yang.YangSchema raise {
  fixture_schema(
    "custom-yangxml-semantic-round-trip", "module custom-roundtrip { yang-version 1.1; namespace \"urn:custom:roundtrip\"; prefix cr; container root { list user { key \"name\"; leaf name { type string; } leaf role { type string; } } container empty; choice endpoint { case named { leaf host { type string; } } case numbered { leaf port { type uint16; } } } leaf-list tag { type string; } } }",
  )
}

///|
fn data_name(namespace_uri : String, local_name : String) -> @xml.XmlName {
  @xml.XmlName::make(namespace_uri, local_name)
}

///|
fn typed_roundtrip_root() -> DataNode {
  let namespace_uri = "urn:custom:roundtrip"
  Container(
    ContainerValue::make(data_name(namespace_uri, "root"), [
      List(
        ListValue::make(data_name(namespace_uri, "user"), [
          Leaf(
            LeafValue::make(
              data_name(namespace_uri, "name"),
              @yang.YangValue::Text("alice"),
            ),
          ),
          Leaf(
            LeafValue::make(
              data_name(namespace_uri, "role"),
              @yang.YangValue::Text("admin"),
            ),
          ),
        ]),
      ),
      Container(ContainerValue::make(data_name(namespace_uri, "empty"), [])),
      Leaf(
        LeafValue::make(
          data_name(namespace_uri, "host"),
          @yang.YangValue::Text("example.net"),
        ),
      ),
      LeafListEntry(
        LeafListValue::make(
          data_name(namespace_uri, "tag"),
          @yang.YangValue::Text("one"),
        ),
      ),
      LeafListEntry(
        LeafListValue::make(
          data_name(namespace_uri, "tag"),
          @yang.YangValue::Text("two"),
        ),
      ),
    ]),
  )
}

///|
test "strong typed construction preserves keys choices empty containers and order" {
  let schema = roundtrip_schema()
  let instance = create_instance(schema, [typed_roundtrip_root()])
  match instance.roots[0] {
    Container(root) => {
      assert_eq(root.children.length(), 5)
      match root.children[0] {
        List(user) => {
          assert_eq(user.key_names, ["name"])
          assert_eq(user.key_identity(), [@yang.YangValue::Text("alice")])
        }
        _ => fail("expected user list")
      }
      match root.children[1] {
        Container(empty) => assert_eq(empty.children.length(), 0)
        _ => fail("expected present empty container")
      }
      assert_eq(root.children[2].name().local_name, "host")
      assert_eq(root.children[3].name().local_name, "tag")
      assert_eq(root.children[4].name().local_name, "tag")
    }
    _ => fail("expected root container")
  }
  let encoded = encode_instance(instance, mapping_limits())
  assert_eq(
    encoded, "<root xmlns=\"urn:custom:roundtrip\"><user><name>alice</name><role>admin</role></user><empty/><host>example.net</host><tag>one</tag><tag>two</tag></root>",
  )
  let reparsed = parse_instance(
    schema,
    { name: "typed-roundtrip.xml", text: encoded, },
    mapping_limits(),
  )
  assert_true(instance.semantic_eq(reparsed))
}

///|
test "XML prefixes do not change instance namespace semantics" {
  let schema = roundtrip_schema()
  let instance = parse_instance(
    schema,
    {
      name: "prefixed.xml",
      text: "<cr:root xmlns:cr=\"urn:custom:roundtrip\"><cr:empty/></cr:root>",
    },
    mapping_limits(),
  )
  let encoded = encode_instance(instance, mapping_limits())
  assert_eq(encoded, "<root xmlns=\"urn:custom:roundtrip\"><empty/></root>")
  let reparsed = parse_instance(
    schema,
    { name: "default-prefix.xml", text: encoded, },
    mapping_limits(),
  )
  assert_true(instance.semantic_eq(reparsed))
}

///|
fn invalid_typed_root() -> DataNode {
  let namespace_uri = "urn:custom:roundtrip"
  Container(
    ContainerValue::make(data_name(namespace_uri, "root"), [
      LeafListEntry(
        LeafListValue::make(
          data_name(namespace_uri, "tag"),
          @yang.YangValue::Signed(1L),
        ),
      ),
    ]),
  )
}

///|
test "typed constructor and encoder both reject a mismatched value variant" {
  let schema = roundtrip_schema()
  let constructed = Ok(create_instance(schema, [invalid_typed_root()])) catch {
    error => Err(error)
  }
  match constructed {
    Ok(_) => fail("signed value must not pass a string leaf-list")
    Err(error) => {
      assert_eq(error.diagnostic().code, YangValueTypeError)
      assert_eq(
        mapping_context(error.diagnostic(), "reason"),
        Some("typed_value_mismatch"),
      )
    }
  }
  let encoded = Ok(
    encode_instance(
      { schema, roots: [invalid_typed_root()], },
      mapping_limits(),
    ),
  ) catch {
    error => Err(error)
  }
  match encoded {
    Ok(_) => fail("encoder must revalidate manually assembled instances")
    Err(error) => assert_eq(error.diagnostic().code, YangValueTypeError)
  }
}

///|
fn keyed_schema() -> @yang.YangSchema raise {
  fixture_schema(
    "keyed", "module keyed { yang-version 1.1; namespace \"urn:keyed\"; prefix k; container root { list item { key \"id\"; leaf id { type uint8; } } } }",
  )
}

///|
fn expect_key_error(xml : String, reason : String) -> Unit raise {
  let schema = keyed_schema()
  let outcome = Ok(
    parse_instance(schema, { name: "keyed.xml", text: xml, }, mapping_limits()),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("expected list key failure")
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code, YangXmlKeyError)
      assert_eq(mapping_context(diagnostic, "list"), Some("/root/item"))
      assert_eq(mapping_context(diagnostic, "key"), Some("id"))
      assert_eq(mapping_context(diagnostic, "instance_index"), Some("0"))
      assert_eq(mapping_context(diagnostic, "reason"), Some(reason))
    }
  }
}

///|
test "list key type errors and repeated key leaves use key diagnostics" {
  expect_key_error(
    "<root xmlns=\"urn:keyed\"><item><id>x</id></item></root>", "type",
  )
  expect_key_error(
    "<root xmlns=\"urn:keyed\"><item><id>1</id><id>2</id></item></root>", "duplicate_key",
  )
}

///|
fn expect_instance_failure(
  outcome : Result[DataInstance, @diagnostic.MoonconfError],
  code : @diagnostic.ErrorCode,
  item : String?,
) -> Unit raise {
  match outcome {
    Ok(_) => fail("expected instance processing failure")
    Err(error) => {
      assert_eq(error.diagnostic().code, code)
      match item {
        Some(expected) =>
          assert_eq(mapping_context(error.diagnostic(), "item"), Some(expected))
        None => ()
      }
    }
  }
}

///|
test "truncated XML and mapping input limits never publish partial instances" {
  let schema = roundtrip_schema()
  expect_instance_failure(
    Ok(
      parse_instance(
        schema,
        {
          name: "truncated.xml",
          text: "<root xmlns=\"urn:custom:roundtrip\"><empty></root>",
        },
        mapping_limits(),
      ),
    ) catch {
      error => Err(error)
    },
    XmlSyntaxError,
    None,
  )
  expect_instance_failure(
    Ok(
      parse_instance(
        schema,
        {
          name: "deep.xml",
          text: "<root xmlns=\"urn:custom:roundtrip\"><empty/></root>",
        },
        { ..mapping_limits(), max_xml_depth: 1, },
      ),
    ) catch {
      error => Err(error)
    },
    InputLimitExceeded,
    Some("xml_depth"),
  )
  expect_instance_failure(
    Ok(
      parse_instance(
        schema,
        {
          name: "nodes.xml",
          text: "<root xmlns=\"urn:custom:roundtrip\"><empty/></root>",
        },
        { ..mapping_limits(), max_xml_nodes: 1, },
      ),
    ) catch {
      error => Err(error)
    },
    InputLimitExceeded,
    Some("xml_nodes"),
  )
}

///|
test "semantic differences report structural path expected and actual values" {
  let schema = roundtrip_schema()
  let left = parse_instance(
    schema,
    {
      name: "left.xml",
      text: "<root xmlns=\"urn:custom:roundtrip\"><host>a</host></root>",
    },
    mapping_limits(),
  )
  let right = parse_instance(
    schema,
    {
      name: "right.xml",
      text: "<root xmlns=\"urn:custom:roundtrip\"><host>b</host></root>",
    },
    mapping_limits(),
  )
  let differences = semantic_differences(left, right)
  assert_eq(differences.length(), 1)
  assert_eq(differences[0].path, "/root/host")
  assert_eq(differences[0].expected, "a")
  assert_eq(differences[0].actual, "b")
}

///|
test "instance encoder enforces output limits" {
  let instance = create_instance(roundtrip_schema(), [typed_roundtrip_root()])
  let outcome = Ok(
    encode_instance(instance, { ..mapping_limits(), max_output_chars: 16, }),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("oversized encoded instance must fail")
    Err(error) => {
      assert_eq(error.diagnostic().code, InputLimitExceeded)
      assert_eq(
        mapping_context(error.diagnostic(), "item"),
        Some("output_chars"),
      )
    }
  }
}
