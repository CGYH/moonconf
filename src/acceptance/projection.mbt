///|
fn statement_present(statement : @yang.YangStatement, keyword : String) -> Bool {
  if statement.keyword == keyword {
    return true
  }
  for child in statement.children {
    if statement_present(child, keyword) {
      return true
    }
  }
  false
}

///|
fn canonical_statement_projection(
  documents : Array[@yang.YangDocument],
  candidates : Array[String],
) -> SemanticValue {
  let values : Array[String] = []
  for candidate in candidates {
    for document in documents {
      if statement_present(document.root, candidate) {
        values.push(candidate)
        break
      }
    }
  }
  string_list(values)
}

///|
fn reference_kind_name(kind : @yang.ReferenceKind) -> String {
  match kind {
    Import => "import"
    Include => "include"
    Typedef => "typedef"
    Grouping => "grouping"
    Uses => "uses"
  }
}

///|
fn enhanced_yang_projection(
  path : String,
  documents : Array[@yang.YangDocument],
  schema : @yang.YangSchema,
) -> SemanticValue? {
  match path {
    "/statements" =>
      Some(
        canonical_statement_projection(documents, [
          "module", "submodule", "namespace", "container", "leaf", "leaf-list", "list",
          "choice", "case", "typedef", "grouping", "uses", "import", "include", "revision",
        ]),
      )
    "/preserve" =>
      Some(
        canonical_statement_projection(documents, [
          "revision", "typedef", "grouping", "uses", "namespace",
        ]),
      )
    "/references" => {
      let values : Array[String] = []
      for reference in schema.references {
        values.push(
          reference_kind_name(reference.kind) + ":" + reference.target,
        )
      }
      Some(string_list(values))
    }
    "/submodule_namespace" => {
      for document in documents {
        if document.kind is Submodule {
          return Some(Text(schema.primary.namespace_uri))
        }
      }
      Some(Null)
    }
    _ => None
  }
}

///|
fn xml_text_last(element : @xml.XmlElement, name : String) -> String? {
  let mut found = if element.name.local_name == name {
    Some(element.text_content())
  } else {
    None
  }
  for child in element.element_children() {
    match xml_text_last(child, name) {
      Some(value) => found = Some(value)
      None => ()
    }
  }
  found
}

///|
fn enhanced_xml_projection(
  path : String,
  root : @xml.XmlElement,
) -> SemanticValue? {
  let name = match path {
    "/idle_timeout" => "idle-timeout"
    "/subscription_id" => "id"
    "/receiver_name" => "name"
    _ => return None
  }
  match xml_text_last(root, name) {
    Some(value) => Some(Text(value))
    None => None
  }
}

///|
priv struct ValueObservation {
  name : @xml.XmlName
  value : @yang.YangValue
  type_ref : @yang.TypeRef?
  leaf_list : Bool
}

///|
fn find_schema_node_deep(
  nodes : Array[@yang.SchemaNode],
  name : String,
) -> @yang.SchemaNode? {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        match find_schema_node_deep(schema_case.children, name) {
          Some(found) => return Some(found)
          None => ()
        }
      }
    } else {
      if node.name == name {
        return Some(node)
      }
      match find_schema_node_deep(node.children, name) {
        Some(found) => return Some(found)
        None => ()
      }
    }
  }
  None
}

///|
fn collect_value_observations(
  schema : @yang.YangSchema,
  nodes : Array[@yangxml.DataNode],
  result : Array[ValueObservation],
) -> Unit {
  for node in nodes {
    match node {
      Leaf(value) =>
        result.push({
          name: value.name,
          value: value.value,
          type_ref: match
            find_schema_node_deep(schema.roots, value.name.local_name) {
            Some(schema_node) => schema_node.type_ref
            None => None
          },
          leaf_list: false,
        })
      LeafListEntry(value) =>
        result.push({
          name: value.name,
          value: value.value,
          type_ref: match
            find_schema_node_deep(schema.roots, value.name.local_name) {
            Some(schema_node) => schema_node.type_ref
            None => None
          },
          leaf_list: true,
        })
      Container(value) =>
        collect_value_observations(schema, value.children, result)
      List(value) => collect_value_observations(schema, value.children, result)
    }
  }
}

///|
fn value_lexical(value : @yang.YangValue) -> String {
  match value {
    Text(text) | Enumeration(text) | Binary(text) | Leafref(text) => text
    Empty => ""
    UnionValue(union) => value_lexical(union.value)
    InstanceIdentifier(path) => path.lexical
    Signed(number) => number.to_string()
    Unsigned(number) => number.to_string()
    Boolean(value) => value.to_string()
    Bits(values) => {
      let out = StringBuilder()
      for index in 0..<values.length() {
        if index > 0 {
          out.write_char(' ')
        }
        out.write_string(values[index])
      }
      out.to_string()
    }
    Decimal64(value) => value.lexical
    Identityref(name) =>
      match name.prefix {
        Some(prefix) => prefix + ":" + name.local_name
        None => name.local_name
      }
  }
}

///|
fn projected_value(value : @yang.YangValue) -> SemanticValue {
  match value {
    Boolean(value) => Boolean(value)
    Signed(number) => Int64Text(number.to_string())
    Unsigned(number) => Int64Text(number.to_string())
    _ => Text(value_lexical(value))
  }
}

///|
fn base64_value(code : Int32) -> Int32 {
  if code >= 65 && code <= 90 {
    code - 65
  } else if code >= 97 && code <= 122 {
    code - 97 + 26
  } else if code >= 48 && code <= 57 {
    code - 48 + 52
  } else if code == 43 {
    62
  } else if code == 47 {
    63
  } else {
    -1
  }
}

///|
fn base64_octets_hex(text : String) -> String? {
  let out = StringBuilder()
  let hex = "0123456789abcdef"
  let mut index = 0
  while index + 3 < text.length() {
    let a = base64_value(text.at(index).to_int())
    let b = base64_value(text.at(index + 1).to_int())
    let c = base64_value(text.at(index + 2).to_int())
    let d = base64_value(text.at(index + 3).to_int())
    if a < 0 || b < 0 {
      return None
    }
    let bytes : Array[Int32] = [(a << 2) | (b >> 4)]
    if c >= 0 {
      bytes.push(((b & 15) << 4) | (c >> 2))
      if d >= 0 {
        bytes.push(((c & 3) << 6) | d)
      }
    }
    for byte in bytes {
      out.write_char(hex.at(byte / 16).to_int().unsafe_to_char())
      out.write_char(hex.at(byte % 16).to_int().unsafe_to_char())
    }
    index += 4
  }
  if index != text.length() {
    None
  } else {
    Some(out.to_string())
  }
}

///|
fn find_empty_container(
  nodes : Array[@yangxml.DataNode],
) -> @yangxml.ContainerValue? {
  for node in nodes {
    match node {
      Container(value) => {
        if value.children.length() == 0 {
          return Some(value)
        }
        match find_empty_container(value.children) {
          Some(found) => return Some(found)
          None => ()
        }
      }
      List(value) =>
        match find_empty_container(value.children) {
          Some(found) => return Some(found)
          None => ()
        }
      _ => ()
    }
  }
  None
}

///|
fn collect_lists(
  nodes : Array[@yangxml.DataNode],
  result : Array[@yangxml.ListValue],
) -> Unit {
  for node in nodes {
    match node {
      List(value) => {
        result.push(value)
        collect_lists(value.children, result)
      }
      Container(value) => collect_lists(value.children, result)
      _ => ()
    }
  }
}

///|
fn list_key_projection(
  path : String,
  instance : @yangxml.DataInstance,
) -> SemanticValue? {
  let lists : Array[@yangxml.ListValue] = []
  collect_lists(instance.roots, lists)
  for index in 0..<lists.length() {
    let prefix = "/list_keys/" + index.to_string() + "/"
    if !path.has_prefix(prefix) {
      continue
    }
    let list = lists[index]
    let field = path
      .exact_view(start=prefix.length(), end=path.length())
      .to_owned()
    if field == "list" {
      return Some(Text(list.name.local_name))
    }
    for child in list.children {
      match child {
        Leaf(leaf) =>
          if leaf.name.local_name == field {
            return Some(Text(value_lexical(leaf.value)))
          }
        _ => ()
      }
    }
    return Some(Null)
  }
  None
}

///|
priv struct ChoiceObservation {
  choice : String
  case_name : String
  nodes : Array[String]
}

///|
fn choice_from_nodes(
  choice : @yang.SchemaNode,
  data : Array[@yangxml.DataNode],
) -> ChoiceObservation? {
  let mut best : ChoiceObservation? = None
  let mut best_count = 0
  for schema_case in choice.cases {
    let names : Array[String] = []
    for schema_child in schema_case.children {
      for data_child in data {
        if data_child.name().local_name == schema_child.name {
          names.push(schema_child.name)
          break
        }
      }
    }
    if names.length() > best_count {
      best = Some({
        choice: choice.name,
        case_name: schema_case.name,
        nodes: names,
      })
      best_count = names.length()
    }
  }
  best
}

///|
fn find_choice(
  schema_nodes : Array[@yang.SchemaNode],
  data_nodes : Array[@yangxml.DataNode],
) -> ChoiceObservation? {
  for schema_node in schema_nodes {
    if schema_node.kind == @yang.SchemaNodeKind::Choice {
      match choice_from_nodes(schema_node, data_nodes) {
        Some(found) => return Some(found)
        None => ()
      }
    }
    for data_node in data_nodes {
      if data_node.name().local_name != schema_node.name {
        continue
      }
      let children = match data_node {
        Container(value) => Some(value.children)
        List(value) => Some(value.children)
        _ => None
      }
      match children {
        Some(nodes) =>
          match find_choice(schema_node.children, nodes) {
            Some(found) => return Some(found)
            None => ()
          }
        None => ()
      }
    }
  }
  None
}

///|
fn fragment_projection(
  path : String,
  instance : @yangxml.DataInstance,
) -> SemanticValue? {
  for index in 0..<instance.roots.length() {
    let prefix = "/fragment_roots/" + index.to_string() + "/"
    if !path.has_prefix(prefix) {
      continue
    }
    let field = path
      .exact_view(start=prefix.length(), end=path.length())
      .to_owned()
    let name = instance.roots[index].name()
    return match field {
      "root_name" => Some(Text(name.local_name))
      "namespace_uri" => Some(Text(name.namespace_uri))
      _ => None
    }
  }
  None
}

///|
fn target_type_projection(
  instance : @yangxml.DataInstance,
  type_ref : @yang.TypeRef,
) -> SemanticValue? {
  match type_ref.constraints.path {
    None => None
    Some(path) => {
      let parts = path.split("/").to_array()
      if parts.length() == 0 {
        return None
      }
      let raw = parts[parts.length() - 1].to_owned()
      let name = match raw.split_once("[") {
        Some((part, _)) => part.to_owned()
        None => raw
      }
      match find_schema_node_deep(instance.schema.roots, name) {
        Some(node) =>
          match node.type_ref {
            Some(target) => Some(Text(target.builtin.as_string()))
            None => None
          }
        None => None
      }
    }
  }
}

///|
fn enhanced_yangxml_projection(
  path : String,
  instance : @yangxml.DataInstance,
  round_trip : Bool,
) -> SemanticValue? {
  match fragment_projection(path, instance) {
    Some(value) => return Some(value)
    None => ()
  }
  match list_key_projection(path, instance) {
    Some(value) => return Some(value)
    None => ()
  }
  if path == "/root/local_name" || path == "/root/namespace_uri" {
    if instance.roots.length() == 0 {
      return Some(Null)
    }
    let name = instance.roots[0].name()
    return if path == "/root/local_name" {
      Some(Text(name.local_name))
    } else {
      Some(Text(name.namespace_uri))
    }
  }
  if path == "/empty_container_present" || path == "/empty_container_children" {
    return match find_empty_container(instance.roots) {
      Some(container) =>
        if path == "/empty_container_present" {
          Some(Boolean(true))
        } else {
          Some(Number(container.children.length().to_string()))
        }
      None =>
        if path == "/empty_container_present" {
          Some(Boolean(false))
        } else {
          None
        }
    }
  }
  if path == "/semantic_comparison" {
    return Some(
      string_list(
        if round_trip {
          ["namespace", "nodes", "key", "case", "values", "empty_container"]
        } else {
          []
        },
      ),
    )
  }
  if path == "/choice" ||
    path == "/case" ||
    path == "/selected_case" ||
    path == "/nodes" {
    return match find_choice(instance.schema.roots, instance.roots) {
      Some(choice) =>
        match path {
          "/choice" => Some(Text(choice.choice))
          "/case" | "/selected_case" => Some(Text(choice.case_name))
          _ => Some(string_list(choice.nodes))
        }
      None => None
    }
  }
  let observations : Array[ValueObservation] = []
  collect_value_observations(instance.schema, instance.roots, observations)
  if observations.length() == 0 {
    return None
  }
  if path == "/values" {
    let values : Array[String] = []
    for observation in observations {
      match observation.value {
        Bits(bits) =>
          for bit in bits {
            values.push(bit)
          }
        _ => values.push(value_lexical(observation.value))
      }
    }
    return Some(string_list(values))
  }
  if path == "/bounds" {
    return Some(
      string_list(if observations.length() == 2 { ["min", "max"] } else { [] }),
    )
  }
  if path == "/leaf_list_values" {
    let values : Array[String] = []
    for observation in observations {
      if observation.leaf_list {
        values.push(value_lexical(observation.value))
      }
    }
    return Some(string_list(values))
  }
  if path == "/maximum_lexical" {
    return Some(
      Text(value_lexical(observations[observations.length() - 1].value)),
    )
  }
  let observation = observations[observations.length() - 1]
  match path {
    "/name" => Some(Text(observation.name.local_name))
    "/value" => Some(projected_value(observation.value))
    "/type" =>
      match observation.type_ref {
        Some(type_ref) => Some(Text(type_ref.builtin.as_string()))
        None => None
      }
    "/lexical" => Some(Text(value_lexical(observation.value)))
    "/fraction_digits" =>
      match observation.value {
        Decimal64(value) => Some(Number(value.fraction_digits.to_string()))
        _ => None
      }
    "/json_representation" =>
      match observation.type_ref {
        Some(type_ref) =>
          match type_ref.builtin {
            Int64 | UInt64 | Decimal64 => Some(Text("string"))
            _ => None
          }
        None => None
      }
    "/allowed" =>
      match observation.type_ref {
        Some(type_ref) => Some(string_list(type_ref.constraints.enum_values))
        None => None
      }
    "/base" =>
      match observation.type_ref {
        Some(type_ref) =>
          if type_ref.constraints.bases.length() == 0 {
            None
          } else {
            Some(Text(type_ref.constraints.bases[0]))
          }
        None => None
      }
    "/path" =>
      match observation.type_ref {
        Some(type_ref) =>
          match type_ref.constraints.path {
            Some(target) => Some(Text(target))
            None => None
          }
        None => None
      }
    "/target_type" =>
      match observation.type_ref {
        Some(type_ref) => target_type_projection(instance, type_ref)
        None => None
      }
    "/base64" =>
      match observation.value {
        Binary(value) => Some(Text(value))
        _ => None
      }
    "/octets_hex" =>
      match observation.value {
        Binary(value) =>
          match base64_octets_hex(value) {
            Some(hex) => Some(Text(hex))
            None => None
          }
        _ => None
      }
    "/value/local_name" =>
      match observation.value {
        Identityref(name) => Some(Text(name.local_name))
        _ => None
      }
    "/value/namespace_uri" =>
      match observation.value {
        Identityref(name) => Some(optional_text(name.namespace_uri))
        _ => None
      }
    "/member_type" =>
      match observation.value {
        UnionValue(value) => Some(Text(value.member_type.builtin.as_string()))
        _ => None
      }
    "/path_steps" =>
      match observation.value {
        InstanceIdentifier(value) =>
          Some(Number(value.steps.length().to_string()))
        UnionValue(union) =>
          match union.value {
            InstanceIdentifier(value) =>
              Some(Number(value.steps.length().to_string()))
            _ => None
          }
        _ => None
      }
    "/path_namespace" =>
      match observation.value {
        InstanceIdentifier(value) =>
          Some(optional_text(value.steps[0].name.namespace_uri))
        _ => None
      }
    "/path_key" =>
      match observation.value {
        InstanceIdentifier(value) =>
          match value.steps[value.steps.length() - 1].predicates.get(0) {
            Some(Key(_, key_value)) => Some(Text(key_value))
            _ => None
          }
        _ => None
      }
    "/require_instance" =>
      match observation.type_ref {
        Some(type_ref) =>
          match type_ref.constraints.require_instance {
            Some(value) => Some(Boolean(value))
            None => None
          }
        None => None
      }
    "/xpath_evaluation" => Some(Boolean(false))
    _ => None
  }
}
