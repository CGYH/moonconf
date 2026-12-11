///|
fn leafref_path_parts(path : String) -> Array[String] {
  let raw_parts : Array[String] = []
  let mut current = StringBuilder()
  let mut bracket_depth = 0
  for ch in path {
    if ch == '/' && bracket_depth == 0 {
      raw_parts.push(current.to_string())
      current = StringBuilder()
      continue
    }
    if ch == '[' {
      bracket_depth += 1
    } else if ch == ']' && bracket_depth > 0 {
      bracket_depth -= 1
    }
    current.write_char(ch)
  }
  raw_parts.push(current.to_string())
  let parts : Array[String] = []
  for raw in raw_parts {
    if raw.length() == 0 {
      continue
    }
    let name = match raw.split_once("[") {
      Some((name, _)) => name.to_owned()
      None => raw
    }
    parts.push(name)
  }
  parts
}

///|
fn find_schema_node(
  nodes : Array[@yang.SchemaNode],
  local_name : String,
) -> @yang.SchemaNode? {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        match find_schema_node(schema_case.children, local_name) {
          Some(found) => return Some(found)
          None => ()
        }
      }
    } else if node.name == local_name {
      return Some(node)
    }
  }
  None
}

///|
fn schema_nodes_at(
  schema : @yang.YangSchema,
  path : Array[String],
) -> Array[@yang.SchemaNode]? {
  let mut nodes = schema.roots
  for name in path {
    match find_schema_node(nodes, name) {
      Some(node) => nodes = node.children
      None => return None
    }
  }
  Some(nodes)
}

///|
/// Resolve only the target's schema type. Predicates are deliberately ignored:
/// P0 does not evaluate instance existence, current(), keys or XPath values.
fn resolve_leafref_schema(
  schema : @yang.YangSchema,
  siblings : Array[@yang.SchemaNode],
  current_path : String,
  target_path : String,
) -> @yang.SchemaNode? {
  let parts = leafref_path_parts(target_path)
  if target_path.has_prefix("/") {
    let mut target_nodes = schema.roots
    let mut found : @yang.SchemaNode? = None
    for name in parts {
      match find_schema_node(target_nodes, name) {
        Some(node) => {
          found = Some(node)
          target_nodes = node.children
        }
        None => return None
      }
    }
    match found {
      Some(node) =>
        if (
            node.kind == @yang.SchemaNodeKind::Leaf ||
            node.kind == @yang.SchemaNodeKind::LeafList
          ) &&
          node.type_ref is Some(_) {
          return Some(node)
        } else {
          return None
        }
      None => return None
    }
  }
  let mut parents = 0
  while parents < parts.length() && parts[parents] == ".." {
    parents += 1
  }
  if parents == 0 || parents == parts.length() {
    return None
  }
  let mut target_nodes = siblings
  if parents > 1 {
    let current = leafref_path_parts(current_path)
    if current.length() > 0 {
      current.pop() |> ignore
    }
    for _ in 1..<parents {
      if current.length() == 0 {
        return None
      }
      current.pop() |> ignore
    }
    match schema_nodes_at(schema, current) {
      Some(nodes) => target_nodes = nodes
      None => return None
    }
  }
  let mut target : @yang.SchemaNode? = None
  for index in parents..<parts.length() {
    match find_schema_node(target_nodes, parts[index]) {
      Some(node) => {
        target = Some(node)
        target_nodes = node.children
      }
      None => return None
    }
  }
  match target {
    Some(node) =>
      if (
          node.kind == @yang.SchemaNodeKind::Leaf ||
          node.kind == @yang.SchemaNodeKind::LeafList
        ) &&
        node.type_ref is Some(_) {
        Some(node)
      } else {
        None
      }
    None => None
  }
}
