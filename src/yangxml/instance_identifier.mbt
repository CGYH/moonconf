///|
fn instance_schema_child(
  nodes : Array[@yang.SchemaNode],
  name : @yang.QualifiedName,
) -> @yang.SchemaNode? {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        match instance_schema_child(schema_case.children, name) {
          Some(found) => return Some(found)
          None => ()
        }
      }
    } else if node.name == name.local_name &&
      node.namespace_uri == name.namespace_uri.unwrap() {
      return Some(node)
    }
  }
  None
}

///|
fn instance_schema_error(
  raw : RawNode,
  path : String,
  reason : String,
) -> @diagnostic.MoonconfError {
  instance_value_error(
    "instance-identifier",
    raw.text,
    reason,
    path,
    raw.location,
  )
}

///|
fn validate_instance_step_schema(
  node : @yang.SchemaNode,
  step : @yang.InstanceIdentifierStep,
  raw : RawNode,
  path : String,
) -> Unit raise @diagnostic.MoonconfError {
  if step.predicates.length() == 0 {
    return
  }
  if node.kind != @yang.SchemaNodeKind::List &&
    node.kind != @yang.SchemaNodeKind::LeafList {
    raise instance_schema_error(
      raw,
      path,
      "predicate_on_non_collection:" + node.name,
    )
  }
  if step.predicates[0] is LeafListValue(_) {
    if node.kind != @yang.SchemaNodeKind::LeafList {
      raise instance_schema_error(
        raw, path, "leaf_list_predicate_on_non_leaf_list",
      )
    }
    return
  }
  if step.predicates[0] is Position(_) {
    if node.kind != @yang.SchemaNodeKind::List || node.key_names.length() > 0 {
      raise instance_schema_error(raw, path, "position_requires_keyless_list")
    }
    return
  }
  if node.kind != @yang.SchemaNodeKind::List || node.key_names.length() == 0 {
    raise instance_schema_error(raw, path, "key_predicate_requires_keyed_list")
  }
  let observed : Array[String] = []
  for predicate in step.predicates {
    match predicate {
      Key(key, lexical) => {
        let child = match instance_schema_child(node.children, key) {
          Some(value) => value
          None =>
            raise instance_schema_error(
              raw,
              path,
              "unknown_key:" + key.local_name,
            )
        }
        let key_type = child.type_ref.unwrap()
        if key_type.builtin == @yang.BuiltinType::Empty && lexical.length() != 0 {
          raise instance_schema_error(raw, path, "empty_key_must_be_empty")
        }
        @yang.parse_yang_value(key_type, lexical, location=raw.location)
        |> ignore
        observed.push(child.name)
      }
      _ => raise instance_schema_error(raw, path, "mixed_predicate_kinds")
    }
  }
  for key_name in node.key_names {
    let mut found = false
    for observed_key in observed {
      if observed_key == key_name {
        found = true
      }
    }
    if !found {
      raise instance_schema_error(
        raw,
        path,
        "missing_key_predicate:" + key_name,
      )
    }
  }
}

///|
/// Validate a lexical path against schema structure, not data-tree existence.
/// require-instance and XPath/data-tree evaluation remain outside this stage.
fn validate_instance_identifier_schema(
  schema : @yang.YangSchema,
  raw : RawNode,
  path : String,
  value : @yang.InstanceIdentifierValue,
) -> Unit raise @diagnostic.MoonconfError {
  let mut nodes = schema.roots
  for step in value.steps {
    let node = match instance_schema_child(nodes, step.name) {
      Some(value) => value
      None =>
        raise instance_schema_error(
          raw,
          path,
          "unknown_schema_node:" + step.name.local_name,
        )
    }
    validate_instance_step_schema(node, step, raw, path)
    nodes = node.children
  }
}
