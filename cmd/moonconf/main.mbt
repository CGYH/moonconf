///|
fn require_object(value : Json) -> Map[String, Json] raise {
  match value {
    Object(object) => object
    _ => fail("fixture JSON 必须是对象或对象数组")
  }
}

///|
fn required_field(object : Map[String, Json], name : String) -> Json raise {
  match object.get(name) {
    Some(value) => value
    None => fail("fixture JSON 缺少字段: " + name)
  }
}

///|
fn required_text(object : Map[String, Json], name : String) -> String raise {
  match required_field(object, name) {
    String(value) => value
    _ => fail("fixture 字段必须是字符串: " + name)
  }
}

///|
fn find_case(root : Json, case_id : String) -> Map[String, Json] raise {
  match root {
    Object(object) => {
      if required_text(object, "case_id") != case_id {
        fail("fixture 文件不包含请求的 case_id: " + case_id)
      }
      object
    }
    Array(entries) => {
      for entry in entries {
        if entry is Object(object) &&
          object.get("case_id") is Some(String(value)) &&
          value == case_id {
          return object
        }
      }
      fail("fixture 数组中找不到 case_id: " + case_id)
    }
    _ => fail("fixture 根必须是对象或数组")
  }
}

///|
fn number_text(repr : String?, value : Double) -> String {
  match repr {
    Some(text) => text
    None => value.to_string()
  }
}

///|
fn scalar_text(value : Json) -> String raise {
  match value {
    String(text) => text
    Number(number, repr~) => number_text(repr, number)
    True => "true"
    False => "false"
    Null => "<missing>"
    Array(values) => {
      let out = StringBuilder()
      for index in 0..<values.length() {
        if index > 0 {
          out.write_char(',')
        }
        out.write_string(scalar_text(values[index]))
      }
      out.to_string()
    }
    _ => fail("诊断上下文只接受标量或标量数组")
  }
}

///|
fn semantic_value(value : Json) -> @acceptance.SemanticValue raise {
  match value {
    Null => Null
    True => Boolean(true)
    False => Boolean(false)
    Number(number, repr~) => Number(number_text(repr, number))
    String(text) => Text(text)
    Array(values) => {
      let result : Array[@acceptance.SemanticValue] = []
      for item in values {
        if item is Object(_) {
          fail("对象数组必须展开为带索引的语义路径")
        }
        result.push(semantic_value(item))
      }
      List(result)
    }
    Object(_) => fail("对象必须展开为语义路径")
  }
}

///|
fn flatten_semantic(
  value : Json,
  path : String,
  fields : Array[@acceptance.SemanticField],
) -> Unit raise {
  match value {
    Object(object) => {
      let keys = object.keys().to_array()
      keys.sort()
      for key in keys {
        flatten_semantic(object.get(key).unwrap(), path + "/" + key, fields)
      }
    }
    Array(values) =>
      if values.any(fn(item) { item is Object(_) }) {
        for index in 0..<values.length() {
          flatten_semantic(
            values[index],
            path + "/" + index.to_string(),
            fields,
          )
        }
      } else {
        fields.push({ path, value: semantic_value(value), })
      }
    _ => fields.push({ path, value: semantic_value(value), })
  }
}

///|
fn expected_fields(
  expected : Map[String, Json],
) -> Array[@acceptance.SemanticField] raise {
  let fields : Array[@acceptance.SemanticField] = []
  let keys = expected.keys().to_array()
  keys.sort()
  for key in keys {
    if key != "status" {
      flatten_semantic(expected.get(key).unwrap(), "/" + key, fields)
    }
  }
  fields
}

///|
fn local_context(
  expected : Map[String, Json],
) -> Array[@diagnostic.DiagnosticField] raise {
  let context : Array[@diagnostic.DiagnosticField] = []
  let keys = expected.keys().to_array()
  keys.sort()
  for key in keys {
    if key == "status" || key == "error_code" || key == "message_types" {
      continue
    }
    let (name, value) = if key == "limit" {
      ("item", scalar_text(expected.get(key).unwrap()))
    } else if key == "maximum" {
      ("limit", scalar_text(expected.get(key).unwrap()))
    } else {
      (key, scalar_text(expected.get(key).unwrap()))
    }
    context.push({ name, value, })
  }
  context
}

///|
fn parse_expectation(
  data : Map[String, Json],
  category : @acceptance.TestCategory,
) -> @acceptance.Expectation raise {
  let expected = require_object(required_field(data, "expected"))
  let status_text = required_text(expected, "status")
  let status = match @acceptance.CaseStatus::from_string(status_text) {
    Some(value) => value
    None => fail("未知 fixture 预期状态: " + status_text)
  }
  if status_text == "na" {
    return @acceptance.Expectation::NotApplicable
  }
  if status_text == "local_failure" {
    let code_text = required_text(expected, "error_code")
    let code = match @diagnostic.ErrorCode::parse(code_text) {
      Some(value) => value
      None => fail("未知本地错误码: " + code_text)
    }
    return @acceptance.Expectation::local_failure(
      code,
      context=local_context(expected),
    )
  }
  let fields = expected_fields(expected)
  if category.as_string() == "round-trip" {
    @acceptance.Expectation::RoundTrip({ status, fields, })
  } else {
    @acceptance.Expectation::structured(status, fields~)
  }
}

///|
fn fixture_limits(data : Map[String, Json]) -> @profile.ProcessingLimits raise {
  let limits = @profile.ProcessingLimits::default()
  let expected = require_object(required_field(data, "expected"))
  match (expected.get("limit"), expected.get("maximum")) {
    (Some(String(item)), Some(maximum)) => {
      let value = @string.parse_int(scalar_text(maximum))
      match item {
        "yang_depth" => { ..limits, max_yang_depth: value, }
        "xml_depth" => { ..limits, max_xml_depth: value, }
        "xml_nodes" => { ..limits, max_xml_nodes: value, }
        "text_chars" => { ..limits, max_text_chars: value, }
        "frames" => { ..limits, max_frames: value, }
        "rpc_errors" => { ..limits, max_errors: value, }
        _ => limits
      }
    }
    _ => limits
  }
}

///|
fn yang_sources(
  descriptor : @acceptance.FixtureDescriptor,
  data : Map[String, Json],
) -> Array[@yang.YangSource] raise {
  let sources : Array[@yang.YangSource] = [
    { name: descriptor.case_id, text: required_text(data, "input"), },
  ]
  if data.get("auxiliary_input") is Some(Object(auxiliary)) {
    if auxiliary.get("documents") is Some(Array(documents)) {
      for document in documents {
        let object = require_object(document)
        sources.push({
          name: required_text(object, "name"),
          text: required_text(object, "text"),
        })
      }
    }
  }
  sources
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
fn yang_types_source() -> @yang.YangSource {
  {
    name: "yang-types",
    text: "module yang-types { yang-version 1.1; namespace \"urn:yang:types\"; prefix yang; typedef ip-address { type string; } }",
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
fn fixture_yang(data : Map[String, Json]) -> String {
  if data.get("yang") is Some(String(text)) {
    return text
  }
  if data.get("auxiliary_input") is Some(Object(auxiliary)) &&
    auxiliary.get("yang") is Some(String(text)) {
    return text
  }
  ""
}

///|
fn build_fixture_schema(
  case_id : String,
  sources : Array[@yang.YangSource],
  limits : @profile.ProcessingLimits,
) -> @yang.YangSchema raise {
  let outcome = Ok(@yang.build_schema(sources, limits)) catch {
    error => Err(error)
  }
  match outcome {
    Ok(schema) => schema
    Err(error) => {
      let diagnostic = error.diagnostic()
      fail(
        "schema 装载失败: " +
        case_id +
        ": " +
        diagnostic.code.as_string() +
        ": " +
        diagnostic.message_zh,
      )
    }
  }
}

///|
fn fixture_schema(
  descriptor : @acceptance.FixtureDescriptor,
  data : Map[String, Json],
  limits : @profile.ProcessingLimits,
) -> @yang.YangSchema raise {
  let fragment = fixture_yang(data)
  let complete_yang = if fragment.length() == 0 {
    match supplemental_rfc_yang(descriptor.case_id) {
      Some(text) => text
      None => fail("fixture 缺少显式 YANG schema: " + descriptor.case_id)
    }
  } else {
    fragment
  }
  if complete_yang.trim().has_prefix("module ") {
    return build_fixture_schema(
      descriptor.case_id,
      [{ name: descriptor.case_id, text: complete_yang, }],
      limits,
    )
  }
  let namespace_uri = if descriptor.case_id.has_prefix(
      "custom-type-identityref-",
    ) {
    "urn:custom:identity"
  } else {
    "urn:fixture:module"
  }
  let inet_import = if complete_yang.contains("inet:") {
    "import inet-types { prefix inet; }\n"
  } else {
    ""
  }
  let yang_import = if complete_yang.contains("yang:") {
    "import yang-types { prefix yang; }\n"
  } else {
    ""
  }
  let local_types = if complete_yang.contains("type admin-status;") {
    "typedef admin-status { type enumeration { enum up; enum down; } }\n"
  } else {
    ""
  }
  let module_text = "module fixture-module { yang-version 1.1; namespace \"" +
    namespace_uri +
    "\"; prefix fx;\n" +
    inet_import +
    yang_import +
    local_types +
    complete_yang +
    "\n}"
  let sources : Array[@yang.YangSource] = [
    { name: descriptor.case_id, text: module_text, },
  ]
  if complete_yang.contains("inet:") {
    sources.push(inet_types_source())
  }
  if complete_yang.contains("yang:") {
    sources.push(yang_types_source())
  }
  if complete_yang.contains("import example-system") {
    sources.push(example_system_source())
  }
  clear_fragment_namespaces(
    build_fixture_schema(descriptor.case_id, sources, limits),
  )
}

///|
fn make_input(
  descriptor : @acceptance.FixtureDescriptor,
  data : Map[String, Json],
  expected : @acceptance.Expectation,
  limits : @profile.ProcessingLimits,
) -> @acceptance.CaseInput raise {
  if descriptor.category.as_string() == "NA" {
    return NoInput
  }
  let input = required_text(data, "input")
  match descriptor.kind {
    Netconf => {
      let source : @netconf.NetconfSource = {
        name: descriptor.case_id,
        text: input,
      }
      if input.trim().has_prefix("<filter") {
        return NetconfFilter({ name: descriptor.case_id, text: input, })
      }
      let classic = input.contains(@netconf.CLASSIC_DELIMITER) ||
        (
          expected is LocalFailure(code, _) &&
          (code == NetconfFrameTruncated || code == NetconfFramingUnsupported)
        )
      if classic {
        Netconf(source)
      } else {
        NetconfXml(source)
      }
    }
    Xml => XmlOnly({ name: descriptor.case_id, text: input, })
    Yang => Yang(yang_sources(descriptor, data))
    YangXml =>
      Xml(fixture_schema(descriptor, data, limits), {
        name: descriptor.case_id + ".xml",
        text: input,
      })
    YangXmlFragment => {
      let schema = fixture_schema(descriptor, data, limits)
      let wrapped = @xml.parse_xml(
        {
          name: descriptor.case_id + ".wrapper",
          text: "<fixture-roots>" + input + "</fixture-roots>",
        },
        limits,
      )
      let sources : Array[@xml.XmlSource] = []
      for index in 0..<wrapped.root.element_children().length() {
        let child = wrapped.root.element_children()[index]
        sources.push({
          name: descriptor.case_id + ".fragment-" + index.to_string(),
          text: @xml.encode_element(child, limits),
        })
      }
      XmlFragments(
        schema,
        { name: descriptor.case_id + ".xml", text: input, },
        sources,
      )
    }
    NotApplicable => NoInput
  }
}

///|
async fn load_case(
  descriptor : @acceptance.FixtureDescriptor,
) -> @acceptance.FixtureCase {
  let text = @fs.read_text(descriptor.path)
  let root = @json.parse(text, preserve_number_repr=true)
  let data = find_case(root, descriptor.case_id)
  let kind = required_text(data, "kind")
  if kind != descriptor.kind.as_string() {
    fail("注册表与 fixture kind 不一致: " + descriptor.case_id)
  }
  let expected = parse_expectation(data, descriptor.category)
  let limits = fixture_limits(data)
  let input = make_input(descriptor, data, expected, limits)
  @acceptance.FixtureCase::make(descriptor, input, expected, limits~)
}

///|
async fn load_toolchain() -> @profile.ToolchainEvidence {
  let root = @json.parse(@fs.read_text("docs/toolchain-evidence.json"))
  let object = require_object(root)
  {
    moon: required_text(object, "moon"),
    moonc: required_text(object, "moonc"),
    moonrun: required_text(object, "moonrun"),
    core: required_text(object, "core"),
  }
}

///|
async fn run(argv : Array[String]) -> Int32 {
  let args = if argv.length() > 0 { argv[1:].to_owned() } else { argv }
  match args {
    ["fixture", case_id] => {
      let mut selected : @acceptance.FixtureDescriptor? = None
      for descriptor in @acceptance.fixture_descriptors() {
        if descriptor.case_id == case_id {
          selected = Some(descriptor)
          break
        }
      }
      let descriptor = match selected {
        Some(value) => value
        None => fail("未知 fixture: " + case_id)
      }
      let result = @acceptance.run_fixture(load_case(descriptor))
      let toolchain = load_toolchain()
      println(@acceptance.render_case_envelope(result, toolchain))
      if result.verdict is Fail || !toolchain.matches_baseline() {
        3
      } else {
        0
      }
    }
    ["acceptance"] => {
      let cases : Array[@acceptance.FixtureCase] = []
      for descriptor in @acceptance.fixture_descriptors() {
        cases.push(load_case(descriptor))
      }
      let report = @acceptance.run_suite(cases, load_toolchain())
      println(@acceptance.render_acceptance_report(report))
      if report.passed() {
        0
      } else {
        3
      }
    }
    _ => {
      eprintln("用法: moonconf fixture <case-id> | moonconf acceptance")
      2
    }
  }
}

///|
async fn main {
  let code = run(@env.args()) catch {
    error => {
      eprintln("moonconf 宿主错误: " + error.to_string())
      2
    }
  }
  if code != 0 {
    @env.exit(code)
  }
}
