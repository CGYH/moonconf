///|
priv struct Execution {
  status : CaseStatus
  projection : CaseProjection
  protocol_errors : Array[@netconf.RpcError]
}

///|
fn acceptance_diagnostic(
  code : @diagnostic.ErrorCode,
  case_id : String,
  message : String,
) -> @diagnostic.Diagnostic {
  @diagnostic.Diagnostic::make(code, message, context=[
    { name: "fixture_id", value: case_id, },
  ])
}

///|
fn mismatch_diagnostic(
  case_id : String,
  differences : Array[SemanticDifference],
) -> @diagnostic.Diagnostic {
  let path = if differences.length() == 0 { "/" } else { differences[0].path }
  @diagnostic.Diagnostic::make(
    FixtureMismatch,
    "fixture 实际语义与审核预期不一致",
    context=[
      { name: "fixture_id", value: case_id, },
      { name: "difference_path", value: path, },
    ],
  )
}

///|
fn string_list(values : Array[String]) -> SemanticValue {
  let result : Array[SemanticValue] = []
  for value in values {
    result.push(Text(value))
  }
  List(result)
}

///|
fn first_hello(messages : Array[@netconf.NetconfMessage]) -> @netconf.Hello? {
  for message in messages {
    match message {
      Hello(hello) => return Some(hello)
      _ => ()
    }
  }
  None
}

///|
fn first_rpc(messages : Array[@netconf.NetconfMessage]) -> @netconf.Rpc? {
  for message in messages {
    match message {
      Rpc(rpc) => return Some(rpc)
      _ => ()
    }
  }
  None
}

///|
fn first_reply(messages : Array[@netconf.NetconfMessage]) -> @netconf.RpcReply? {
  for message in messages {
    match message {
      RpcReply(reply) => return Some(reply)
      _ => ()
    }
  }
  None
}

///|
fn all_protocol_errors(
  messages : Array[@netconf.NetconfMessage],
) -> Array[@netconf.RpcError] {
  let errors : Array[@netconf.RpcError] = []
  for message in messages {
    match message {
      RpcReply(reply) =>
        for error in reply.errors {
          errors.push(error)
        }
      _ => ()
    }
  }
  errors
}

///|
fn message_type(message : @netconf.NetconfMessage) -> String {
  match message {
    Hello(_) => "hello"
    Rpc(_) => "rpc"
    RpcReply(_) => "rpc-reply"
  }
}

///|
fn error_type_name(value : @netconf.ErrorType) -> String {
  match value {
    Transport => "transport"
    Rpc => "rpc"
    Protocol => "protocol"
    Application => "application"
  }
}

///|
fn error_severity_name(value : @netconf.ErrorSeverity) -> String {
  match value {
    Error => "error"
    Warning => "warning"
  }
}

///|
fn optional_text(value : String?) -> SemanticValue {
  match value {
    Some(text) => Text(text)
    None => Null
  }
}

///|
fn operation_projection(
  path : String,
  operation : @operation.Operation,
) -> SemanticValue? raise @diagnostic.MoonconfError {
  match operation {
    Get(get) =>
      match path {
        "/filter_present" => Some(Boolean(get.filter is Some(_)))
        "/filter_root" =>
          match get.filter {
            Some(filter) => Some(Text(filter.name.local_name))
            None => Some(Null)
          }
        "/filter_type" =>
          match get.filter {
            Some(filter) =>
              match filter.attribute("type") {
                Some(value) => Some(Text(value.value))
                None => Some(Null)
              }
            None => Some(Null)
          }
        _ => None
      }
    GetConfig(get) =>
      match path {
        "/source" => Some(Text(get.source.name()))
        "/filter_present" => Some(Boolean(get.filter is Some(_)))
        "/filter_root" =>
          match get.filter {
            Some(filter) => Some(Text(filter.name.local_name))
            None => Some(Null)
          }
        "/filter_type" =>
          match get.filter {
            Some(filter) =>
              match filter.attribute("type") {
                Some(value) => Some(Text(value.value))
                None => Some(Null)
              }
            None => Some(Null)
          }
        _ => None
      }
    EditConfig(edit) =>
      match path {
        "/target" => Some(Text(edit.target.name()))
        "/default_operation" => Some(optional_text(edit.default_operation))
        "/error_option" => Some(optional_text(edit.error_option))
        "/test_option" => Some(optional_text(edit.test_option))
        "/edit_operation" => Some(Text(edit.root_operation().as_string()))
        "/config_root" => Some(Text(edit.config.name.local_name))
        _ => None
      }
    CopyConfig(copy) =>
      match path {
        "/source" => Some(Text(copy.source.name()))
        "/target" => Some(Text(copy.target.name()))
        _ => None
      }
    DeleteConfig(delete) =>
      if path == "/target" {
        Some(Text(delete.target.name()))
      } else {
        None
      }
    Lock(lock) =>
      if path == "/target" {
        Some(Text(lock.target.name()))
      } else {
        None
      }
    Unlock(unlock) =>
      if path == "/target" {
        Some(Text(unlock.target.name()))
      } else {
        None
      }
    CloseSession(_) => None
  }
}

///|
fn indexed_error_projection(
  path : String,
  errors : Array[@netconf.RpcError],
) -> SemanticValue? {
  for index in 0..<errors.length() {
    let prefix = "/errors/" + index.to_string() + "/"
    if !path.has_prefix(prefix) {
      continue
    }
    let error = errors[index]
    let suffix_start = prefix.length()
    let suffix = path
      .exact_view(start=suffix_start, end=path.length())
      .to_owned()
    match suffix {
      "error_type" => return Some(Text(error_type_name(error.error_type)))
      "error_tag" => return Some(Text(error.error_tag))
      "error_severity" => return Some(Text(error_severity_name(error.severity)))
      "error_app_tag" => return Some(optional_text(error.app_tag))
      "error_path" => return Some(optional_text(error.path))
      "error_message/text" =>
        return match error.message {
          Some(message) => Some(Text(message.text))
          None => Some(Null)
        }
      "error_message/language" =>
        return match error.message {
          Some(message) => Some(optional_text(message.language))
          None => Some(Null)
        }
      "error_info/root" =>
        return match error.info {
          Some(info) =>
            match info.element_children().get(0) {
              Some(root) => Some(Text(root.name.local_name))
              None => Some(Text(info.name.local_name))
            }
          None => Some(Null)
        }
      "error_info/namespace_uri" =>
        return match error.info {
          Some(info) =>
            match info.element_children().get(0) {
              Some(root) => Some(Text(root.name.namespace_uri))
              None => Some(Text(info.name.namespace_uri))
            }
          None => Some(Null)
        }
      "error_info/text" =>
        return match error.info {
          Some(info) =>
            match info.element_children().get(0) {
              Some(root) => Some(Text(root.text_content()))
              None => Some(Text(info.text_content()))
            }
          None => Some(Null)
        }
      "error_info/field" =>
        return match error.info {
          Some(info) =>
            match info.element_children().get(0) {
              Some(root) =>
                match root.element_children().get(0) {
                  Some(field) => Some(Text(field.text_content()))
                  None => Some(Null)
                }
              None => Some(Null)
            }
          None => Some(Null)
        }
      "error_info/attributes/code" =>
        return match error.info {
          Some(info) =>
            match info.element_children().get(0) {
              Some(root) =>
                match root.attribute("code") {
                  Some(attribute) => Some(Text(attribute.value))
                  None => Some(Null)
                }
              None => Some(Null)
            }
          None => Some(Null)
        }
      _ => ()
    }
  }
  None
}

///|
fn collect_xml_named(
  element : @xml.XmlElement,
  name : String,
  result : Array[@xml.XmlElement],
) -> Unit {
  if element.name.local_name == name {
    result.push(element)
  }
  for child in element.element_children() {
    collect_xml_named(child, name, result)
  }
}

///|
fn selected_user_names(
  messages : Array[@netconf.NetconfMessage],
) -> Array[String] {
  let users : Array[@xml.XmlElement] = []
  for message in messages {
    match message {
      RpcReply(reply) =>
        for root in reply.data {
          collect_xml_named(root, "user", users)
        }
      _ => ()
    }
  }
  let names : Array[String] = []
  for user in users {
    for child in user.element_children() {
      if child.name.local_name == "name" {
        names.push(child.text_content())
      }
    }
  }
  names
}

///|
fn netconf_projection(
  path : String,
  messages : Array[@netconf.NetconfMessage],
  errors : Array[@netconf.RpcError],
  round_trip : Bool,
) -> SemanticValue? raise @diagnostic.MoonconfError {
  if path == "/selected_users" {
    return Some(string_list(selected_user_names(messages)))
  }
  match enhanced_netconf_projection(path, messages, errors, round_trip) {
    Some(value) => return Some(value)
    None => ()
  }
  match path {
    "/message_types" => {
      let values : Array[String] = []
      for message in messages {
        values.push(message_type(message))
      }
      return Some(string_list(values))
    }
    "/frame_count" => return Some(Number(messages.length().to_string()))
    "/capabilities" =>
      return match first_hello(messages) {
        Some(hello) => Some(string_list(hello.capabilities))
        None => None
      }
    "/session_id" =>
      return match first_hello(messages) {
        Some(hello) => Some(optional_text(hello.session_id))
        None => None
      }
    "/common_capabilities" =>
      if messages.length() >= 2 {
        match (messages[0], messages[1]) {
          (Hello(left), Hello(right)) =>
            return Some(string_list(@netconf.common_capabilities(left, right)))
          _ => ()
        }
      }
    "/order_independent" =>
      if messages.length() >= 2 {
        match (messages[0], messages[1]) {
          (Hello(left), Hello(right)) =>
            return Some(
              Boolean(
                @netconf.common_capabilities(left, right) ==
                @netconf.common_capabilities(right, left),
              ),
            )
          _ => ()
        }
      }
    "/operation" =>
      return match first_rpc(messages) {
        Some(rpc) => Some(Text(rpc.operation.name()))
        None => None
      }
    "/message_id" =>
      return match first_rpc(messages) {
        Some(rpc) => Some(Text(rpc.message_id))
        None =>
          match first_reply(messages) {
            Some(reply) => Some(optional_text(reply.message_id))
            None => None
          }
      }
    "/message_ids" => {
      let values : Array[String] = []
      for message in messages {
        match message {
          Rpc(rpc) => values.push(rpc.message_id)
          RpcReply(reply) =>
            values.push(
              match reply.message_id {
                Some(value) => value
                None => "<missing>"
              },
            )
          Hello(_) => ()
        }
      }
      return Some(string_list(values))
    }
    "/error_count" => return Some(Number(errors.length().to_string()))
    "/error_tags" => {
      let values : Array[String] = []
      for error in errors {
        values.push(error.error_tag)
      }
      return Some(string_list(values))
    }
    "/error_types" => {
      let values : Array[String] = []
      for error in errors {
        values.push(error_type_name(error.error_type))
      }
      return Some(string_list(values))
    }
    "/error_severities" => {
      let values : Array[String] = []
      for error in errors {
        values.push(error_severity_name(error.severity))
      }
      return Some(string_list(values))
    }
    "/data_empty" =>
      return match first_reply(messages) {
        Some(reply) =>
          Some(Boolean(reply.data_present && reply.data.length() == 0))
        None => None
      }
    "/data_root" =>
      return match first_reply(messages) {
        Some(reply) =>
          if reply.data.length() == 0 {
            Some(Null)
          } else {
            Some(Text(reply.data[0].name.local_name))
          }
        None => None
      }
    "/round_trip" => return Some(Boolean(round_trip))
    "/device_executed"
    | "/network_access"
    | "/file_access"
    | "/xpath_evaluation"
    | "/capability_execution" => return Some(Boolean(false))
    _ => ()
  }
  match indexed_error_projection(path, errors) {
    Some(value) => return Some(value)
    None => ()
  }
  match first_rpc(messages) {
    Some(rpc) => operation_projection(path, rpc.operation)
    None => None
  }
}

///|
fn statement_argument(
  statement : @yang.YangStatement,
  keyword : String,
) -> String? {
  if statement.keyword == keyword {
    return statement.argument
  }
  for child in statement.children {
    match statement_argument(child, keyword) {
      Some(value) => return Some(value)
      None => ()
    }
  }
  None
}

///|
fn yang_projection(
  path : String,
  documents : Array[@yang.YangDocument],
  schema : @yang.YangSchema,
  round_trip : Bool,
) -> SemanticValue? {
  match enhanced_yang_projection(path, documents, schema) {
    Some(value) => return Some(value)
    None => ()
  }
  match path {
    "/document_kinds" => {
      let values : Array[String] = []
      for document in documents {
        values.push(
          match document.kind {
            Module => "module"
            Submodule => "submodule"
          },
        )
      }
      Some(string_list(values))
    }
    "/submodule_namespace" => {
      for document in documents {
        if document.kind is Submodule {
          return Some(Text(document.namespace_uri))
        }
      }
      Some(Null)
    }
    "/revisions" => {
      let values : Array[String] = []
      for revision in schema.primary.revisions() {
        values.push(revision.value)
      }
      Some(string_list(values))
    }
    "/references" => {
      let values : Array[String] = []
      for reference in schema.references {
        values.push(reference.target)
      }
      Some(string_list(values))
    }
    "/typedef" | "/grouping" | "/uses" => {
      let keyword = path.exact_view(start=1, end=path.length()).to_owned()
      match statement_argument(schema.primary.root, keyword) {
        Some(value) => Some(Text(value))
        None => Some(Null)
      }
    }
    "/round_trip" => Some(Boolean(round_trip))
    _ => None
  }
}

///|
fn xml_projection(
  path : String,
  root : @xml.XmlElement,
  round_trip : Bool,
) -> SemanticValue? {
  match enhanced_xml_projection(path, root) {
    Some(value) => return Some(value)
    None => ()
  }
  match path {
    "/root" | "/root_name" => Some(Text(root.name.local_name))
    "/namespace_uri" => Some(Text(root.name.namespace_uri))
    "/round_trip" | "/semantic_comparison" => Some(Boolean(round_trip))
    _ => None
  }
}

///|
fn yangxml_projection(
  path : String,
  instance : @yangxml.DataInstance,
  round_trip : Bool,
) -> SemanticValue? {
  match enhanced_yangxml_projection(path, instance, round_trip) {
    Some(value) => return Some(value)
    None => ()
  }
  match path {
    "/root" | "/root_name" =>
      if instance.roots.length() == 0 {
        Some(Null)
      } else {
        Some(Text(instance.roots[0].name().local_name))
      }
    "/namespace_uri" =>
      if instance.roots.length() == 0 {
        Some(Null)
      } else {
        Some(Text(instance.roots[0].name().namespace_uri))
      }
    "/round_trip" | "/semantic_comparison" => Some(Boolean(round_trip))
    "/fragment_roots" => {
      let values : Array[String] = []
      for root in instance.roots {
        values.push(root.name().local_name)
      }
      Some(string_list(values))
    }
    _ => None
  }
}

///|
fn project_fields(
  input : CaseInput,
  fields : Array[SemanticField],
  documents : Array[@yang.YangDocument],
  schema : @yang.YangSchema?,
  instance : @yangxml.DataInstance?,
  xml_root : @xml.XmlElement?,
  messages : Array[@netconf.NetconfMessage],
  errors : Array[@netconf.RpcError],
  round_trip : Bool,
) -> CaseProjection raise @diagnostic.MoonconfError {
  let projected : Array[SemanticField] = []
  for field in fields {
    let value = match input {
      Yang(_) =>
        yang_projection(field.path, documents, schema.unwrap(), round_trip)
      Xml(_) | XmlFragments(_, _, _) =>
        yangxml_projection(field.path, instance.unwrap(), round_trip)
      XmlOnly(_) => xml_projection(field.path, xml_root.unwrap(), round_trip)
      Netconf(_) | NetconfXml(_) =>
        netconf_projection(field.path, messages, errors, round_trip)
      NetconfFilter(_) =>
        enhanced_filter_projection(field.path, xml_root.unwrap(), round_trip)
      NoInput => None
    }
    match value {
      Some(value) => projected.push({ path: field.path, value, })
      None => ()
    }
  }
  { fields: projected, }
}

///|
fn execute_case(
  input : CaseInput,
  limits : @profile.ProcessingLimits,
  fields : Array[SemanticField],
) -> Execution raise @diagnostic.MoonconfError {
  match input {
    Netconf(source) | NetconfXml(source) => {
      let messages = match input {
        Netconf(_) => @netconf.decode_frames(source, limits)
        NetconfXml(_) =>
          [
            @netconf.decode_frame(
              {
                name: source.name,
                text: source.text + "\n" + @netconf.CLASSIC_DELIMITER,
              },
              limits,
            ),
          ]
        _ =>
          raise @diagnostic.MoonconfError::from_diagnostic(
            acceptance_diagnostic(
              FixtureEvidenceIncomplete,
              source.name,
              "NETCONF 输入装载类型无效",
            ),
          )
      }
      match (first_rpc(messages), first_reply(messages)) {
        (Some(request), Some(reply)) =>
          @netconf.associate_reply(request, reply) |> ignore
        _ => ()
      }
      for message in messages {
        let encoded = @netconf.encode_frame(message, limits)
        let reparsed = @netconf.decode_frame(
          { name: source.name + ".roundtrip", text: encoded, },
          limits,
        )
        if !message.semantic_eq(reparsed) ||
          @netconf.encode_frame(reparsed, limits) != encoded {
          raise @diagnostic.MoonconfError::from_diagnostic(
            acceptance_diagnostic(
              FixtureMismatch,
              source.name,
              "NETCONF 编解码往返未保留语义或确定性",
            ),
          )
        }
      }
      let errors = all_protocol_errors(messages)
      {
        status: if errors.length() == 0 {
          Success
        } else {
          ProtocolError
        },
        projection: project_fields(
          input,
          fields,
          [],
          None,
          None,
          None,
          messages,
          errors,
          true,
        ),
        protocol_errors: errors,
      }
    }
    Yang(sources) => {
      let documents : Array[@yang.YangDocument] = []
      for source in sources {
        documents.push(@yang.parse_yang(source, limits))
      }
      let schema = @yang.build_schema(sources, limits)
      let round_trip = @yang.build_schema(sources, limits) == schema
      {
        status: Success,
        projection: project_fields(
          input,
          fields,
          documents,
          Some(schema),
          None,
          None,
          [],
          [],
          round_trip,
        ),
        protocol_errors: [],
      }
    }
    Xml(schema, source) => {
      let instance = @yangxml.parse_instance(schema, source, limits)
      let encoded = @yangxml.encode_instance(instance, limits)
      let reparsed = @yangxml.parse_instance(
        schema,
        { name: source.name + ".roundtrip", text: encoded, },
        limits,
      )
      let round_trip = instance.semantic_eq(reparsed) &&
        @yangxml.encode_instance(reparsed, limits) == encoded
      if !round_trip {
        raise @diagnostic.MoonconfError::from_diagnostic(
          acceptance_diagnostic(
            FixtureMismatch,
            source.name,
            "YANG/XML 编解码往返未保留实例语义",
          ),
        )
      }
      {
        status: Success,
        projection: project_fields(
          input,
          fields,
          [],
          Some(schema),
          Some(instance),
          None,
          [],
          [],
          true,
        ),
        protocol_errors: [],
      }
    }
    XmlFragments(schema, original, sources) => {
      let roots : Array[@yangxml.DataNode] = []
      for part in sources {
        let parsed = @yangxml.parse_instance(schema, part, limits)
        let encoded = @yangxml.encode_instance(parsed, limits)
        let reparsed = @yangxml.parse_instance(
          schema,
          { name: part.name + ".roundtrip", text: encoded, },
          limits,
        )
        if !parsed.semantic_eq(reparsed) ||
          @yangxml.encode_instance(reparsed, limits) != encoded {
          raise @diagnostic.MoonconfError::from_diagnostic(
            acceptance_diagnostic(
              FixtureMismatch,
              original.name,
              "多根 YANG/XML 片段往返未保留实例语义",
            ),
          )
        }
        for root in parsed.roots {
          roots.push(root)
        }
      }
      let instance = @yangxml.create_instance(schema, roots)
      {
        status: Success,
        projection: project_fields(
          input,
          fields,
          [],
          Some(schema),
          Some(instance),
          None,
          [],
          [],
          true,
        ),
        protocol_errors: [],
      }
    }
    XmlOnly(source) => {
      let document = @xml.parse_xml(source, limits)
      let encoded = @xml.encode_document(document, limits)
      let reparsed = @xml.parse_xml(
        { name: source.name + ".roundtrip", text: encoded, },
        limits,
      )
      let round_trip = @operation.xml_semantic_equal(
          document.root,
          reparsed.root,
        ) &&
        @xml.encode_document(reparsed, limits) == encoded
      if !round_trip {
        raise @diagnostic.MoonconfError::from_diagnostic(
          acceptance_diagnostic(
            FixtureMismatch,
            source.name,
            "XML 编解码往返未保留语义",
          ),
        )
      }
      {
        status: Success,
        projection: project_fields(
          input,
          fields,
          [],
          None,
          None,
          Some(document.root),
          [],
          [],
          true,
        ),
        protocol_errors: [],
      }
    }
    NetconfFilter(source) => {
      let document = @xml.parse_xml(source, limits)
      if document.root.name.local_name != "filter" {
        raise @diagnostic.MoonconfError::from_diagnostic(
          acceptance_diagnostic(
            FixtureEvidenceIncomplete,
            source.name,
            "NetconfFilter 输入必须以 filter 为根元素",
          ),
        )
      }
      let encoded = @xml.encode_element(
        @operation.ensure_namespaces(document.root, []),
        limits,
      )
      let reparsed = @xml.parse_xml(
        { name: source.name + ".roundtrip", text: encoded, },
        limits,
      )
      let round_trip = @operation.xml_semantic_equal(
          document.root,
          reparsed.root,
        ) &&
        @xml.encode_element(
          @operation.ensure_namespaces(reparsed.root, []),
          limits,
        ) ==
        encoded
      if !round_trip {
        raise @diagnostic.MoonconfError::from_diagnostic(
          acceptance_diagnostic(
            FixtureMismatch,
            source.name,
            "filter 编解码往返未保留语义",
          ),
        )
      }
      {
        status: Success,
        projection: project_fields(
          input,
          fields,
          [],
          None,
          None,
          Some(document.root),
          [],
          [],
          true,
        ),
        protocol_errors: [],
      }
    }
    NoInput =>
      raise @diagnostic.MoonconfError::from_diagnostic(
        acceptance_diagnostic(
          FixtureEvidenceIncomplete,
          "unknown",
          "非 NA 案例必须显式装载输入",
        ),
      )
  }
}

///|
fn semantic_text(value : SemanticValue) -> String {
  match value {
    Null => "null"
    Text(text) | Number(text) | Int64Text(text) => text
    Boolean(value) => value.to_string()
    List(values) => {
      let out = StringBuilder()
      out.write_string("[")
      for index in 0..<values.length() {
        if index > 0 {
          out.write_string(",")
        }
        out.write_string(semantic_text(values[index]))
      }
      out.write_string("]")
      out.to_string()
    }
  }
}

///|
fn compare_fields(
  expected : Array[SemanticField],
  projection : CaseProjection,
) -> Array[SemanticDifference] {
  let differences : Array[SemanticDifference] = []
  for wanted in expected {
    let mut found = false
    for actual in projection.fields {
      if actual.path == wanted.path {
        found = true
        if actual.value != wanted.value {
          differences.push({
            path: wanted.path,
            expected: semantic_text(wanted.value),
            actual: semantic_text(actual.value),
          })
        }
      }
    }
    if !found {
      differences.push({
        path: wanted.path,
        expected: semantic_text(wanted.value),
        actual: "<missing>",
      })
    }
  }
  differences
}

///|
fn expected_semantics(
  expected : Expectation,
) -> (CaseStatus, Array[SemanticField])? {
  match expected {
    Structured(value) => Some((value.status, value.fields))
    RoundTrip(value) => Some((value.status, value.fields))
    _ => None
  }
}

///|
fn evidence_diagnostics(case : FixtureCase) -> Array[@diagnostic.Diagnostic] {
  let diagnostics : Array[@diagnostic.Diagnostic] = []
  let descriptor = case.descriptor
  if descriptor.case_id.length() == 0 ||
    descriptor.path.length() == 0 ||
    descriptor.reproduction.length() == 0 ||
    descriptor.path.has_prefix("/") ||
    descriptor.path.contains(":\\") {
    diagnostics.push(
      acceptance_diagnostic(
        FixtureEvidenceIncomplete,
        descriptor.case_id,
        "fixture 标识、相对路径或复现命令不完整",
      ),
    )
  }
  match descriptor.reference {
    Some(reference) =>
      if !reference.verified ||
        reference.project.length() == 0 ||
        reference.url.length() == 0 ||
        reference.commit.length() != 40 ||
        reference.license.length() == 0 {
        diagnostics.push(
          acceptance_diagnostic(
            FixtureEvidenceIncomplete,
            descriptor.case_id,
            "参考项目必须提供已核实的来源、40 位 commit 和许可证",
          ),
        )
      }
    None =>
      if descriptor.category is Reference {
        diagnostics.push(
          acceptance_diagnostic(
            FixtureEvidenceIncomplete,
            descriptor.case_id,
            "reference 类别缺少参考项目证据",
          ),
        )
      }
  }
  match descriptor.standard {
    Some(standard) =>
      if standard.rfc.length() == 0 || standard.section.length() == 0 {
        diagnostics.push(
          acceptance_diagnostic(
            FixtureEvidenceIncomplete,
            descriptor.case_id,
            "标准证据必须包含 RFC 编号和章节",
          ),
        )
      }
    None => ()
  }
  let expectation_na = case.expected is NotApplicable
  let category_na = descriptor.category is NotApplicable
  if expectation_na != category_na {
    diagnostics.push(
      acceptance_diagnostic(
        FixtureEvidenceIncomplete,
        descriptor.case_id,
        "NA 类别与 NA 预期必须一致",
      ),
    )
  }
  if expectation_na && descriptor.na_reason is None {
    diagnostics.push(
      acceptance_diagnostic(
        FixtureNaJustificationRequired,
        descriptor.case_id,
        "NA 案例必须提供具体的不适用理由",
      ),
    )
  }
  if !expectation_na && descriptor.na_reason is Some(_) {
    diagnostics.push(
      acceptance_diagnostic(
        FixtureNaJustificationRequired,
        descriptor.case_id,
        "非 NA 案例不得携带 NA 理由掩盖执行",
      ),
    )
  }
  if !expectation_na && case.input is NoInput {
    diagnostics.push(
      acceptance_diagnostic(
        FixtureEvidenceIncomplete,
        descriptor.case_id,
        "非 NA 案例缺少已装载输入",
      ),
    )
  }
  diagnostics
}

///|
pub fn run_fixture(case : FixtureCase) -> CaseResult {
  let evidence = evidence_diagnostics(case)
  if evidence.length() > 0 {
    return {
      descriptor: case.descriptor,
      input: case.input,
      status: if case.expected is NotApplicable {
        NotApplicable
      } else {
        LocalFailure
      },
      verdict: Fail,
      result: None,
      protocol_errors: [],
      diagnostics: evidence,
      differences: [],
    }
  }
  if case.expected is NotApplicable {
    return {
      descriptor: case.descriptor,
      input: case.input,
      status: NotApplicable,
      verdict: NotApplicable,
      result: None,
      protocol_errors: [],
      diagnostics: [],
      differences: [],
    }
  }
  let (expected_status, fields) = expected_semantics(case.expected).unwrap_or(
    (LocalFailure, []),
  )
  let outcome = Ok(execute_case(case.input, case.limits, fields)) catch {
    error => Err(error)
  }
  match outcome {
    Ok(execution) => {
      let differences = match case.expected {
        LocalFailure(_, _) =>
          [
            {
              path: "/status",
              expected: "local_failure",
              actual: execution.status.as_string(),
            },
          ]
        _ => {
          let result = compare_fields(fields, execution.projection)
          if execution.status != expected_status {
            result.push({
              path: "/status",
              expected: expected_status.as_string(),
              actual: execution.status.as_string(),
            })
          }
          result
        }
      }
      let diagnostics : Array[@diagnostic.Diagnostic] = []
      if differences.length() > 0 {
        diagnostics.push(
          mismatch_diagnostic(case.descriptor.case_id, differences),
        )
      }
      {
        descriptor: case.descriptor,
        input: case.input,
        status: execution.status,
        verdict: if differences.length() == 0 {
          Pass
        } else {
          Fail
        },
        result: Some(execution.projection),
        protocol_errors: execution.protocol_errors,
        diagnostics,
        differences,
      }
    }
    Err(error) => {
      let actual = error.diagnostic()
      let diagnostics = [actual]
      let differences : Array[SemanticDifference] = []
      match case.expected {
        LocalFailure(code, context) => {
          if actual.code != code {
            differences.push({
              path: "/diagnostics/0/code",
              expected: code.as_string(),
              actual: actual.code.as_string(),
            })
          }
          for wanted in context {
            let mut found = false
            for field in actual.context {
              if field.name == wanted.name {
                found = true
                if field.value != wanted.value {
                  differences.push({
                    path: "/diagnostics/0/context/" + wanted.name,
                    expected: wanted.value,
                    actual: field.value,
                  })
                }
              }
            }
            if !found {
              differences.push({
                path: "/diagnostics/0/context/" + wanted.name,
                expected: wanted.value,
                actual: "<missing>",
              })
            }
          }
        }
        _ =>
          differences.push({
            path: "/status",
            expected: expected_status.as_string(),
            actual: "local_failure",
          })
      }
      if differences.length() > 0 {
        diagnostics.push(
          mismatch_diagnostic(case.descriptor.case_id, differences),
        )
      }
      {
        descriptor: case.descriptor,
        input: case.input,
        status: LocalFailure,
        verdict: if differences.length() == 0 {
          Pass
        } else {
          Fail
        },
        result: None,
        protocol_errors: [],
        diagnostics,
        differences,
      }
    }
  }
}

///|
fn duplicate_case(cases : Array[FixtureCase], index : Int32) -> Bool {
  for other in 0..<cases.length() {
    if other != index &&
      cases[other].descriptor.case_id == cases[index].descriptor.case_id {
      return true
    }
  }
  false
}

///|
fn toolchain_diagnostic() -> @diagnostic.Diagnostic {
  @diagnostic.Diagnostic::make(
    ToolchainVersionUnverified,
    "工具链证据缺失、模糊或与已验证基线不对应",
    context=[{ name: "evidence", value: "moon/moonc/moonrun/core", }],
  )
}

///|
pub fn run_suite(
  cases : Array[FixtureCase],
  toolchain : @profile.ToolchainEvidence,
) -> AcceptanceReport {
  let results : Array[CaseResult] = []
  let toolchain_verified = toolchain.matches_baseline()
  for index in 0..<cases.length() {
    let mut result = run_fixture(cases[index])
    if duplicate_case(cases, index) {
      result.diagnostics.push(
        acceptance_diagnostic(
          FixtureEvidenceIncomplete,
          result.descriptor.case_id,
          "case_id 在验收套件中不唯一",
        ),
      )
      result = { ..result, verdict: Fail, }
    }
    if !toolchain_verified && !(result.verdict is NotApplicable) {
      result.diagnostics.push(toolchain_diagnostic())
      result = { ..result, verdict: Fail, }
    }
    results.push(result)
  }
  let categories : Array[CategorySummary] = []
  for category in test_categories() {
    let mut passed = 0
    let mut failed = 0
    let mut not_applicable = 0
    let mut total = 0
    for result in results {
      if result.descriptor.category == category {
        total += 1
        match result.verdict {
          Pass => passed += 1
          Fail => failed += 1
          NotApplicable => not_applicable += 1
        }
      }
    }
    categories.push({ category, passed, failed, not_applicable, total, })
  }
  {
    results,
    categories,
    profile: @profile.p0_profile_name(),
    toolchain,
    toolchain_verified,
    diagnostics: if toolchain_verified {
      []
    } else {
      [toolchain_diagnostic()]
    },
  }
}
