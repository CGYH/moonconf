///|
#derive(@debug.Debug, Eq)
pub(all) struct DataInstance {
  schema : @yang.YangSchema
  roots : Array[DataNode]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct ContainerValue {
  name : @xml.XmlName
  children : Array[DataNode]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct LeafValue {
  name : @xml.XmlName
  value : @yang.YangValue
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct LeafListValue {
  name : @xml.XmlName
  value : @yang.YangValue
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct ListValue {
  name : @xml.XmlName
  children : Array[DataNode]
  key_names : Array[String]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum DataNode {
  Container(ContainerValue)
  Leaf(LeafValue)
  LeafListEntry(LeafListValue)
  List(ListValue)
}

///|
pub fn ContainerValue::make(
  name : @xml.XmlName,
  children : Array[DataNode],
) -> ContainerValue {
  { name, children, }
}

///|
pub fn LeafValue::make(
  name : @xml.XmlName,
  value : @yang.YangValue,
) -> LeafValue {
  { name, value, }
}

///|
pub fn LeafListValue::make(
  name : @xml.XmlName,
  value : @yang.YangValue,
) -> LeafListValue {
  { name, value, }
}

///|
/// Construct list data without duplicating key values. Validation fills key_names
/// from the schema; key_identity always derives values from validated child leaves.
pub fn ListValue::make(
  name : @xml.XmlName,
  children : Array[DataNode],
) -> ListValue {
  { name, children, key_names: [], }
}

///|
pub fn DataNode::name(self : DataNode) -> @xml.XmlName {
  match self {
    Container(value) => value.name
    Leaf(value) => value.name
    LeafListEntry(value) => value.name
    List(value) => value.name
  }
}

///|
pub fn ListValue::key_identity(self : ListValue) -> Array[@yang.YangValue] {
  let result : Array[@yang.YangValue] = []
  for key_name in self.key_names {
    for child in self.children {
      match child {
        Leaf(leaf) =>
          if leaf.name.local_name == key_name {
            result.push(leaf.value)
            break
          }
        Container(_) | LeafListEntry(_) | List(_) => ()
      }
    }
  }
  result
}

///|
fn same_name(left : @xml.XmlName, right : @xml.XmlName) -> Bool {
  left.namespace_uri == right.namespace_uri &&
  left.local_name == right.local_name
}

///|
fn nodes_semantic_equal(
  left : Array[DataNode],
  right : Array[DataNode],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for index in 0..<left.length() {
    if !left[index].semantic_eq(right[index]) {
      return false
    }
  }
  true
}

///|
/// Compare data semantics without treating XML prefixes as business identity.
pub fn DataNode::semantic_eq(self : DataNode, other : DataNode) -> Bool {
  match (self, other) {
    (Container(left), Container(right)) =>
      same_name(left.name, right.name) &&
      nodes_semantic_equal(left.children, right.children)
    (Leaf(left), Leaf(right)) =>
      same_name(left.name, right.name) &&
      @yang.yang_value_semantic_eq(left.value, right.value)
    (LeafListEntry(left), LeafListEntry(right)) =>
      same_name(left.name, right.name) &&
      @yang.yang_value_semantic_eq(left.value, right.value)
    (List(left), List(right)) =>
      same_name(left.name, right.name) &&
      left.key_names == right.key_names &&
      nodes_semantic_equal(left.children, right.children)
    _ => false
  }
}

///|
pub fn DataInstance::semantic_eq(
  self : DataInstance,
  other : DataInstance,
) -> Bool {
  nodes_semantic_equal(self.roots, other.roots)
}

///|
priv enum RawKind {
  XmlInput
  TypedContainer
  TypedLeaf
  TypedLeafList
  TypedList
}

///|
priv struct RawNode {
  name : @xml.XmlName
  kind : RawKind
  text : String
  children : Array[RawNode]
  namespaces : Array[@xml.XmlAttribute]
  original_value : @yang.YangValue?
  location : @diagnostic.SourceSpan?
}

///|
priv struct ChoiceSelection {
  choice_name : String
  choice_path : String
  case_name : String
}

///|
priv struct Binding {
  node : @yang.SchemaNode
  selections : Array[ChoiceSelection]
}

///|
priv struct ListContext {
  path : String
  key_names : Array[String]
  instance_index : Int32
}

///|
priv struct ListObservation {
  identity : String
  value : ListValue
}

///|
fn is_namespace_attribute(attribute : @xml.XmlAttribute) -> Bool {
  attribute.name.qualified_name == "xmlns" ||
  attribute.name.prefix == Some("xmlns")
}

///|
fn raw_from_xml(
  element : @xml.XmlElement,
  inherited : Array[@xml.XmlAttribute],
) -> RawNode {
  let namespaces : Array[@xml.XmlAttribute] = []
  for attribute in inherited {
    namespaces.push(attribute)
  }
  for attribute in element.attributes {
    if is_namespace_attribute(attribute) {
      namespaces.push(attribute)
    }
  }
  let children : Array[RawNode] = []
  for child in element.element_children() {
    children.push(raw_from_xml(child, namespaces))
  }
  {
    name: element.name,
    kind: XmlInput,
    text: element.text_content(),
    children,
    namespaces,
    original_value: None,
    location: element.location,
  }
}

///|
fn raw_children(nodes : Array[DataNode]) -> Array[RawNode] {
  let result : Array[RawNode] = []
  for node in nodes {
    result.push(raw_from_data(node))
  }
  result
}

///|
fn raw_from_data(node : DataNode) -> RawNode {
  match node {
    Container(value) =>
      {
        name: value.name,
        kind: TypedContainer,
        text: "",
        children: raw_children(value.children),
        namespaces: [],
        original_value: None,
        location: None,
      }
    Leaf(value) =>
      {
        name: value.name,
        kind: TypedLeaf,
        text: value_lexical(value.value),
        children: [],
        namespaces: [],
        original_value: Some(value.value),
        location: None,
      }
    LeafListEntry(value) =>
      {
        name: value.name,
        kind: TypedLeafList,
        text: value_lexical(value.value),
        children: [],
        namespaces: [],
        original_value: Some(value.value),
        location: None,
      }
    List(value) =>
      {
        name: value.name,
        kind: TypedList,
        text: "",
        children: raw_children(value.children),
        namespaces: [],
        original_value: None,
        location: None,
      }
  }
}

///|
fn join_strings(values : Array[String], separator : String) -> String {
  let out = StringBuilder()
  for index in 0..<values.length() {
    if index > 0 {
      out.write_string(separator)
    }
    out.write_string(values[index])
  }
  out.to_string()
}

///|
fn value_lexical(value : @yang.YangValue) -> String {
  match value {
    @yang.YangValue::Text(text) => text
    @yang.YangValue::Signed(number) => number.to_string()
    @yang.YangValue::Unsigned(number) => number.to_string()
    @yang.YangValue::Boolean(boolean) => if boolean { "true" } else { "false" }
    @yang.YangValue::Enumeration(text) => text
    @yang.YangValue::Bits(values) => join_strings(values, " ")
    @yang.YangValue::Decimal64(decimal) => decimal.lexical
    @yang.YangValue::Binary(text) => text
    @yang.YangValue::Leafref(text) => text
    @yang.YangValue::Identityref(name) =>
      match name.prefix {
        Some(prefix) => prefix + ":" + name.local_name
        None => name.local_name
      }
    @yang.YangValue::Empty => ""
    @yang.YangValue::UnionValue(union) => value_lexical(union.value)
    @yang.YangValue::InstanceIdentifier(path) => path.lexical
  }
}

///|
fn child_path(parent : String, local_name : String) -> String {
  parent + "/" + local_name
}

///|
fn bounded_value(text : String) -> String {
  if text.length() > 160 {
    text[:160].to_owned() + "..."
  } else {
    text
  }
}

///|
fn mapping_error(
  code : @diagnostic.ErrorCode,
  message : String,
  location : @diagnostic.SourceSpan?,
  context : Array[@diagnostic.DiagnosticField],
) -> @diagnostic.MoonconfError {
  @diagnostic.MoonconfError::from_diagnostic(
    @diagnostic.Diagnostic::make(code, message, location~, context~),
  )
}

///|
fn namespace_error(
  raw : RawNode,
  path : String,
  expected_namespace : String,
  reason : String,
) -> @diagnostic.MoonconfError {
  mapping_error(
    YangXmlNamespaceMismatch,
    "XML 数据节点无法按 namespace URI 与本地名绑定到 YANG schema",
    raw.location,
    [
      { name: "path", value: path, },
      { name: "actual_namespace", value: raw.name.namespace_uri, },
      { name: "actual_local_name", value: raw.name.local_name, },
      { name: "expected_namespace", value: expected_namespace, },
      { name: "reason", value: reason, },
    ],
  )
}

///|
fn instance_value_error(
  type_name : String,
  text : String,
  reason : String,
  path : String,
  location : @diagnostic.SourceSpan?,
) -> @diagnostic.MoonconfError {
  mapping_error(
    YangValueTypeError,
    "YANG/XML 实例节点或值不符合 schema",
    location,
    [
      { name: "type", value: type_name, },
      { name: "value", value: bounded_value(text), },
      { name: "reason", value: reason, },
      { name: "path", value: path, },
    ],
  )
}

///|
fn key_error(
  list_path : String,
  key : String,
  instance_index : Int32,
  reason : String,
  key_value : String?,
  location : @diagnostic.SourceSpan?,
  cause : String?,
) -> @diagnostic.MoonconfError {
  let context : Array[@diagnostic.DiagnosticField] = [
    { name: "list", value: list_path, },
    { name: "path", value: list_path, },
    { name: "key", value: key, },
    { name: "instance_index", value: instance_index.to_string(), },
    { name: "reason", value: reason, },
  ]
  match key_value {
    Some(value) => context.push({ name: "key_value", value, })
    None => ()
  }

  let diagnostic = @diagnostic.Diagnostic::make(
    YangXmlKeyError,
    "YANG list key 缺失、重复、非法或身份冲突",
    location~,
    cause~,
    context~,
  )
  @diagnostic.MoonconfError::from_diagnostic(diagnostic)
}

///|
fn choice_error(
  selected : ChoiceSelection,
  conflicting : ChoiceSelection,
  path : String,
  location : @diagnostic.SourceSpan?,
) -> @diagnostic.MoonconfError {
  mapping_error(
    YangXmlChoiceConflict,
    "同一 YANG choice 中出现了互斥 case",
    location,
    [
      { name: "choice", value: selected.choice_name, },
      { name: "choice_path", value: selected.choice_path, },
      { name: "first_case", value: selected.case_name, },
      { name: "second_case", value: conflicting.case_name, },
      {
        name: "cases",
        value: selected.case_name + "," + conflicting.case_name,
      },
      { name: "path", value: path, },
    ],
  )
}

///|
fn is_space_only(text : String) -> Bool {
  for ch in text {
    match ch {
      ' ' | '\t' | '\r' | '\n' => ()
      _ => return false
    }
  }
  true
}

///|
fn kind_matches(raw : RawKind, schema : @yang.SchemaNodeKind) -> Bool {
  match raw {
    XmlInput => true
    TypedContainer => schema == @yang.SchemaNodeKind::Container
    TypedLeaf => schema == @yang.SchemaNodeKind::Leaf
    TypedLeafList => schema == @yang.SchemaNodeKind::LeafList
    TypedList => schema == @yang.SchemaNodeKind::List
  }
}

///|
fn with_selection(
  selections : Array[ChoiceSelection],
  choice : @yang.SchemaNode,
  case_name : String,
  parent_path : String,
) -> Array[ChoiceSelection] {
  let result : Array[ChoiceSelection] = []
  for selection in selections {
    result.push(selection)
  }
  result.push({
    choice_name: choice.name,
    choice_path: child_path(parent_path, choice.name),
    case_name,
  })
  result
}

///|
fn collect_bindings(
  nodes : Array[@yang.SchemaNode],
  name : @xml.XmlName,
  parent_path : String,
  selections : Array[ChoiceSelection],
  result : Array[Binding],
) -> Unit {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        collect_bindings(
          schema_case.children,
          name,
          parent_path,
          with_selection(selections, node, schema_case.name, parent_path),
          result,
        )
      }
    } else if node.name == name.local_name &&
      node.namespace_uri == name.namespace_uri {
      result.push({ node, selections, })
    }
  }
}

///|
fn find_local_namespace(
  nodes : Array[@yang.SchemaNode],
  local_name : String,
) -> String? {
  for node in nodes {
    if node.kind == @yang.SchemaNodeKind::Choice {
      for schema_case in node.cases {
        match find_local_namespace(schema_case.children, local_name) {
          Some(namespace_uri) => return Some(namespace_uri)
          None => ()
        }
      }
    } else if node.name == local_name {
      return Some(node.namespace_uri)
    }
  }
  None
}

///|
fn find_binding(
  nodes : Array[@yang.SchemaNode],
  raw : RawNode,
  parent_path : String,
  parent_namespace : String,
) -> Binding raise @diagnostic.MoonconfError {
  let path = child_path(parent_path, raw.name.local_name)
  let matches : Array[Binding] = []
  collect_bindings(nodes, raw.name, parent_path, [], matches)
  if matches.length() == 0 {
    let expected = match find_local_namespace(nodes, raw.name.local_name) {
      Some(namespace_uri) => namespace_uri
      None => parent_namespace
    }
    raise namespace_error(raw, path, expected, "unbound_data_node")
  }
  if matches.length() > 1 {
    raise namespace_error(
      raw,
      path,
      matches[0].node.namespace_uri,
      "ambiguous_schema_binding",
    )
  }
  matches[0]
}

///|
fn contains_key(context : ListContext, name : String) -> Bool {
  for key in context.key_names {
    if key == name {
      return true
    }
  }
  false
}

///|
fn list_identity(node : @yang.SchemaNode) -> String {
  node.namespace_uri + "\n" + node.name
}

///|
fn next_list_index(
  node : @yang.SchemaNode,
  identities : Array[String],
  counts : Array[Int32],
) -> Int32 {
  let identity = list_identity(node)
  for index in 0..<identities.length() {
    if identities[index] == identity {
      let result = counts[index]
      counts[index] += 1
      return result
    }
  }
  identities.push(identity)
  counts.push(1)
  0
}

///|
fn node_identity(node : @yang.SchemaNode) -> String {
  node.namespace_uri + "\n" + node.name
}

///|
fn contains_identity(identities : Array[String], expected : String) -> Bool {
  for identity in identities {
    if identity == expected {
      return true
    }
  }
  false
}

///|
fn has_key_leaf(children : Array[DataNode], key : String) -> Bool {
  for child in children {
    match child {
      Leaf(leaf) => if leaf.name.local_name == key { return true }
      Container(_) | LeafListEntry(_) | List(_) => ()
    }
  }
  false
}

///|
fn validate_children(
  schema : @yang.YangSchema,
  schema_nodes : Array[@yang.SchemaNode],
  raw_nodes : Array[RawNode],
  parent_path : String,
  parent_namespace : String,
  list_context : ListContext?,
) -> Array[DataNode] raise @diagnostic.MoonconfError {
  let result : Array[DataNode] = []
  let selected_cases : Array[ChoiceSelection] = []
  let single_nodes : Array[String] = []
  let list_identities : Array[String] = []
  let list_counts : Array[Int32] = []
  let previous_lists : Array[ListObservation] = []
  for raw in raw_nodes {
    let binding = find_binding(schema_nodes, raw, parent_path, parent_namespace)
    let path = child_path(parent_path, raw.name.local_name)
    for selection in binding.selections {
      for selected in selected_cases {
        if selected.choice_path == selection.choice_path &&
          selected.choice_name == selection.choice_name &&
          selected.case_name != selection.case_name {
          raise choice_error(selected, selection, parent_path, raw.location)
        }
      }
      let mut recorded = false
      for selected in selected_cases {
        if selected.choice_path == selection.choice_path &&
          selected.choice_name == selection.choice_name {
          recorded = true
        }
      }
      if !recorded {
        selected_cases.push(selection)
      }
    }
    let identity = node_identity(binding.node)
    if binding.node.kind == @yang.SchemaNodeKind::Container ||
      binding.node.kind == @yang.SchemaNodeKind::Leaf {
      if contains_identity(single_nodes, identity) {
        match list_context {
          Some(context) =>
            if contains_key(context, binding.node.name) {
              raise key_error(
                context.path,
                binding.node.name,
                context.instance_index,
                "duplicate_key",
                Some(raw.text),
                raw.location,
                None,
              )
            }
          None => ()
        }
        raise namespace_error(
          raw,
          path,
          binding.node.namespace_uri,
          "duplicate_single_node",
        )
      }
      single_nodes.push(identity)
    }
    let instance_index = if binding.node.kind == @yang.SchemaNodeKind::List {
      next_list_index(binding.node, list_identities, list_counts)
    } else {
      0
    }
    let outcome = Ok(
      bind_node(schema, schema_nodes, binding.node, raw, path, instance_index),
    ) catch {
      error => Err(error)
    }
    let node = match outcome {
      Ok(value) => value
      Err(error) => {
        match list_context {
          Some(context) =>
            if contains_key(context, binding.node.name) &&
              error.diagnostic().code == YangValueTypeError {
              raise key_error(
                context.path,
                binding.node.name,
                context.instance_index,
                "type",
                Some(raw.text),
                error.diagnostic().location,
                Some(error.diagnostic().message_zh),
              )
            }
          None => ()
        }
        raise error
      }
    }
    match node {
      List(value) =>
        if binding.node.key_names.length() > 0 {
          for previous in previous_lists {
            if previous.identity == identity &&
              previous.value.key_identity() == value.key_identity() {
              raise key_error(
                path,
                join_strings(binding.node.key_names, " "),
                instance_index,
                "duplicate_identity",
                Some(join_strings(value.key_identity().map(value_lexical), " ")),
                raw.location,
                None,
              )
            }
          }
          previous_lists.push({ identity, value, })
        }
      Container(_) | Leaf(_) | LeafListEntry(_) => ()
    }
    result.push(node)
  }
  result
}

///|
fn lexical_words(text : String) -> Array[String] {
  let result : Array[String] = []
  let mut start = 0
  let mut pos = 0
  while pos < text.length() {
    match text.at(pos).to_int() {
      32 | 9 | 10 | 13 => {
        if pos > start {
          result.push(text[start:pos].to_owned())
        }
        start = pos + 1
      }
      _ => ()
    }
    pos += 1
  }
  if pos > start {
    result.push(text[start:pos].to_owned())
  }
  result
}

///|
fn local_part(text : String) -> String {
  match text.split_once(":") {
    Some((_, local_name)) => local_name.to_owned()
    None => text
  }
}

///|
fn enrich_value_error(
  type_ref : @yang.TypeRef,
  raw : RawNode,
  path : String,
  diagnostic : @diagnostic.Diagnostic,
) -> @diagnostic.MoonconfError {
  diagnostic.context.push({ name: "path", value: path, })
  if type_ref.builtin == @yang.BuiltinType::Bits {
    for word in lexical_words(raw.text) {
      let mut known = false
      for bit in type_ref.constraints.bit_values {
        if bit == word {
          known = true
        }
      }
      if !known {
        diagnostic.context.push({ name: "unknown_bit", value: word, })
        break
      }
    }
  }
  if type_ref.builtin == @yang.BuiltinType::Decimal64 {
    diagnostic.context.push({ name: "lexical", value: bounded_value(raw.text), })
    match type_ref.constraints.fraction_digits {
      Some(expected) => {
        diagnostic.context.push({
          name: "fraction_digits",
          value: expected.to_string(),
        })
        let actual = match raw.text.split_once(".") {
          Some((_, fraction)) => fraction.length()
          None => 0
        }
        diagnostic.context.push({
          name: "actual_fraction_digits",
          value: actual.to_string(),
        })
      }
      None => ()
    }
  }
  @diagnostic.MoonconfError::from_diagnostic(diagnostic)
}

///|
fn validate_leafref_target(
  type_ref : @yang.TypeRef,
  siblings : Array[@yang.SchemaNode],
  schema : @yang.YangSchema,
  raw : RawNode,
  path : String,
  value : @yang.YangValue,
) -> @yang.YangValue raise @diagnostic.MoonconfError {
  let target_path = match type_ref.constraints.path {
    Some(target) => target
    None =>
      raise mapping_error(
        YangUnresolvedReference,
        "leafref 缺少 path",
        raw.location,
        [{ name: "node_path", value: path, }],
      )
  }
  let target = match
    resolve_leafref_schema(schema, siblings, path, target_path) {
    Some(node) => node
    None =>
      raise mapping_error(
        YangUnresolvedReference,
        "leafref 目标不在已解析 schema 中或不是叶节点",
        raw.location,
        [
          { name: "path", value: target_path, },
          { name: "node_path", value: path, },
        ],
      )
  }
  let target_type = target.type_ref.unwrap()
  if type_ref.builtin == @yang.BuiltinType::Union {
    return parse_union_value(schema, siblings, type_ref, raw, path)
  }
  let outcome = Ok(
    @yang.parse_yang_value(target_type, raw.text, location=raw.location),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => value
    Err(_) =>
      raise mapping_error(
        YangValueTypeError,
        "leafref 词法不符合目标叶类型",
        raw.location,
        [
          { name: "type", value: "leafref", },
          { name: "value", value: bounded_value(raw.text), },
          { name: "path", value: target_path, },
          { name: "target_type", value: target_type.builtin.as_string(), },
          { name: "node_path", value: path, },
          { name: "reason", value: "target_value_type", },
        ],
      )
  }
}

///|
fn namespace_for_prefix(raw : RawNode, prefix : String?) -> String? {
  let declaration = match prefix {
    Some(value) => "xmlns:" + value
    None => "xmlns"
  }
  for attribute in raw.namespaces {
    if attribute.name.qualified_name == declaration {
      return Some(attribute.value)
    }
  }
  None
}

///|
fn has_identity_in_namespace(
  schema : @yang.YangSchema,
  namespace_uri : String,
) -> Bool {
  for document in schema.documents {
    if document.namespace_uri == namespace_uri &&
      document.root.children_named("identity").length() > 0 {
      return true
    }
  }
  false
}

///|
fn find_identity(
  schema : @yang.YangSchema,
  namespace_uri : String,
  local_name : String,
) -> @yang.YangStatement? {
  for document in schema.documents {
    if document.namespace_uri == namespace_uri {
      for identity in document.root.children_named("identity") {
        if identity.arg() == local_name {
          return Some(identity)
        }
      }
    }
  }
  None
}

///|
fn identity_matches_base(
  identity : @yang.YangStatement,
  type_ref : @yang.TypeRef,
) -> Bool {
  for base in type_ref.constraints.bases {
    if local_part(base) == identity.arg() {
      return true
    }
    match identity.child("base") {
      Some(parent) =>
        if local_part(parent.arg()) == local_part(base) {
          return true
        }
      None => ()
    }
  }
  false
}

///|
fn identity_value_error(
  raw : RawNode,
  path : String,
  reason : String,
  namespace_uri : String,
) -> @diagnostic.MoonconfError {
  mapping_error(
    YangValueTypeError,
    "identityref 的 XML 命名空间或身份声明无效",
    raw.location,
    [
      { name: "type", value: "identityref", },
      { name: "value", value: bounded_value(raw.text), },
      { name: "path", value: path, },
      { name: "reason", value: reason, },
      { name: "namespace_uri", value: namespace_uri, },
    ],
  )
}

///|
fn resolve_identityref(
  schema : @yang.YangSchema,
  type_ref : @yang.TypeRef,
  raw : RawNode,
  path : String,
  name : @yang.QualifiedName,
) -> @yang.YangValue raise @diagnostic.MoonconfError {
  let namespace_uri = match name.namespace_uri {
    Some(uri) => Some(uri)
    None =>
      match namespace_for_prefix(raw, name.prefix) {
        Some(uri) => Some(uri)
        None =>
          match raw.original_value {
            Some(@yang.YangValue::Identityref(original)) =>
              if original.prefix == name.prefix &&
                original.local_name == name.local_name {
                original.namespace_uri
              } else {
                None
              }
            _ => None
          }
      }
  }
  if name.prefix is Some(_) && namespace_uri is None {
    raise identity_value_error(raw, path, "unknown_namespace_prefix", "")
  }
  match namespace_uri {
    Some(uri) =>
      if has_identity_in_namespace(schema, uri) {
        let identity = match find_identity(schema, uri, name.local_name) {
          Some(found) => found
          None => raise identity_value_error(raw, path, "unknown_identity", uri)
        }
        if !identity_matches_base(identity, type_ref) {
          raise identity_value_error(raw, path, "identity_base_mismatch", uri)
        }
      }
    None => ()
  }
  @yang.YangValue::Identityref({ ..name, namespace_uri, })
}

///|
fn resolve_instance_identifier(
  schema : @yang.YangSchema,
  raw : RawNode,
  path : String,
  value : @yang.InstanceIdentifierValue,
) -> @yang.YangValue raise @diagnostic.MoonconfError {
  fn resolve_name(
    raw : RawNode,
    path : String,
    declarations : Array[(String, String)],
    name : @yang.QualifiedName,
  ) -> @yang.QualifiedName raise @diagnostic.MoonconfError {
    let prefix = match name.prefix {
      Some(prefix) => prefix
      None =>
        raise instance_value_error(
          "instance-identifier",
          raw.text,
          "explicit_namespace_prefix_required",
          path,
          raw.location,
        )
    }
    match namespace_for_prefix(raw, Some(prefix)) {
      Some(namespace_uri) if namespace_uri.length() > 0 =>
        return { ..name, namespace_uri: Some(namespace_uri), }
      _ => {
        for declaration in declarations {
          if declaration.0 == prefix {
            return { ..name, namespace_uri: Some(declaration.1), }
          }
        }
        raise instance_value_error(
          "instance-identifier",
          raw.text,
          "unknown_namespace_prefix:" + prefix,
          path,
          raw.location,
        )
      }
    }
  }

  let declarations : Array[(String, String)] = []
  match raw.original_value {
    Some(@yang.YangValue::InstanceIdentifier(original)) =>
      for step in original.steps {
        match (step.name.prefix, step.name.namespace_uri) {
          (Some(prefix), Some(namespace_uri)) =>
            declarations.push((prefix, namespace_uri))
          _ => ()
        }
        for predicate in step.predicates {
          match predicate {
            Key(key, _) =>
              match (key.prefix, key.namespace_uri) {
                (Some(prefix), Some(namespace_uri)) =>
                  declarations.push((prefix, namespace_uri))
                _ => ()
              }
            LeafListValue(_) | Position(_) => ()
          }
        }
      }
    _ => ()
  }
  let steps : Array[@yang.InstanceIdentifierStep] = []
  for step in value.steps {
    let predicates : Array[@yang.InstanceIdentifierPredicate] = []
    for predicate in step.predicates {
      match predicate {
        Key(key, key_value) =>
          predicates.push(
            Key(resolve_name(raw, path, declarations, key), key_value),
          )
        LeafListValue(_) | Position(_) => predicates.push(predicate)
      }
    }
    steps.push({
      name: resolve_name(raw, path, declarations, step.name),
      predicates,
    })
  }
  let result = @yang.YangValue::InstanceIdentifier({ ..value, steps, })
  validate_instance_identifier_schema(schema, raw, path, { ..value, steps, })
  result
}

///|
fn parse_union_value(
  schema : @yang.YangSchema,
  siblings : Array[@yang.SchemaNode],
  type_ref : @yang.TypeRef,
  raw : RawNode,
  path : String,
) -> @yang.YangValue raise @diagnostic.MoonconfError {
  match raw.original_value {
    Some(@yang.YangValue::UnionValue(original)) =>
      for member_type in type_ref.constraints.members {
        let outcome = Ok(
          parse_leaf_value(
            schema,
            siblings,
            member_type,
            { ..raw, original_value: Some(original.value), },
            path,
          ),
        ) catch {
          error => Err(error)
        }
        match outcome {
          Ok(value) =>
            return @yang.YangValue::UnionValue({ member_type, value, })
          Err(_) => ()
        }
      }
    _ => ()
  }
  for member_type in type_ref.constraints.members {
    let outcome = Ok(parse_leaf_value(schema, siblings, member_type, raw, path)) catch {
      error => Err(error)
    }
    match outcome {
      Ok(value) => return @yang.YangValue::UnionValue({ member_type, value, })
      Err(_) => ()
    }
  }
  let error = instance_value_error(
    "union",
    raw.text,
    "no_union_member_match",
    path,
    raw.location,
  )
  error.diagnostic().context.push({
    name: "member_types",
    value: join_strings(
      type_ref.constraints.members.map(fn(member_type) { member_type.lexical }),
      ",",
    ),
  })
  raise error
}

///|
fn resolve_leaf_value(
  schema : @yang.YangSchema,
  siblings : Array[@yang.SchemaNode],
  type_ref : @yang.TypeRef,
  raw : RawNode,
  path : String,
  parsed : @yang.YangValue,
  validate_original~ : Bool,
) -> @yang.YangValue raise @diagnostic.MoonconfError {
  let value = match parsed {
    @yang.YangValue::Leafref(_) =>
      validate_leafref_target(type_ref, siblings, schema, raw, path, parsed)
    @yang.YangValue::Identityref(name) =>
      resolve_identityref(schema, type_ref, raw, path, name)
    @yang.YangValue::InstanceIdentifier(instance_path) =>
      resolve_instance_identifier(schema, raw, path, instance_path)
    _ => parsed
  }
  if validate_original {
    match raw.original_value {
      Some(original) =>
        if !@yang.yang_value_semantic_eq(original, value) {
          raise instance_value_error(
            type_ref.builtin.as_string(),
            raw.text,
            "typed_value_mismatch",
            path,
            raw.location,
          )
        }
      None => ()
    }
  }
  value
}

///|
fn parse_leaf_value(
  schema : @yang.YangSchema,
  siblings : Array[@yang.SchemaNode],
  type_ref : @yang.TypeRef,
  raw : RawNode,
  path : String,
) -> @yang.YangValue raise @diagnostic.MoonconfError {
  if type_ref.builtin == @yang.BuiltinType::Empty && raw.text.length() > 0 {
    raise instance_value_error(
      "empty",
      raw.text,
      "empty_contains_text",
      path,
      raw.location,
    )
  }
  if type_ref.builtin == @yang.BuiltinType::Union {
    return parse_union_value(schema, siblings, type_ref, raw, path)
  }
  let outcome = Ok(
    @yang.parse_yang_value(type_ref, raw.text, location=raw.location),
  ) catch {
    error => Err(error)
  }
  let parsed = match outcome {
    Ok(value) => value
    Err(error) =>
      raise enrich_value_error(type_ref, raw, path, error.diagnostic())
  }
  resolve_leaf_value(
    schema,
    siblings,
    type_ref,
    raw,
    path,
    parsed,
    validate_original=true,
  )
}

///|
fn bind_node(
  schema : @yang.YangSchema,
  siblings : Array[@yang.SchemaNode],
  schema_node : @yang.SchemaNode,
  raw : RawNode,
  path : String,
  instance_index : Int32,
) -> DataNode raise @diagnostic.MoonconfError {
  if !kind_matches(raw.kind, schema_node.kind) {
    raise namespace_error(
      raw,
      path,
      schema_node.namespace_uri,
      "node_kind_mismatch",
    )
  }
  match schema_node.kind {
    @yang.SchemaNodeKind::Leaf | @yang.SchemaNodeKind::LeafList => {
      if raw.children.length() > 0 {
        raise instance_value_error(
          schema_node.type_ref.unwrap().builtin.as_string(),
          raw.text,
          "leaf_contains_element",
          path,
          raw.location,
        )
      }
      let value = parse_leaf_value(
        schema,
        siblings,
        schema_node.type_ref.unwrap(),
        raw,
        path,
      )
      if schema_node.kind == @yang.SchemaNodeKind::Leaf {
        Leaf({ name: raw.name, value, })
      } else {
        LeafListEntry({ name: raw.name, value, })
      }
    }
    @yang.SchemaNodeKind::Container => {
      if !is_space_only(raw.text) {
        raise instance_value_error(
          "container",
          raw.text,
          "container_contains_text",
          path,
          raw.location,
        )
      }
      Container({
        name: raw.name,
        children: validate_children(
          schema,
          schema_node.children,
          raw.children,
          path,
          schema_node.namespace_uri,
          None,
        ),
      })
    }
    @yang.SchemaNodeKind::List => {
      if !is_space_only(raw.text) {
        raise instance_value_error(
          "list",
          raw.text,
          "list_contains_text",
          path,
          raw.location,
        )
      }
      let children = validate_children(
        schema,
        schema_node.children,
        raw.children,
        path,
        schema_node.namespace_uri,
        Some({ path, key_names: schema_node.key_names, instance_index, }),
      )
      for key in schema_node.key_names {
        if !has_key_leaf(children, key) {
          raise key_error(
            path,
            key,
            instance_index,
            "missing",
            None,
            raw.location,
            None,
          )
        }
      }
      List({ name: raw.name, children, key_names: schema_node.key_names, })
    }
    @yang.SchemaNodeKind::Choice =>
      raise namespace_error(
        raw,
        path,
        schema_node.namespace_uri,
        "choice_wrapper_not_allowed",
      )
  }
}

///|
fn validate_roots(
  schema : @yang.YangSchema,
  roots : Array[RawNode],
) -> Array[DataNode] raise @diagnostic.MoonconfError {
  let roots = validate_children(
    schema,
    schema.roots,
    roots,
    "",
    schema.primary.namespace_uri,
    None,
  )
  validate_tree_presence(schema.roots, roots, "")
  roots
}

///|
/// Bind one complete XML document to a fully resolved schema atomically.
pub fn parse_instance(
  schema : @yang.YangSchema,
  source : @xml.XmlSource,
  limits : @profile.ProcessingLimits,
) -> DataInstance raise @diagnostic.MoonconfError {
  let document = @xml.parse_xml(source, limits)
  let roots = validate_roots(schema, [raw_from_xml(document.root, [])])
  { schema, roots, }
}

///|
/// Validate strongly typed nodes through the same binder used for XML input.
pub fn create_instance(
  schema : @yang.YangSchema,
  roots : Array[DataNode],
) -> DataInstance raise @diagnostic.MoonconfError {
  { schema, roots: validate_roots(schema, raw_children(roots)), }
}

///|
fn ensure_output_limit(
  item : String,
  actual : Int32,
  limit : Int32,
) -> Unit raise @diagnostic.MoonconfError {
  if actual > limit {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(item, actual, limit),
    )
  }
}

///|
fn add_value_namespace(
  attributes : Array[@xml.XmlAttribute],
  prefix : String,
  namespace_uri : String,
) -> Unit {
  if prefix == "xmlns" || prefix == "xml" {
    return
  }
  for attribute in attributes {
    if attribute.name.prefix == Some("xmlns") &&
      attribute.name.local_name == prefix {
      return
    }
  }
  attributes.push({
    name: @xml.XmlName::make(
      "http://www.w3.org/2000/xmlns/",
      prefix,
      prefix=Some("xmlns"),
    ),
    value: namespace_uri,
  })
}

///|
fn add_value_namespaces(
  attributes : Array[@xml.XmlAttribute],
  value : @yang.YangValue,
) -> Unit {
  match value {
    @yang.YangValue::Identityref(name) =>
      match (name.prefix, name.namespace_uri) {
        (Some(prefix), Some(namespace_uri)) =>
          add_value_namespace(attributes, prefix, namespace_uri)
        _ => ()
      }
    @yang.YangValue::UnionValue(union) =>
      add_value_namespaces(attributes, union.value)
    @yang.YangValue::InstanceIdentifier(path) =>
      for step in path.steps {
        match (step.name.prefix, step.name.namespace_uri) {
          (Some(prefix), Some(namespace_uri)) =>
            add_value_namespace(attributes, prefix, namespace_uri)
          _ => ()
        }
        for predicate in step.predicates {
          match predicate {
            Key(key, _) =>
              match (key.prefix, key.namespace_uri) {
                (Some(prefix), Some(namespace_uri)) =>
                  add_value_namespace(attributes, prefix, namespace_uri)
                _ => ()
              }
            LeafListValue(_) | Position(_) => ()
          }
        }
      }
    _ => ()
  }
}

///|
fn data_to_xml(
  node : DataNode,
  parent_namespace : String,
  depth : Int32,
  node_count : Array[Int32],
  limits : @profile.ProcessingLimits,
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  ensure_output_limit("xml_depth", depth, limits.max_xml_depth)
  node_count[0] += 1
  ensure_output_limit("xml_nodes", node_count[0], limits.max_xml_nodes)
  let name = node.name()
  let normalized_name = @xml.XmlName::make(name.namespace_uri, name.local_name)
  let attributes : Array[@xml.XmlAttribute] = []
  if (depth == 1 && name.namespace_uri.length() > 0) ||
    (depth > 1 && name.namespace_uri != parent_namespace) {
    attributes.push({
      name: @xml.XmlName::make("", "xmlns"),
      value: name.namespace_uri,
    })
  }
  match node {
    Leaf(value) => {
      node_count[0] += 1
      ensure_output_limit("xml_nodes", node_count[0], limits.max_xml_nodes)
      add_value_namespaces(attributes, value.value)
      {
        name: normalized_name,
        attributes,
        content: [@xml.XmlContent::Text(value_lexical(value.value))],
        location: None,
      }
    }
    LeafListEntry(value) => {
      node_count[0] += 1
      ensure_output_limit("xml_nodes", node_count[0], limits.max_xml_nodes)
      add_value_namespaces(attributes, value.value)
      {
        name: normalized_name,
        attributes,
        content: [@xml.XmlContent::Text(value_lexical(value.value))],
        location: None,
      }
    }
    Container(value) => {
      let content : Array[@xml.XmlContent] = []
      for child in value.children {
        content.push(
          @xml.XmlContent::Element(
            data_to_xml(
              child,
              name.namespace_uri,
              depth + 1,
              node_count,
              limits,
            ),
          ),
        )
      }
      { name: normalized_name, attributes, content, location: None, }
    }
    List(value) => {
      let content : Array[@xml.XmlContent] = []
      for child in value.children {
        content.push(
          @xml.XmlContent::Element(
            data_to_xml(
              child,
              name.namespace_uri,
              depth + 1,
              node_count,
              limits,
            ),
          ),
        )
      }
      { name: normalized_name, attributes, content, location: None, }
    }
  }
}

///|
/// Revalidate before encoding so manually assembled DataInstance values cannot
/// bypass mapping checks. One XML document always has exactly one root element.
pub fn encode_instance(
  instance : DataInstance,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  let checked = create_instance(instance.schema, instance.roots)
  if checked.roots.length() != 1 {
    let actual = checked.roots.length()
    let raw = if actual > 0 {
      raw_from_data(checked.roots[0])
    } else {
      {
        name: @xml.XmlName::make("", "<missing>"),
        kind: XmlInput,
        text: "",
        children: [],
        namespaces: [],
        original_value: None,
        location: None,
      }
    }
    raise namespace_error(
      raw,
      "/",
      checked.schema.primary.namespace_uri,
      "single_root_required:" + actual.to_string(),
    )
  }
  @xml.encode_element(data_to_xml(checked.roots[0], "", 1, [0], limits), limits)
}
