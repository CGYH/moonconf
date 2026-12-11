// Data-tree cardinality and presence checks (RFC 7950 7.6, 7.7, 7.8, 7.9).

///|
fn node_constraint_error(
  node : @yang.SchemaNode,
  path : String,
  reason : String,
) -> @diagnostic.MoonconfError {
  mapping_error(
    YangValueTypeError,
    "YANG 数据树不满足节点存在性或基数约束",
    Some(node.location),
    [
      { name: "path", value: path, },
      { name: "node", value: node.name, },
      { name: "reason", value: reason, },
      { name: "config", value: node.effective_config(true).to_string(), },
      { name: "status", value: node.status, },
      {
        name: "ordered_by",
        value: if node.ordered_by == @yang.OrderedBy::User {
          "user"
        } else {
          "system"
        },
      },
    ],
  )
}

///|
fn same_schema_name(node : DataNode, schema : @yang.SchemaNode) -> Bool {
  node.name().local_name == schema.name &&
  node.name().namespace_uri == schema.namespace_uri
}

///|
fn has_any_case_node(nodes : Array[DataNode], case_ : @yang.SchemaCase) -> Bool {
  for schema in case_.children {
    for node in nodes {
      if same_schema_name(node, schema) {
        return true
      }
    }
  }
  false
}

///|
fn validate_tree_presence(
  schema_nodes : Array[@yang.SchemaNode],
  nodes : Array[DataNode],
  parent_path : String,
) -> Unit raise @diagnostic.MoonconfError {
  for schema in schema_nodes {
    let path = child_path(parent_path, schema.name)
    if schema.when is Some(when) {
      raise node_constraint_error(
        schema,
        path,
        "xpath_when_requires_stage_b:" + when,
      )
    }
    if schema.kind == @yang.SchemaNodeKind::Choice {
      let mut selected = false
      for case_ in schema.cases {
        if has_any_case_node(nodes, case_) {
          selected = true
        }
      }
      if schema.mandatory && !selected {
        raise node_constraint_error(schema, path, "mandatory_choice_missing")
      }
      continue
    }
    let mut count = 0
    for node in nodes {
      if same_schema_name(node, schema) {
        count += 1
      }
    }
    if schema.mandatory && count == 0 {
      raise node_constraint_error(schema, path, "mandatory_missing")
    }
    if count < schema.min_elements {
      raise node_constraint_error(
        schema,
        path,
        "min_elements:" + schema.min_elements.to_string(),
      )
    }
    match schema.max_elements {
      Some(maximum) if count > maximum =>
        raise node_constraint_error(
          schema,
          path,
          "max_elements:" + maximum.to_string(),
        )
      _ => ()
    }
    if count == 0 && schema.effective_defaults().length() > 0 {
      // A default is operational behavior, not an injected XML element.
      continue
    }
    for node in nodes {
      if !same_schema_name(node, schema) {
        continue
      }
      match node {
        Container(value) =>
          if value.children.length() > 0 || schema.presence {
            validate_tree_presence(schema.children, value.children, path)
          }
        List(value) =>
          validate_tree_presence(schema.children, value.children, path)
        Leaf(_) | LeafListEntry(_) => ()
      }
    }
  }
}
