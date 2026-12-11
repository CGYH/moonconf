///|
pub const NETCONF_BASE_NAMESPACE : String = "urn:ietf:params:xml:ns:netconf:base:1.0"

///|
#derive(@debug.Debug, Eq)
pub(all) enum DatastoreRef {
  Running
  Candidate
  Startup
  Url(String)
  Named(@xml.XmlName)
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum EditOperation {
  Merge
  Replace
  Create
  Delete
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct GetOperation {
  filter : @xml.XmlElement?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct GetConfigOperation {
  source : DatastoreRef
  filter : @xml.XmlElement?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct EditConfigOperation {
  target : DatastoreRef
  config : @xml.XmlElement
  default_operation : String?
  error_option : String?
  test_option : String?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct CopyConfigOperation {
  source : DatastoreRef
  target : DatastoreRef
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct DeleteConfigOperation {
  target : DatastoreRef
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct LockOperation {
  target : DatastoreRef
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct UnlockOperation {
  target : DatastoreRef
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct CloseSessionOperation {}

///|
#derive(@debug.Debug, Eq)
pub(all) enum Operation {
  Get(GetOperation)
  GetConfig(GetConfigOperation)
  EditConfig(EditConfigOperation)
  CopyConfig(CopyConfigOperation)
  DeleteConfig(DeleteConfigOperation)
  Lock(LockOperation)
  Unlock(UnlockOperation)
  CloseSession(CloseSessionOperation)
}

///|
pub fn Operation::name(self : Operation) -> String {
  match self {
    Get(_) => "get"
    GetConfig(_) => "get-config"
    EditConfig(_) => "edit-config"
    CopyConfig(_) => "copy-config"
    DeleteConfig(_) => "delete-config"
    Lock(_) => "lock"
    Unlock(_) => "unlock"
    CloseSession(_) => "close-session"
  }
}

///|
pub fn DatastoreRef::name(self : DatastoreRef) -> String {
  match self {
    Running => "running"
    Candidate => "candidate"
    Startup => "startup"
    Url(_) => "url"
    Named(name) => name.local_name
  }
}

///|
pub fn EditOperation::as_string(self : EditOperation) -> String {
  match self {
    Merge => "merge"
    Replace => "replace"
    Create => "create"
    Delete => "delete"
  }
}

///|
fn operation_error(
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
fn incomplete(
  operation : String,
  missing_field : String,
  location : @diagnostic.SourceSpan?,
) -> @diagnostic.MoonconfError {
  operation_error(
    NetconfOperationIncomplete,
    "NETCONF 操作缺少必需字段或字段结构无效",
    location,
    [
      { name: "operation", value: operation, },
      { name: "missing_field", value: missing_field, },
    ],
  )
}

///|
fn unsupported(
  operation : String,
  reason : String,
  location : @diagnostic.SourceSpan?,
) -> @diagnostic.MoonconfError {
  operation_error(
    NetconfOperationUnsupported,
    "NETCONF 操作或扩展结构超出 P0 范围",
    location,
    [
      { name: "operation", value: operation, },
      { name: "reason", value: reason, },
    ],
  )
}

///|
fn nc_name(local_name : String) -> @xml.XmlName {
  @xml.XmlName::make(NETCONF_BASE_NAMESPACE, local_name)
}

///|
fn nc_element(
  local_name : String,
  content : Array[@xml.XmlContent],
) -> @xml.XmlElement {
  { name: nc_name(local_name), attributes: [], content, location: None, }
}

///|
fn optional_child(
  parent : @xml.XmlElement,
  operation : String,
  local_name : String,
) -> @xml.XmlElement? raise @diagnostic.MoonconfError {
  let found : Array[@xml.XmlElement] = []
  for child in parent.element_children() {
    if child.name.namespace_uri == NETCONF_BASE_NAMESPACE &&
      child.name.local_name == local_name {
      found.push(child)
    }
  }
  if found.length() > 1 {
    raise operation_error(
      NetconfOperationIncomplete,
      "NETCONF 操作字段重复",
      parent.location,
      [
        { name: "operation", value: operation, },
        { name: "missing_field", value: "duplicate:" + local_name, },
      ],
    )
  }
  if found.length() == 1 {
    Some(found[0])
  } else {
    None
  }
}

///|
fn required_child(
  parent : @xml.XmlElement,
  operation : String,
  local_name : String,
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  match optional_child(parent, operation, local_name) {
    Some(child) => child
    None => raise incomplete(operation, local_name, parent.location)
  }
}

///|
fn only_supported_children(
  element : @xml.XmlElement,
  allowed : Array[String],
) -> Unit raise @diagnostic.MoonconfError {
  for child in element.element_children() {
    let mut accepted = child.name.namespace_uri == NETCONF_BASE_NAMESPACE
    if accepted {
      accepted = false
      for name in allowed {
        if child.name.local_name == name {
          accepted = true
        }
      }
    }
    if !accepted {
      raise unsupported(
        element.name.local_name,
        "unexpected_child:" + child.name.qualified_name,
        child.location,
      )
    }
  }
}

///|
fn parse_datastore(
  operation : String,
  field : String,
  wrapper : @xml.XmlElement,
) -> DatastoreRef raise @diagnostic.MoonconfError {
  let children = wrapper.element_children()
  if children.length() != 1 || !wrapper.text_content().trim().is_empty() {
    raise incomplete(operation, field, wrapper.location)
  }
  let element = children[0]
  if element.name.namespace_uri == NETCONF_BASE_NAMESPACE {
    match element.name.local_name {
      "running" => return Running
      "candidate" => return Candidate
      "startup" => return Startup
      "url" => {
        if element.element_children().length() > 0 ||
          element.text_content().is_empty() {
          raise incomplete(operation, field + ":url", element.location)
        }
        return Url(element.text_content())
      }
      _ => ()
    }
  }
  if element.element_children().length() > 0 ||
    !element.text_content().trim().is_empty() {
    raise unsupported(operation, "datastore_value:" + field, element.location)
  }
  Named(element.name)
}

///|
fn datastore_element(reference : DatastoreRef) -> @xml.XmlElement {
  match reference {
    Running => nc_element("running", [])
    Candidate => nc_element("candidate", [])
    Startup => nc_element("startup", [])
    Url(value) => nc_element("url", [@xml.XmlContent::Text(value)])
    Named(name) => { name, attributes: [], content: [], location: None, }
  }
}

///|
fn datastore_wrapper(
  local_name : String,
  reference : DatastoreRef,
) -> @xml.XmlElement {
  nc_element(local_name, [
    @xml.XmlContent::Element(datastore_element(reference)),
  ])
}

///|
fn parse_filter(
  operation : String,
  element : @xml.XmlElement,
) -> @xml.XmlElement? raise @diagnostic.MoonconfError {
  optional_child(element, operation, "filter")
}

///|
fn validate_filter(
  operation : String,
  filter : @xml.XmlElement?,
) -> Unit raise @diagnostic.MoonconfError {
  match filter {
    Some(element) =>
      if element.name.namespace_uri != NETCONF_BASE_NAMESPACE ||
        element.name.local_name != "filter" {
        raise unsupported(operation, "invalid_filter", element.location)
      }
    None => ()
  }
}

///|
fn edit_operation_attribute(element : @xml.XmlElement) -> @xml.XmlAttribute? {
  for attribute in element.attributes {
    if attribute.name.namespace_uri == NETCONF_BASE_NAMESPACE &&
      attribute.name.local_name == "operation" {
      return Some(attribute)
    }
  }
  None
}

///|
fn parse_edit_operation(
  value : String,
  path : String,
  location : @diagnostic.SourceSpan?,
) -> EditOperation raise @diagnostic.MoonconfError {
  match value {
    "merge" => Merge
    "replace" => Replace
    "create" => Create
    "delete" => Delete
    _ =>
      raise operation_error(
        EditConfigOperationInvalid,
        "edit-config 的 operation 必须是 merge/replace/create/delete",
        location,
        [
          { name: "operation", value: "edit-config", },
          { name: "edit_operation", value, },
          { name: "value", value, },
          { name: "path", value: path, },
        ],
      )
  }
}

///|
fn validate_edit_tree(
  element : @xml.XmlElement,
  path : String,
) -> Unit raise @diagnostic.MoonconfError {
  match edit_operation_attribute(element) {
    Some(attribute) =>
      parse_edit_operation(attribute.value, path, element.location) |> ignore
    None => ()
  }
  for child in element.element_children() {
    validate_edit_tree(child, path + "/" + child.name.local_name)
  }
}

///|
pub fn EditConfigOperation::root_operation(
  self : EditConfigOperation,
) -> EditOperation raise @diagnostic.MoonconfError {
  let roots = self.config.element_children()
  if roots.length() == 0 {
    return Merge
  }
  match edit_operation_attribute(roots[0]) {
    Some(attribute) =>
      parse_edit_operation(
        attribute.value,
        "/rpc/edit-config/config/" + roots[0].name.local_name,
        roots[0].location,
      )
    None => Merge
  }
}

///|
fn first_explicit_operation(
  element : @xml.XmlElement,
  path : String,
) -> EditOperation? raise @diagnostic.MoonconfError {
  match edit_operation_attribute(element) {
    Some(attribute) =>
      return Some(parse_edit_operation(attribute.value, path, element.location))
    None => ()
  }
  for child in element.element_children() {
    match first_explicit_operation(child, path + "/" + child.name.local_name) {
      Some(operation) => return Some(operation)
      None => ()
    }
  }
  None
}

///|
/// Return the first explicitly declared operation in document order, or the
/// root default (merge) when neither the root nor a descendant declares one.
pub fn EditConfigOperation::edit_operation(
  self : EditConfigOperation,
) -> EditOperation raise @diagnostic.MoonconfError {
  match first_explicit_operation(self.config, "/rpc/edit-config/config") {
    Some(operation) => operation
    None => self.root_operation()
  }
}

///|
fn optional_text(
  parent : @xml.XmlElement,
  local_name : String,
) -> String? raise @diagnostic.MoonconfError {
  match optional_child(parent, "edit-config", local_name) {
    Some(element) => Some(element.text_content())
    None => None
  }
}

///|
fn validate_choice_value(
  field : String,
  value : String?,
  allowed : Array[String],
) -> Unit raise @diagnostic.MoonconfError {
  match value {
    Some(actual) => {
      for expected in allowed {
        if actual == expected {
          return
        }
      }
      raise unsupported("edit-config", "invalid_" + field + ":" + actual, None)
    }
    None => ()
  }
}

///|
fn validate_edit_options(
  default_operation : String?,
  error_option : String?,
  test_option : String?,
) -> Unit raise @diagnostic.MoonconfError {
  validate_choice_value("default_operation", default_operation, [
    "merge", "replace", "none",
  ])
  validate_choice_value("error_option", error_option, [
    "stop-on-error", "continue-on-error", "rollback-on-error",
  ])
  validate_choice_value("test_option", test_option, [
    "test-then-set", "set", "test-only",
  ])
}

///|
fn parse_edit_config(
  element : @xml.XmlElement,
) -> EditConfigOperation raise @diagnostic.MoonconfError {
  only_supported_children(element, [
    "target", "default-operation", "error-option", "test-option", "config",
  ])
  let target = parse_datastore(
    "edit-config",
    "target",
    required_child(element, "edit-config", "target"),
  )
  let config = required_child(element, "edit-config", "config")
  let default_operation = optional_text(element, "default-operation")
  let error_option = optional_text(element, "error-option")
  let test_option = optional_text(element, "test-option")
  validate_edit_options(default_operation, error_option, test_option)
  validate_edit_tree(config, "/rpc/edit-config/config")
  { target, config, default_operation, error_option, test_option, }
}

///|
fn parse_operation_known(
  element : @xml.XmlElement,
) -> Operation raise @diagnostic.MoonconfError {
  match element.name.local_name {
    "get" => {
      only_supported_children(element, ["filter"])
      Get({ filter: parse_filter("get", element), })
    }
    "get-config" => {
      only_supported_children(element, ["source", "filter"])
      GetConfig({
        source: parse_datastore(
          "get-config",
          "source",
          required_child(element, "get-config", "source"),
        ),
        filter: parse_filter("get-config", element),
      })
    }
    "edit-config" => EditConfig(parse_edit_config(element))
    "copy-config" => {
      only_supported_children(element, ["source", "target"])
      CopyConfig({
        source: parse_datastore(
          "copy-config",
          "source",
          required_child(element, "copy-config", "source"),
        ),
        target: parse_datastore(
          "copy-config",
          "target",
          required_child(element, "copy-config", "target"),
        ),
      })
    }
    "delete-config" => {
      only_supported_children(element, ["target"])
      DeleteConfig({
        target: parse_datastore(
          "delete-config",
          "target",
          required_child(element, "delete-config", "target"),
        ),
      })
    }
    "lock" => {
      only_supported_children(element, ["target"])
      Lock({
        target: parse_datastore(
          "lock",
          "target",
          required_child(element, "lock", "target"),
        ),
      })
    }
    "unlock" => {
      only_supported_children(element, ["target"])
      Unlock({
        target: parse_datastore(
          "unlock",
          "target",
          required_child(element, "unlock", "target"),
        ),
      })
    }
    "close-session" => {
      only_supported_children(element, [])
      CloseSession(CloseSessionOperation::{ })
    }
    _ =>
      raise unsupported(
        element.name.qualified_name,
        "unknown_operation",
        element.location,
      )
  }
}

///|
pub fn parse_operation(
  element : @xml.XmlElement,
) -> Operation raise @diagnostic.MoonconfError {
  if element.name.namespace_uri != NETCONF_BASE_NAMESPACE {
    raise operation_error(
      NetconfNamespaceError,
      "NETCONF 操作必须使用 base 1.0 命名空间",
      element.location,
      [
        { name: "actual_namespace", value: element.name.namespace_uri, },
        { name: "expected_namespace", value: NETCONF_BASE_NAMESPACE, },
        { name: "element", value: element.name.local_name, },
      ],
    )
  }
  parse_operation_known(element)
}

///|
pub fn decode_operation(
  source : @xml.XmlSource,
  limits : @profile.ProcessingLimits,
) -> Operation raise @diagnostic.MoonconfError {
  parse_operation(@xml.parse_xml(source, limits).root)
}

///|
fn optional_text_element(
  local_name : String,
  value : String?,
) -> Array[@xml.XmlContent] {
  match value {
    Some(text) =>
      [
        @xml.XmlContent::Element(
          nc_element(local_name, [@xml.XmlContent::Text(text)]),
        ),
      ]
    None => []
  }
}

///|
fn namespace_attribute(
  prefix : String,
  namespace_uri : String,
) -> @xml.XmlAttribute {
  if prefix == "" {
    { name: @xml.XmlName::make("", "xmlns"), value: namespace_uri, }
  } else {
    {
      name: @xml.XmlName::make(
        "http://www.w3.org/2000/xmlns/",
        prefix,
        prefix=Some("xmlns"),
      ),
      value: namespace_uri,
    }
  }
}

///|
fn declaration_prefix(attribute : @xml.XmlAttribute) -> String? {
  if attribute.name.qualified_name == "xmlns" {
    Some("")
  } else if attribute.name.prefix == Some("xmlns") {
    Some(attribute.name.local_name)
  } else {
    None
  }
}

///|
fn binding(attributes : Array[@xml.XmlAttribute], prefix : String) -> String? {
  let mut index = attributes.length()
  while index > 0 {
    index -= 1
    let attribute = attributes[index]
    match declaration_prefix(attribute) {
      Some(actual) => if actual == prefix { return Some(attribute.value) }
      None => ()
    }
  }
  None
}

///|
fn ensure_binding(
  attributes : Array[@xml.XmlAttribute],
  inherited : Array[@xml.XmlAttribute],
  prefix : String,
  namespace_uri : String,
  location : @diagnostic.SourceSpan?,
) -> Unit raise @diagnostic.MoonconfError {
  for attribute in attributes {
    if declaration_prefix(attribute) == Some(prefix) {
      if attribute.value != namespace_uri {
        raise operation_error(
          NetconfNamespaceError,
          "XML prefix 的本地声明与名称 URI 冲突",
          location,
          [{ name: "prefix", value: prefix, }],
        )
      }
      return
    }
  }
  if binding(inherited, prefix) == Some(namespace_uri) {
    return
  }
  if prefix == "" && namespace_uri == "" && binding(inherited, "") is None {
    return
  }
  let declaration = namespace_attribute(prefix, namespace_uri)
  attributes.push(declaration)
  inherited.push(declaration)
}

///|
pub fn ensure_namespaces(
  element : @xml.XmlElement,
  inherited : Array[@xml.XmlAttribute],
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  let attributes : Array[@xml.XmlAttribute] = []
  let scope : Array[@xml.XmlAttribute] = []
  for attribute in inherited {
    scope.push(attribute)
  }
  for attribute in element.attributes {
    attributes.push(attribute)
    if declaration_prefix(attribute) is Some(_) {
      scope.push(attribute)
    }
  }
  let prefix = match element.name.prefix {
    Some(value) => value
    None => ""
  }
  ensure_binding(
    attributes,
    scope,
    prefix,
    element.name.namespace_uri,
    element.location,
  )
  for attribute in attributes {
    if declaration_prefix(attribute) is None && attribute.name.prefix is Some(_) {
      ensure_binding(
        attributes,
        scope,
        attribute.name.prefix.unwrap(),
        attribute.name.namespace_uri,
        element.location,
      )
    }
  }
  let content : Array[@xml.XmlContent] = []
  for item in element.content {
    match item {
      @xml.XmlContent::Element(child) =>
        content.push(@xml.XmlContent::Element(ensure_namespaces(child, scope)))
      @xml.XmlContent::Text(text) => content.push(@xml.XmlContent::Text(text))
      @xml.XmlContent::CData(text) => content.push(@xml.XmlContent::CData(text))
    }
  }
  { name: element.name, attributes, content, location: element.location, }
}

///|
fn checked_config(
  config : @xml.XmlElement,
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  if config.name.namespace_uri != NETCONF_BASE_NAMESPACE ||
    config.name.local_name != "config" {
    raise unsupported("edit-config", "invalid_config_wrapper", config.location)
  }
  validate_edit_tree(config, "/rpc/edit-config/config")
  config
}

///|
fn operation_xml_unchecked(
  operation : Operation,
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  let content : Array[@xml.XmlContent] = []
  match operation {
    Get(value) => {
      validate_filter("get", value.filter)
      match value.filter {
        Some(filter) => content.push(@xml.XmlContent::Element(filter))
        None => ()
      }
    }
    GetConfig(value) => {
      validate_filter("get-config", value.filter)
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("source", value.source)),
      )
      match value.filter {
        Some(filter) => content.push(@xml.XmlContent::Element(filter))
        None => ()
      }
    }
    EditConfig(value) => {
      validate_edit_options(
        value.default_operation,
        value.error_option,
        value.test_option,
      )
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("target", value.target)),
      )
      for
        item in optional_text_element(
          "default-operation",
          value.default_operation,
        ) {
        content.push(item)
      }
      for item in optional_text_element("error-option", value.error_option) {
        content.push(item)
      }
      for item in optional_text_element("test-option", value.test_option) {
        content.push(item)
      }
      content.push(@xml.XmlContent::Element(checked_config(value.config)))
    }
    CopyConfig(value) => {
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("target", value.target)),
      )
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("source", value.source)),
      )
    }
    DeleteConfig(value) =>
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("target", value.target)),
      )
    Lock(value) =>
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("target", value.target)),
      )
    Unlock(value) =>
      content.push(
        @xml.XmlContent::Element(datastore_wrapper("target", value.target)),
      )
    CloseSession(_) => ()
  }
  let root = nc_element(operation.name(), content)
  root.attributes.push(namespace_attribute("", NETCONF_BASE_NAMESPACE))
  ensure_namespaces(root, [])
}

///|
pub fn operation_to_xml(
  operation : Operation,
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  operation_xml_unchecked(operation)
}

///|
pub fn encode_operation(
  operation : Operation,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  @xml.encode_element(operation_to_xml(operation), limits)
}

///|
pub fn require_device_execution(
  operation : Operation,
) -> Unit raise @diagnostic.MoonconfError {
  raise operation_error(
    OfflineExecutionUnavailable,
    "moonconf 仅提供离线编解码，不能确认真实设备或 datastore 执行状态",
    None,
    [{ name: "operation", value: operation.name(), }],
  )
}

///|
fn xml_name_equal(left : @xml.XmlName, right : @xml.XmlName) -> Bool {
  left.namespace_uri == right.namespace_uri &&
  left.local_name == right.local_name
}

///|
priv enum SemanticContent {
  Element(@xml.XmlElement)
  Text(String)
}

///|
fn merged_content(element : @xml.XmlElement) -> Array[SemanticContent] {
  let result : Array[SemanticContent] = []
  let mut text = ""
  for item in element.content {
    match item {
      @xml.XmlContent::Text(value) | @xml.XmlContent::CData(value) =>
        text += value
      @xml.XmlContent::Element(child) => {
        if text.length() > 0 {
          result.push(Text(text))
          text = ""
        }
        result.push(Element(child))
      }
    }
  }
  if text.length() > 0 {
    result.push(Text(text))
  }
  result
}

///|
pub fn xml_semantic_equal(
  left : @xml.XmlElement,
  right : @xml.XmlElement,
) -> Bool {
  if !xml_name_equal(left.name, right.name) {
    return false
  }
  let left_attributes : Array[@xml.XmlAttribute] = []
  let right_attributes : Array[@xml.XmlAttribute] = []
  for attribute in left.attributes {
    if declaration_prefix(attribute) is None {
      left_attributes.push(attribute)
    }
  }
  for attribute in right.attributes {
    if declaration_prefix(attribute) is None {
      right_attributes.push(attribute)
    }
  }
  if left_attributes.length() != right_attributes.length() {
    return false
  }
  for index in 0..<left_attributes.length() {
    if !xml_name_equal(
        left_attributes[index].name,
        right_attributes[index].name,
      ) ||
      left_attributes[index].value != right_attributes[index].value {
      return false
    }
  }
  let left_content = merged_content(left)
  let right_content = merged_content(right)
  if left_content.length() != right_content.length() {
    return false
  }
  for index in 0..<left_content.length() {
    match (left_content[index], right_content[index]) {
      (Element(a), Element(b)) => if !xml_semantic_equal(a, b) { return false }
      (Text(a), Text(b)) => if a != b { return false }
      _ => return false
    }
  }
  true
}

///|
fn optional_xml_equal(
  left : @xml.XmlElement?,
  right : @xml.XmlElement?,
) -> Bool {
  match (left, right) {
    (Some(a), Some(b)) => xml_semantic_equal(a, b)
    (None, None) => true
    _ => false
  }
}

///|
pub fn Operation::semantic_eq(self : Operation, other : Operation) -> Bool {
  match (self, other) {
    (Get(left), Get(right)) => optional_xml_equal(left.filter, right.filter)
    (GetConfig(left), GetConfig(right)) =>
      left.source == right.source &&
      optional_xml_equal(left.filter, right.filter)
    (EditConfig(left), EditConfig(right)) =>
      left.target == right.target &&
      left.default_operation == right.default_operation &&
      left.error_option == right.error_option &&
      left.test_option == right.test_option &&
      xml_semantic_equal(left.config, right.config)
    (CopyConfig(left), CopyConfig(right)) =>
      left.source == right.source && left.target == right.target
    (DeleteConfig(left), DeleteConfig(right)) => left.target == right.target
    (Lock(left), Lock(right)) => left.target == right.target
    (Unlock(left), Unlock(right)) => left.target == right.target
    (CloseSession(_), CloseSession(_)) => true
    _ => false
  }
}
