///|
pub const CLASSIC_DELIMITER : String = "]]>]]>"

///|
#derive(@debug.Debug, Eq)
pub(all) struct NetconfSource {
  name : String
  text : String
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct Hello {
  capabilities : Array[String]
  session_id : String?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct Rpc {
  message_id : String
  operation : @operation.Operation
  extensions : Array[@xml.XmlElement]
  extension_attributes : Array[@xml.XmlAttribute]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum ErrorType {
  Transport
  Rpc
  Protocol
  Application
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum ErrorSeverity {
  Error
  Warning
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct ErrorMessage {
  text : String
  language : String?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct RpcError {
  error_type : ErrorType
  error_tag : String
  severity : ErrorSeverity
  app_tag : String?
  path : String?
  message : ErrorMessage?
  info : @xml.XmlElement?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct RpcReply {
  message_id : String?
  data : Array[@xml.XmlElement]
  data_present : Bool
  errors : Array[RpcError]
  extensions : Array[@xml.XmlElement]
  extension_attributes : Array[@xml.XmlAttribute]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum NetconfMessage {
  Hello(Hello)
  Rpc(Rpc)
  RpcReply(RpcReply)
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct RpcExchange {
  request : Rpc
  reply : RpcReply
}

///|
fn netconf_error(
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
fn nc_name(local_name : String) -> @xml.XmlName {
  @xml.XmlName::make(@operation.NETCONF_BASE_NAMESPACE, local_name)
}

///|
fn nc_element(
  local_name : String,
  content : Array[@xml.XmlContent],
) -> @xml.XmlElement {
  { name: nc_name(local_name), attributes: [], content, location: None, }
}

///|
fn nc_child(element : @xml.XmlElement, local_name : String) -> @xml.XmlElement? {
  element.child(@operation.NETCONF_BASE_NAMESPACE, local_name)
}

///|
fn require_namespace(
  element : @xml.XmlElement,
) -> Unit raise @diagnostic.MoonconfError {
  if element.name.namespace_uri != @operation.NETCONF_BASE_NAMESPACE {
    raise netconf_error(
      NetconfNamespaceError,
      "NETCONF 消息必须使用 base 1.0 命名空间",
      element.location,
      [
        { name: "actual_namespace", value: element.name.namespace_uri, },
        {
          name: "expected_namespace",
          value: @operation.NETCONF_BASE_NAMESPACE,
        },
        { name: "element", value: element.name.local_name, },
      ],
    )
  }
}

///|
fn optional_nc_text(element : @xml.XmlElement, local_name : String) -> String? {
  match nc_child(element, local_name) {
    Some(child) => Some(child.text_content())
    None => None
  }
}

///|
fn parse_hello(
  element : @xml.XmlElement,
) -> Hello raise @diagnostic.MoonconfError {
  let capabilities : Array[String] = []
  match nc_child(element, "capabilities") {
    Some(container) =>
      for child in container.element_children() {
        if child.name.namespace_uri == @operation.NETCONF_BASE_NAMESPACE &&
          child.name.local_name == "capability" &&
          child.text_content().length() > 0 {
          capabilities.push(child.text_content())
        } else {
          raise netconf_error(
            NetconfCapabilityError,
            "hello capability 元素结构无效",
            child.location,
            [{ name: "path", value: "/hello/capabilities", }],
          )
        }
      }
    None => ()
  }
  if capabilities.length() == 0 {
    raise netconf_error(
      NetconfCapabilityError,
      "hello 至少需要一个非空 capability",
      element.location,
      [
        { name: "path", value: "/hello/capabilities", },
        { name: "declared_count", value: "0", },
      ],
    )
  }
  { capabilities, session_id: optional_nc_text(element, "session-id"), }
}

///|
pub fn common_capabilities(left : Hello, right : Hello) -> Array[String] {
  let common : Array[String] = []
  for capability in left.capabilities {
    let mut right_has = false
    for other in right.capabilities {
      if capability == other {
        right_has = true
      }
    }
    if right_has {
      let mut duplicate = false
      for existing in common {
        if existing == capability {
          duplicate = true
        }
      }
      if !duplicate {
        common.push(capability)
      }
    }
  }
  for index in 0..<common.length() {
    let mut smallest = index
    for candidate in (index + 1)..<common.length() {
      if common[candidate] < common[smallest] {
        smallest = candidate
      }
    }
    if smallest != index {
      let temporary = common[index]
      common[index] = common[smallest]
      common[smallest] = temporary
    }
  }
  common
}

///|
fn message_id_attribute(element : @xml.XmlElement) -> String? {
  match element.attribute("message-id") {
    Some(attribute) => Some(attribute.value)
    None => None
  }
}

///|
fn message_extension_attributes(
  element : @xml.XmlElement,
) -> Array[@xml.XmlAttribute] {
  let attributes : Array[@xml.XmlAttribute] = []
  for attribute in element.attributes {
    let name = attribute.name
    if name.local_name != "message-id" &&
      name.local_name != "xmlns" &&
      name.prefix != Some("xmlns") &&
      name.namespace_uri != "http://www.w3.org/2000/xmlns/" {
      attributes.push(attribute)
    }
  }
  attributes
}

///|
fn parse_rpc(element : @xml.XmlElement) -> Rpc raise @diagnostic.MoonconfError {
  let message_id = match message_id_attribute(element) {
    Some(value) if value.length() > 0 => value
    _ =>
      raise netconf_error(
        NetconfMessageIdError,
        "rpc 缺少非空 message-id",
        element.location,
        [
          { name: "request", value: "", },
          { name: "message_type", value: "rpc", },
          { name: "request_message_id", value: "<missing>", },
          { name: "reason", value: "missing", },
        ],
      )
  }
  let children = element.element_children()
  if children.length() == 0 {
    raise netconf_error(
      NetconfOperationIncomplete,
      "rpc 缺少操作负载",
      element.location,
      [{ name: "operation", value: "<missing>", }],
    )
  }
  let operation = @operation.parse_operation(children[0])
  let extensions : Array[@xml.XmlElement] = []
  for index in 1..<children.length() {
    extensions.push(children[index])
  }
  {
    message_id,
    operation,
    extensions,
    extension_attributes: message_extension_attributes(element),
  }
}

///|
fn required_error_text(
  element : @xml.XmlElement,
  local_name : String,
  error_index : Int32,
) -> String raise @diagnostic.MoonconfError {
  match optional_nc_text(element, local_name) {
    Some(value) if value.length() > 0 => value
    _ =>
      raise netconf_error(
        RpcErrorIncomplete,
        "rpc-error 缺少必需字段",
        element.location,
        [
          { name: "error_index", value: error_index.to_string(), },
          { name: "missing_field", value: local_name, },
        ],
      )
  }
}

///|
fn parse_error_type(
  value : String,
  error_index : Int32,
) -> ErrorType raise @diagnostic.MoonconfError {
  match value {
    "transport" => Transport
    "rpc" => Rpc
    "protocol" => Protocol
    "application" => Application
    _ =>
      raise netconf_error(
        RpcErrorEnumInvalid,
        "rpc-error 的 error-type 非法",
        None,
        [
          { name: "error_index", value: error_index.to_string(), },
          { name: "field", value: "error-type", },
          { name: "value", value, },
        ],
      )
  }
}

///|
fn parse_error_severity(
  value : String,
  error_index : Int32,
) -> ErrorSeverity raise @diagnostic.MoonconfError {
  match value {
    "error" => Error
    "warning" => Warning
    _ =>
      raise netconf_error(
        RpcErrorEnumInvalid,
        "rpc-error 的 error-severity 非法",
        None,
        [
          { name: "error_index", value: error_index.to_string(), },
          { name: "field", value: "error-severity", },
          { name: "value", value, },
        ],
      )
  }
}

///|
fn parse_error_message(element : @xml.XmlElement) -> ErrorMessage {
  let language = match element.attribute("lang") {
    Some(attribute) => Some(attribute.value)
    None => None
  }
  { text: element.text_content(), language, }
}

///|
fn parse_rpc_error(
  element : @xml.XmlElement,
  error_index : Int32,
) -> RpcError raise @diagnostic.MoonconfError {
  let error_type = parse_error_type(
    required_error_text(element, "error-type", error_index),
    error_index,
  )
  let error_tag = required_error_text(element, "error-tag", error_index)
  let severity = parse_error_severity(
    required_error_text(element, "error-severity", error_index),
    error_index,
  )
  {
    error_type,
    error_tag,
    severity,
    app_tag: optional_nc_text(element, "error-app-tag"),
    path: optional_nc_text(element, "error-path"),
    message: match nc_child(element, "error-message") {
      Some(message) => Some(parse_error_message(message))
      None => None
    },
    info: nc_child(element, "error-info"),
  }
}

///|
fn parse_rpc_reply(
  element : @xml.XmlElement,
  limits : @profile.ProcessingLimits,
) -> RpcReply raise @diagnostic.MoonconfError {
  let data : Array[@xml.XmlElement] = []
  let mut data_present = false
  let errors : Array[RpcError] = []
  let extensions : Array[@xml.XmlElement] = []
  for child in element.element_children() {
    if child.name.namespace_uri == @operation.NETCONF_BASE_NAMESPACE &&
      child.name.local_name == "data" {
      data_present = true
      for item in child.element_children() {
        data.push(item)
      }
    } else if child.name.namespace_uri == @operation.NETCONF_BASE_NAMESPACE &&
      child.name.local_name == "rpc-error" {
      if errors.length() >= limits.max_errors {
        raise @diagnostic.MoonconfError::from_diagnostic(
          @diagnostic.input_limit_diagnostic(
            "rpc_errors",
            errors.length() + 1,
            limits.max_errors,
          ),
        )
      }
      errors.push(parse_rpc_error(child, errors.length()))
    } else {
      extensions.push(child)
    }
  }
  {
    message_id: message_id_attribute(element),
    data,
    data_present,
    errors,
    extensions,
    extension_attributes: message_extension_attributes(element),
  }
}

///|
fn parse_message_element(
  element : @xml.XmlElement,
  limits : @profile.ProcessingLimits,
) -> NetconfMessage raise @diagnostic.MoonconfError {
  require_namespace(element)
  match element.name.local_name {
    "hello" => Hello(parse_hello(element))
    "rpc" => Rpc(parse_rpc(element))
    "rpc-reply" => RpcReply(parse_rpc_reply(element, limits))
    _ =>
      raise netconf_error(
        NetconfOperationUnsupported,
        "NETCONF 消息根元素不属于 hello/rpc/rpc-reply",
        element.location,
        [{ name: "element", value: element.name.local_name, }],
      )
  }
}

///|
fn with_frame_context(
  error : @diagnostic.MoonconfError,
  frame_index : Int32,
) -> @diagnostic.MoonconfError {
  let diagnostic = error.diagnostic()
  diagnostic.context.push({
    name: "frame_index",
    value: frame_index.to_string(),
  })
  @diagnostic.MoonconfError::from_diagnostic(diagnostic)
}

///|
fn whitespace_only(text : String) -> Bool {
  for ch in text {
    match ch {
      ' ' | '\t' | '\r' | '\n' => ()
      _ => return false
    }
  }
  true
}

///|
fn looks_chunked(text : String) -> Bool {
  text.trim().has_prefix("#") || text.contains("\n##\n")
}

///|
pub fn decode_frames(
  source : NetconfSource,
  limits : @profile.ProcessingLimits,
) -> Array[NetconfMessage] raise @diagnostic.MoonconfError {
  if source.text.length() > limits.max_text_chars {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(
        "text_chars",
        source.text.length(),
        limits.max_text_chars,
      ),
    )
  }
  let messages : Array[NetconfMessage] = []
  let mut remaining = source.text
  let mut offset = 0
  while !whitespace_only(remaining) {
    match remaining.split_once(CLASSIC_DELIMITER) {
      Some((xml, rest)) => {
        if messages.length() >= limits.max_frames {
          raise @diagnostic.MoonconfError::from_diagnostic(
            @diagnostic.input_limit_diagnostic(
              "frames",
              messages.length() + 1,
              limits.max_frames,
            ),
          )
        }
        let frame_index = messages.length()
        let outcome = Ok(
          parse_message_element(
            @xml.parse_xml(
              {
                name: source.name + "#frame-" + frame_index.to_string(),
                text: xml.to_owned(),
              },
              limits,
            ).root,
            limits,
          ),
        ) catch {
          error => Err(error)
        }
        match outcome {
          Ok(message) => messages.push(message)
          Err(error) => raise with_frame_context(error, frame_index)
        }
        offset += xml.length() + CLASSIC_DELIMITER.length()
        remaining = rest.to_owned()
      }
      None => {
        let code : @diagnostic.ErrorCode = if looks_chunked(remaining) {
          NetconfFramingUnsupported
        } else {
          NetconfFrameTruncated
        }
        raise netconf_error(
          code,
          "NETCONF 输入未形成完整的经典帧",
          None,
          [
            { name: "frame_index", value: messages.length().to_string(), },
            { name: "offset", value: offset.to_string(), },
            { name: "received_chars", value: source.text.length().to_string(), },
            { name: "reason", value: "missing_classic_delimiter", },
          ],
        )
      }
    }
  }
  messages
}

///|
pub fn decode_frame(
  source : NetconfSource,
  limits : @profile.ProcessingLimits,
) -> NetconfMessage raise @diagnostic.MoonconfError {
  let messages = decode_frames(source, limits)
  if messages.length() != 1 {
    raise netconf_error(
      NetconfFrameTruncated,
      "decode_frame 要求恰好一个完整经典帧",
      None,
      [{ name: "frame_count", value: messages.length().to_string(), }],
    )
  }
  messages[0]
}

///|
pub fn make_rpc(
  message_id : String,
  operation : @operation.Operation,
) -> Rpc raise @diagnostic.MoonconfError {
  if message_id.length() == 0 {
    raise netconf_error(
      NetconfMessageIdError,
      "构造 rpc 时 message-id 不能为空",
      None,
      [{ name: "request", value: message_id, }],
    )
  }
  { message_id, operation, extensions: [], extension_attributes: [], }
}

///|
pub fn associate_reply(
  request : Rpc,
  reply : RpcReply,
) -> RpcExchange raise @diagnostic.MoonconfError {
  if reply.message_id != Some(request.message_id) {
    raise netconf_error(
      NetconfMessageIdError,
      "rpc-reply 与请求的 message-id 不一致或缺失",
      None,
      [
        { name: "request", value: request.message_id, },
        { name: "request_message_id", value: request.message_id, },
        {
          name: "reply_message_id",
          value: match reply.message_id {
            Some(value) => value
            None => "<missing>"
          },
        },
        { name: "reason", value: "mismatch", },
        {
          name: "reply",
          value: match reply.message_id {
            Some(value) => value
            None => "<missing>"
          },
        },
      ],
    )
  }
  { request, reply, }
}

///|
fn text_element(local_name : String, text : String) -> @xml.XmlElement {
  nc_element(local_name, [@xml.XmlContent::Text(text)])
}

///|
fn default_namespace_attribute() -> @xml.XmlAttribute {
  {
    name: @xml.XmlName::make("", "xmlns"),
    value: @operation.NETCONF_BASE_NAMESPACE,
  }
}

///|
fn error_type_text(value : ErrorType) -> String {
  match value {
    Transport => "transport"
    Rpc => "rpc"
    Protocol => "protocol"
    Application => "application"
  }
}

///|
fn severity_text(value : ErrorSeverity) -> String {
  match value {
    Error => "error"
    Warning => "warning"
  }
}

///|
fn append_optional_text(
  content : Array[@xml.XmlContent],
  local_name : String,
  value : String?,
) -> Unit {
  match value {
    Some(text) =>
      content.push(@xml.XmlContent::Element(text_element(local_name, text)))
    None => ()
  }
}

///|
fn rpc_error_xml(error : RpcError) -> @xml.XmlElement {
  let content : Array[@xml.XmlContent] = [
    @xml.XmlContent::Element(
      text_element("error-type", error_type_text(error.error_type)),
    ),
    @xml.XmlContent::Element(text_element("error-tag", error.error_tag)),
    @xml.XmlContent::Element(
      text_element("error-severity", severity_text(error.severity)),
    ),
  ]
  append_optional_text(content, "error-app-tag", error.app_tag)
  append_optional_text(content, "error-path", error.path)
  match error.message {
    Some(message) => {
      let element = text_element("error-message", message.text)
      match message.language {
        Some(language) =>
          element.attributes.push({
            name: @xml.XmlName::make(
              "http://www.w3.org/XML/1998/namespace",
              "lang",
              prefix=Some("xml"),
            ),
            value: language,
          })
        None => ()
      }
      content.push(@xml.XmlContent::Element(element))
    }
    None => ()
  }
  match error.info {
    Some(info) => content.push(@xml.XmlContent::Element(info))
    None => ()
  }
  nc_element("rpc-error", content)
}

///|
fn message_element(
  message : NetconfMessage,
) -> @xml.XmlElement raise @diagnostic.MoonconfError {
  match message {
    Hello(hello) => {
      if hello.capabilities.length() == 0 {
        raise netconf_error(
          NetconfCapabilityError,
          "不能编码空 capability 的 hello",
          None,
          [{ name: "declared_count", value: "0", }],
        )
      }
      let capability_content : Array[@xml.XmlContent] = []
      for capability in hello.capabilities {
        if capability.length() == 0 {
          raise netconf_error(
            NetconfCapabilityError,
            "capability 不能为空",
            None,
            [{ name: "path", value: "/hello/capabilities", }],
          )
        }
        capability_content.push(
          @xml.XmlContent::Element(text_element("capability", capability)),
        )
      }
      let content : Array[@xml.XmlContent] = [
        @xml.XmlContent::Element(nc_element("capabilities", capability_content)),
      ]
      append_optional_text(content, "session-id", hello.session_id)
      nc_element("hello", content)
    }
    Rpc(rpc) => {
      if rpc.message_id.length() == 0 {
        raise netconf_error(
          NetconfMessageIdError,
          "rpc message-id 不能为空",
          None,
          [
            { name: "request", value: "", },
            { name: "message_type", value: "rpc", },
            { name: "request_message_id", value: "<missing>", },
            { name: "reason", value: "missing", },
          ],
        )
      }
      let content : Array[@xml.XmlContent] = [
        @xml.XmlContent::Element(@operation.operation_to_xml(rpc.operation)),
      ]
      for extension in rpc.extensions {
        content.push(@xml.XmlContent::Element(extension))
      }
      let element = nc_element("rpc", content)
      element.attributes.push({
        name: @xml.XmlName::make("", "message-id"),
        value: rpc.message_id,
      })
      for attribute in rpc.extension_attributes {
        element.attributes.push(attribute)
      }
      element
    }
    RpcReply(reply) => {
      let content : Array[@xml.XmlContent] = []
      if reply.data_present {
        let data_content : Array[@xml.XmlContent] = []
        for item in reply.data {
          data_content.push(@xml.XmlContent::Element(item))
        }
        content.push(@xml.XmlContent::Element(nc_element("data", data_content)))
      }
      for error in reply.errors {
        if error.error_tag.length() == 0 {
          raise netconf_error(
            RpcErrorIncomplete,
            "不能编码空 error-tag",
            None,
            [{ name: "missing_field", value: "error-tag", }],
          )
        }
        content.push(@xml.XmlContent::Element(rpc_error_xml(error)))
      }
      for extension in reply.extensions {
        content.push(@xml.XmlContent::Element(extension))
      }
      let element = nc_element("rpc-reply", content)
      match reply.message_id {
        Some(message_id) =>
          element.attributes.push({
            name: @xml.XmlName::make("", "message-id"),
            value: message_id,
          })
        None => ()
      }
      for attribute in reply.extension_attributes {
        element.attributes.push(attribute)
      }
      element
    }
  }
}

///|
pub fn encode_message(
  message : NetconfMessage,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  let element = message_element(message)
  element.attributes.push(default_namespace_attribute())
  @xml.encode_element(@operation.ensure_namespaces(element, []), limits)
}

///|
pub fn encode_frame(
  message : NetconfMessage,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  let text = encode_message(message, limits) + "\n" + CLASSIC_DELIMITER
  if text.length() > limits.max_output_chars {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(
        "output_chars",
        text.length(),
        limits.max_output_chars,
      ),
    )
  }
  text
}

///|
fn xml_list_semantic_eq(
  left : Array[@xml.XmlElement],
  right : Array[@xml.XmlElement],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for index in 0..<left.length() {
    if !@operation.xml_semantic_equal(left[index], right[index]) {
      return false
    }
  }
  true
}

///|
fn optional_xml_semantic_eq(
  left : @xml.XmlElement?,
  right : @xml.XmlElement?,
) -> Bool {
  match (left, right) {
    (Some(a), Some(b)) => @operation.xml_semantic_equal(a, b)
    (None, None) => true
    _ => false
  }
}

///|
fn rpc_error_semantic_eq(left : RpcError, right : RpcError) -> Bool {
  left.error_type == right.error_type &&
  left.error_tag == right.error_tag &&
  left.severity == right.severity &&
  left.app_tag == right.app_tag &&
  left.path == right.path &&
  left.message == right.message &&
  optional_xml_semantic_eq(left.info, right.info)
}

///|
fn xml_attribute_list_semantic_eq(
  left : Array[@xml.XmlAttribute],
  right : Array[@xml.XmlAttribute],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for index in 0..<left.length() {
    let a = left[index]
    let b = right[index]
    if a.name.namespace_uri != b.name.namespace_uri ||
      a.name.local_name != b.name.local_name ||
      a.value != b.value {
      return false
    }
  }
  true
}

///|
fn rpc_reply_semantic_eq(left : RpcReply, right : RpcReply) -> Bool {
  if left.message_id != right.message_id ||
    left.data_present != right.data_present ||
    !xml_list_semantic_eq(left.data, right.data) ||
    !xml_list_semantic_eq(left.extensions, right.extensions) ||
    !xml_attribute_list_semantic_eq(
      left.extension_attributes,
      right.extension_attributes,
    ) ||
    left.errors.length() != right.errors.length() {
    return false
  }
  for index in 0..<left.errors.length() {
    if !rpc_error_semantic_eq(left.errors[index], right.errors[index]) {
      return false
    }
  }
  true
}

///|
pub fn NetconfMessage::semantic_eq(
  self : NetconfMessage,
  other : NetconfMessage,
) -> Bool {
  match (self, other) {
    (Hello(left), Hello(right)) => left == right
    (Rpc(left), Rpc(right)) =>
      left.message_id == right.message_id &&
      left.operation.semantic_eq(right.operation) &&
      xml_list_semantic_eq(left.extensions, right.extensions) &&
      xml_attribute_list_semantic_eq(
        left.extension_attributes,
        right.extension_attributes,
      )
    (RpcReply(left), RpcReply(right)) => rpc_reply_semantic_eq(left, right)
    _ => false
  }
}
