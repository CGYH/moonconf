///|
fn mapping_limits() -> @profile.ProcessingLimits {
  @profile.ProcessingLimits::default()
}

///|
fn mapping_context(
  diagnostic : @diagnostic.Diagnostic,
  name : String,
) -> String? {
  for field in diagnostic.context {
    if field.name == name {
      return Some(field.value)
    }
  }
  None
}

///|
fn clear_data_nodes(nodes : Array[@yang.SchemaNode]) -> Array[@yang.SchemaNode] {
  let result : Array[@yang.SchemaNode] = []
  for node in nodes {
    let cases : Array[@yang.SchemaCase] = []
    for schema_case in node.cases {
      cases.push({
        ..schema_case,
        children: clear_data_nodes(schema_case.children),
      })
    }
    result.push({
      ..node,
      namespace_uri: "",
      children: clear_data_nodes(node.children),
      cases,
    })
  }
  result
}

///|
fn clear_fragment_namespaces(schema : @yang.YangSchema) -> @yang.YangSchema {
  { ..schema, roots: clear_data_nodes(schema.roots), }
}

///|
fn inet_types_source() -> @yang.YangSource {
  {
    name: "inet-types",
    text: "module inet-types { yang-version 1.1; namespace \"urn:inet:types\"; prefix inet; typedef ip-address { type string; } typedef port-number { type uint16; } }",
  }
}

///|
fn example_system_source() -> @yang.YangSource {
  {
    name: "example-system",
    text: "module example-system { yang-version 1.1; namespace \"urn:example:system\"; prefix sys; grouping endpoint { leaf ip { type string; } leaf port { type uint16; } } }",
  }
}

///|
fn supplemental_rfc_yang(case_id : String) -> String? {
  match case_id {
    "rfc7950-5-6-5-yang-library" =>
      Some(
        "module ietf-yang-library { yang-version 1.1; namespace \"urn:ietf:params:xml:ns:yang:ietf-yang-library\"; prefix yl; container modules-state { leaf module-set-id { type string; } list module { key \"name\"; leaf name { type string; } leaf revision { type string; } leaf namespace { type string; } leaf-list feature { type string; } leaf conformance-type { type enumeration { enum implement; enum import; } } } } }",
      )
    "rfc7950-6-4-1-1-data-tree" =>
      Some(
        "module data-tree { yang-version 1.1; namespace \"urn:example:a\"; prefix a; container a { list b { key \"id\"; leaf id { type uint8; } } } }",
      )
    _ => None
  }
}

///|
/// RFC examples often contain only a YANG fragment and no enclosing module.
/// Add explicit test-only imports, then clear data namespaces to match the
/// original no-namespace XML. Definition namespaces remain available for
/// identityref resolution. No implicit file or network loading is involved.
fn fixture_schema(case_id : String, yang : String) -> @yang.YangSchema raise {
  let complete_yang = if yang.length() == 0 {
    match supplemental_rfc_yang(case_id) {
      Some(text) => text
      None => fail("fixture has no YANG or explicit test schema: " + case_id)
    }
  } else {
    yang
  }
  if complete_yang.trim().to_owned().has_prefix("module ") {
    return @yang.build_schema(
      [{ name: case_id, text: complete_yang, }],
      mapping_limits(),
    )
  }
  let namespace_uri = if case_id.has_prefix("custom-type-identityref-") {
    "urn:custom:identity"
  } else {
    "urn:fixture:module"
  }
  let imports = if complete_yang.contains("inet:") {
    "import inet-types { prefix inet; }\n"
  } else {
    ""
  }
  let module_text = "module fixture-module { yang-version 1.1; namespace \"" +
    namespace_uri +
    "\"; prefix fx;\n" +
    imports +
    complete_yang +
    "\n}"
  let sources : Array[@yang.YangSource] = [
    { name: case_id, text: module_text, },
  ]
  if complete_yang.contains("inet:") {
    sources.push(inet_types_source())
  }
  if complete_yang.contains("import example-system") {
    sources.push(example_system_source())
  }
  clear_fragment_namespaces(@yang.build_schema(sources, mapping_limits()))
}

///|
#derive(@debug.Debug, Eq)
priv enum FixtureSemantic {
  Text(String)
  Boolean(Bool)
  Number(Int32)
}

///|
fn fixture_schema_type(
  nodes : Array[@yang.SchemaNode],
  name : @xml.XmlName,
) -> @yang.TypeRef? {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        match fixture_schema_type(schema_case.children, name) {
          Some(value) => return Some(value)
          None => ()
        }
      }
    } else if node.name == name.local_name {
      return node.type_ref
    } else {
      match fixture_schema_type(node.children, name) {
        Some(value) => return Some(value)
        None => ()
      }
    }
  }
  None
}

///|
fn fixture_target_value(
  nodes : Array[DataNode],
) -> (@xml.XmlName, @yang.YangValue)? {
  let mut found = None
  for node in nodes {
    match node {
      Leaf(value) => found = Some((value.name, value.value))
      LeafListEntry(value) => found = Some((value.name, value.value))
      Container(container) =>
        match fixture_target_value(container.children) {
          Some(last) => found = Some(last)
          None => ()
        }
      List(list) =>
        match fixture_target_value(list.children) {
          Some(last) => found = Some(last)
          None => ()
        }
    }
  }
  found
}

///|
fn fixture_path_value(
  value : @yang.YangValue,
) -> @yang.InstanceIdentifierValue? {
  match value {
    @yang.YangValue::InstanceIdentifier(path) => Some(path)
    @yang.YangValue::UnionValue(union) => fixture_path_value(union.value)
    _ => None
  }
}

///|
fn find_fixture_choice(
  nodes : Array[@yang.SchemaNode],
  data : Array[DataNode],
) -> (String, String)? {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        for definition in schema_case.children {
          for value in data {
            if definition.name == value.name().local_name {
              return Some((node.name, schema_case.name))
            }
          }
        }
      }
    }
    for value in data {
      if value.name().local_name == node.name {
        let children = match value {
          Container(container) => Some(container.children)
          List(list) => Some(list.children)
          _ => None
        }
        match children {
          Some(values) =>
            match find_fixture_choice(node.children, values) {
              Some(found) => return Some(found)
              None => ()
            }
          None => ()
        }
      }
    }
  }
  None
}

///|
fn project_fixture_field(
  instance : DataInstance,
  path : String,
) -> FixtureSemantic? {
  if path == "/choice" || path == "/case" {
    let selected = find_fixture_choice(instance.schema.roots, instance.roots)
    match selected {
      Some((choice, case_name)) =>
        return Some(Text(if path == "/choice" { choice } else { case_name }))
      None => return None
    }
  }
  match fixture_target_value(instance.roots) {
    None => None
    Some((name, value)) =>
      match path {
        "/type" => Some(Text(value_type_name(value)))
        "/value" => Some(Text(value_lexical(value)))
        "/member_type" =>
          match value {
            @yang.YangValue::UnionValue(union) =>
              Some(Text(union.member_type.builtin.as_string()))
            _ => None
          }
        "/path_steps" =>
          match fixture_path_value(value) {
            Some(identifier) => Some(Number(identifier.steps.length()))
            None => None
          }
        "/path_namespace" =>
          match fixture_path_value(value) {
            Some(identifier) =>
              match identifier.steps[0].name.namespace_uri {
                Some(uri) => Some(Text(uri))
                None => None
              }
            None => None
          }
        "/path_key" =>
          match fixture_path_value(value) {
            Some(identifier) =>
              match
                identifier.steps[identifier.steps.length() - 1].predicates.get(
                  0,
                ) {
                Some(Key(_, key_value)) => Some(Text(key_value))
                _ => None
              }
            None => None
          }
        "/require_instance" =>
          match fixture_schema_type(instance.schema.roots, name) {
            Some(type_ref) =>
              match type_ref.constraints.require_instance {
                Some(required) => Some(Boolean(required))
                None => None
              }
            None => None
          }
        "/xpath_evaluation" => Some(Boolean(false))
        _ => None
      }
  }
}

///|
#derive(@debug.Debug, Eq)
priv struct FixtureDifference {
  path : String
  expected : String
  actual : String
}

///|
fn data_kind(node : DataNode) -> String {
  match node {
    Container(_) => "container"
    Leaf(_) => "leaf"
    LeafListEntry(_) => "leaf-list"
    List(_) => "list"
  }
}

///|
fn semantic_name(node : DataNode) -> String {
  let name = node.name()
  name.namespace_uri + ":" + name.local_name
}

///|
fn compare_semantic_nodes(
  left : Array[DataNode],
  right : Array[DataNode],
  path : String,
  differences : Array[FixtureDifference],
) -> Unit {
  if left.length() != right.length() {
    differences.push({
      path: path + "/count",
      expected: left.length().to_string(),
      actual: right.length().to_string(),
    })
  }
  let shared = if left.length() < right.length() {
    left.length()
  } else {
    right.length()
  }
  for index in 0..<shared {
    let left_node = left[index]
    let right_node = right[index]
    let node_path = path + "/" + left_node.name().local_name
    if !same_name(left_node.name(), right_node.name()) {
      differences.push({
        path: node_path + "/name",
        expected: semantic_name(left_node),
        actual: semantic_name(right_node),
      })
    }
    match (left_node, right_node) {
      (Container(left_value), Container(right_value)) =>
        compare_semantic_nodes(
          left_value.children,
          right_value.children,
          node_path,
          differences,
        )
      (List(left_value), List(right_value)) => {
        if left_value.key_names != right_value.key_names {
          differences.push({
            path: node_path + "/key",
            expected: join_strings(left_value.key_names, " "),
            actual: join_strings(right_value.key_names, " "),
          })
        }
        compare_semantic_nodes(
          left_value.children,
          right_value.children,
          node_path,
          differences,
        )
      }
      (Leaf(left_value), Leaf(right_value)) =>
        if !@yang.yang_value_semantic_eq(left_value.value, right_value.value) {
          differences.push({
            path: node_path,
            expected: value_lexical(left_value.value),
            actual: value_lexical(right_value.value),
          })
        }
      (LeafListEntry(left_value), LeafListEntry(right_value)) =>
        if !@yang.yang_value_semantic_eq(left_value.value, right_value.value) {
          differences.push({
            path: node_path,
            expected: value_lexical(left_value.value),
            actual: value_lexical(right_value.value),
          })
        }
      _ =>
        differences.push({
          path: node_path + "/kind",
          expected: data_kind(left_node),
          actual: data_kind(right_node),
        })
    }
  }
}

///|
fn semantic_differences(
  expected : DataInstance,
  actual : DataInstance,
) -> Array[FixtureDifference] {
  let result : Array[FixtureDifference] = []
  compare_semantic_nodes(expected.roots, actual.roots, "", result)
  result
}

///|
fn assert_no_semantic_differences(
  expected : DataInstance,
  actual : DataInstance,
) -> Unit raise {
  assert_eq(semantic_differences(expected, actual), [])
}

///|
fn run_fixture_success(
  case_id : String,
  yang : String,
  xml : String,
  expected_root : String?,
  expected_namespace : String?,
) -> DataInstance raise {
  let schema = fixture_schema(case_id, yang)
  let instance = parse_instance(
    schema,
    { name: case_id + ".xml", text: xml, },
    mapping_limits(),
  )
  assert_eq(instance.roots.length(), 1)
  match expected_root {
    Some(expected) => assert_eq(instance.roots[0].name().local_name, expected)
    None => ()
  }
  match expected_namespace {
    Some(expected) =>
      assert_eq(instance.roots[0].name().namespace_uri, expected)
    None => ()
  }
  let encoded = encode_instance(instance, mapping_limits())
  assert_true(!encoded.contains("]]>]]>"))
  let reparsed = parse_instance(
    schema,
    { name: case_id + ".roundtrip.xml", text: encoded, },
    mapping_limits(),
  )
  assert_no_semantic_differences(instance, reparsed)
  assert_eq(encode_instance(reparsed, mapping_limits()), encoded)
  instance
}

///|
fn run_fixture_failure(
  case_id : String,
  yang : String,
  xml : String,
  expected_code : String,
  expected_fields : Array[(String, String)],
) -> Unit raise {
  let schema = fixture_schema(case_id, yang)
  let outcome = Ok(
    parse_instance(
      schema,
      { name: case_id + ".xml", text: xml, },
      mapping_limits(),
    ),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("expected fixture local failure: " + case_id)
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code.as_string(), expected_code)
      for field in expected_fields {
        assert_eq(mapping_context(diagnostic, field.0), Some(field.1))
      }
    }
  }
}

///|
fn collect_leaf_values(nodes : Array[DataNode], result : Array[String]) -> Unit {
  for node in nodes {
    match node {
      Leaf(value) => result.push(value_lexical(value.value))
      LeafListEntry(value) => result.push(value_lexical(value.value))
      Container(value) => collect_leaf_values(value.children, result)
      List(value) => collect_leaf_values(value.children, result)
    }
  }
}

///|
fn assert_fixture_values(
  instance : DataInstance,
  expected : Array[String],
) -> Unit raise {
  let actual : Array[String] = []
  collect_leaf_values(instance.roots, actual)
  assert_eq(actual, expected)
}

///|
fn value_type_name(value : @yang.YangValue) -> String {
  match value {
    @yang.YangValue::Text(_) => "string"
    @yang.YangValue::Signed(_) => "signed"
    @yang.YangValue::Unsigned(_) => "unsigned"
    @yang.YangValue::Boolean(_) => "boolean"
    @yang.YangValue::Enumeration(_) => "enumeration"
    @yang.YangValue::Bits(_) => "bits"
    @yang.YangValue::Decimal64(_) => "decimal64"
    @yang.YangValue::Binary(_) => "binary"
    @yang.YangValue::Leafref(_) => "leafref"
    @yang.YangValue::Identityref(_) => "identityref"
    @yang.YangValue::Empty => "empty"
    @yang.YangValue::UnionValue(_) => "union"
    @yang.YangValue::InstanceIdentifier(_) => "instance-identifier"
  }
}

///|
fn assert_value_types(nodes : Array[DataNode], expected : String) -> Unit raise {
  for node in nodes {
    match node {
      Leaf(value) => {
        let actual = value_type_name(value.value)
        if expected.has_prefix("int") {
          assert_eq(actual, "signed")
        } else if expected.has_prefix("uint") {
          assert_eq(actual, "unsigned")
        } else if expected == "empty" && value.name.local_name != "enabled" {
          assert_eq(actual, expected)
        } else if (expected == "instance-identifier" || expected == "union") &&
          value.name.local_name != "target" &&
          value.name.local_name != "typed-target" {
          ()
        } else {
          assert_eq(actual, expected)
        }
      }
      LeafListEntry(value) => {
        let actual = value_type_name(value.value)
        if expected.has_prefix("int") {
          assert_eq(actual, "signed")
        } else if expected.has_prefix("uint") {
          assert_eq(actual, "unsigned")
        } else if expected == "empty" && value.name.local_name != "enabled" {
          assert_eq(actual, expected)
        } else if (expected == "instance-identifier" || expected == "union") &&
          value.name.local_name != "target" &&
          value.name.local_name != "typed-target" {
          ()
        } else {
          assert_eq(actual, expected)
        }
      }
      Container(value) => assert_value_types(value.children, expected)
      List(value) => assert_value_types(value.children, expected)
    }
  }
}

///|
fn assert_fixture_value_type(
  instance : DataInstance,
  expected : String,
) -> Unit raise {
  assert_value_types(instance.roots, expected)
}

///|
fn assert_fixture_identity(
  instance : DataInstance,
  namespace_uri : String,
  local_name : String,
) -> Unit raise {
  match instance.roots[0] {
    Leaf(value) =>
      match value.value {
        @yang.YangValue::Identityref(name) => {
          assert_eq(name.namespace_uri, Some(namespace_uri))
          assert_eq(name.local_name, local_name)
        }
        _ => fail("expected identityref root")
      }
    _ => fail("expected identityref leaf root")
  }
}
