///|
fn json_string(text : String) -> String {
  let out = StringBuilder()
  let hex = "0123456789abcdef"
  out.write_char('"')
  for ch in text {
    match ch {
      '"' => out.write_string("\\\"")
      '\\' => out.write_string("\\\\")
      '\b' => out.write_string("\\b")
      '\f' => out.write_string("\\f")
      '\n' => out.write_string("\\n")
      '\r' => out.write_string("\\r")
      '\t' => out.write_string("\\t")
      _ => {
        let code = ch.to_int()
        if code < 0x20 {
          out.write_string("\\u00")
          out.write_char(hex.at(code / 16).to_int().unsafe_to_char())
          out.write_char(hex.at(code % 16).to_int().unsafe_to_char())
        } else {
          out.write_char(ch)
        }
      }
    }
  }
  out.write_char('"')
  out.to_string()
}

///|
fn json_object(fields : Array[(String, String)]) -> String {
  let out = StringBuilder()
  out.write_char('{')
  for index in 0..<fields.length() {
    if index > 0 {
      out.write_char(',')
    }
    out.write_string(json_string(fields[index].0))
    out.write_char(':')
    out.write_string(fields[index].1)
  }
  out.write_char('}')
  out.to_string()
}

///|
fn json_array(values : Array[String]) -> String {
  let out = StringBuilder()
  out.write_char('[')
  for index in 0..<values.length() {
    if index > 0 {
      out.write_char(',')
    }
    out.write_string(values[index])
  }
  out.write_char(']')
  out.to_string()
}

///|
fn json_strings(values : Array[String]) -> String {
  let encoded : Array[String] = []
  for value in values {
    encoded.push(json_string(value))
  }
  json_array(encoded)
}

///|
fn json_optional_text(value : String?) -> String {
  match value {
    Some(text) => json_string(text)
    None => "null"
  }
}

///|
fn json_optional_int(value : Int32?) -> String {
  match value {
    Some(number) => number.to_string()
    None => "null"
  }
}

///|
fn render_semantic_value(value : SemanticValue) -> String {
  match value {
    Null => "null"
    Text(text) | Int64Text(text) => json_string(text)
    Boolean(value) => value.to_string()
    Number(value) => value
    List(values) => {
      let encoded : Array[String] = []
      for item in values {
        encoded.push(render_semantic_value(item))
      }
      json_array(encoded)
    }
  }
}

///|
fn render_standard(standard : StandardEvidence?) -> String {
  match standard {
    Some(value) =>
      json_object([
        ("rfc", json_string(value.rfc)),
        ("section", json_string(value.section)),
      ])
    None => "null"
  }
}

///|
fn render_reference(reference : ReferenceEvidence?) -> String {
  match reference {
    Some(value) =>
      json_object([
        ("project", json_string(value.project)),
        ("url", json_string(value.url)),
        ("commit", json_string(value.commit)),
        ("license", json_string(value.license)),
        ("verified", value.verified.to_string()),
      ])
    None => "null"
  }
}

///|
fn render_toolchain(toolchain : @profile.ToolchainEvidence) -> String {
  json_object([
    ("moon", json_string(toolchain.moon)),
    ("moonc", json_string(toolchain.moonc)),
    ("moonrun", json_string(toolchain.moonrun)),
    ("core", json_string(toolchain.core)),
    ("verified", toolchain.matches_baseline().to_string()),
  ])
}

///|
fn render_scope() -> String {
  let profile = @profile.P0Profile::current()
  json_object([
    ("netconf_standard", json_string(profile.netconf_standard)),
    ("yang_standard", json_string(profile.yang_standard)),
    ("supported", json_strings(profile.supported)),
    ("excluded", json_strings(profile.excluded)),
    ("offline", "true"),
  ])
}

///|
fn stable_source_name(name : String) -> String {
  if name.has_prefix("/") || name.contains(":\\") {
    "<external-source>"
  } else {
    name
  }
}

///|
fn render_location(location : @diagnostic.SourceSpan?) -> String {
  match location {
    Some(value) =>
      json_object([
        ("source_name", json_string(stable_source_name(value.source_name))),
        ("line", json_optional_int(value.line)),
        ("column", json_optional_int(value.column)),
        ("end_line", json_optional_int(value.end_line)),
        ("end_column", json_optional_int(value.end_column)),
      ])
    None => "null"
  }
}

///|
fn render_diagnostic(diagnostic : @diagnostic.Diagnostic) -> String {
  let context : Array[String] = []
  for field in diagnostic.context {
    context.push(
      json_object([
        ("name", json_string(field.name)),
        ("value", json_string(field.value)),
      ]),
    )
  }
  json_object([
    ("code", json_string(diagnostic.code.as_string())),
    ("message_zh", json_string(diagnostic.message_zh)),
    ("location", render_location(diagnostic.location)),
    ("cause", json_optional_text(diagnostic.cause)),
    ("context", json_array(context)),
  ])
}

///|
fn render_diagnostics(diagnostics : Array[@diagnostic.Diagnostic]) -> String {
  let encoded : Array[String] = []
  for diagnostic in diagnostics {
    encoded.push(render_diagnostic(diagnostic))
  }
  json_array(encoded)
}

///|
fn render_differences(differences : Array[SemanticDifference]) -> String {
  let encoded : Array[String] = []
  for difference in differences {
    encoded.push(
      json_object([
        ("path", json_string(difference.path)),
        ("expected", json_string(difference.expected)),
        ("actual", json_string(difference.actual)),
      ]),
    )
  }
  json_array(encoded)
}

///|
fn render_xml_name(name : @xml.XmlName) -> String {
  json_object([
    ("namespace_uri", json_string(name.namespace_uri)),
    ("local_name", json_string(name.local_name)),
    ("prefix", json_optional_text(name.prefix)),
    ("qualified_name", json_string(name.qualified_name)),
  ])
}

///|
fn render_xml_element(element : @xml.XmlElement) -> String {
  let attributes : Array[String] = []
  for attribute in element.attributes {
    attributes.push(
      json_object([
        ("name", render_xml_name(attribute.name)),
        ("value", json_string(attribute.value)),
      ]),
    )
  }
  let content : Array[String] = []
  for item in element.content {
    content.push(
      match item {
        Text(text) =>
          json_object([
            ("type", json_string("text")),
            ("text", json_string(text)),
          ])
        CData(text) =>
          json_object([
            ("type", json_string("cdata")),
            ("text", json_string(text)),
          ])
        Element(child) =>
          json_object([
            ("type", json_string("element")),
            ("element", render_xml_element(child)),
          ])
      },
    )
  }
  json_object([
    ("name", render_xml_name(element.name)),
    ("attributes", json_array(attributes)),
    ("content", json_array(content)),
    ("location", render_location(element.location)),
  ])
}

///|
fn render_protocol_error(error : @netconf.RpcError) -> String {
  let message = match error.message {
    Some(value) =>
      json_object([
        ("text", json_string(value.text)),
        ("language", json_optional_text(value.language)),
      ])
    None => "null"
  }
  let info = match error.info {
    Some(value) => render_xml_element(value)
    None => "null"
  }
  json_object([
    ("error_type", json_string(error_type_name(error.error_type))),
    ("error_tag", json_string(error.error_tag)),
    ("error_severity", json_string(error_severity_name(error.severity))),
    ("error_app_tag", json_optional_text(error.app_tag)),
    ("error_path", json_optional_text(error.path)),
    ("error_message", message),
    ("error_info", info),
  ])
}

///|
fn render_protocol_errors(errors : Array[@netconf.RpcError]) -> String {
  let encoded : Array[String] = []
  for error in errors {
    encoded.push(render_protocol_error(error))
  }
  json_array(encoded)
}

///|
fn render_projection(projection : CaseProjection?) -> String {
  match projection {
    None => "null"
    Some(value) => {
      let fields : Array[(String, String)] = []
      for field in value.fields {
        if field.path.has_prefix("/errors/") || field.path == "/status" {
          continue
        }
        if field.path.has_prefix("/") {
          let name = field.path
            .exact_view(start=1, end=field.path.length())
            .to_owned()
          fields.push((name, render_semantic_value(field.value)))
        }
      }
      json_object(fields)
    }
  }
}

///|
fn render_input(input : CaseInput) -> String {
  match input {
    Yang(sources) => {
      let encoded : Array[String] = []
      for source in sources {
        encoded.push(
          json_object([
            ("name", json_string(source.name)),
            ("text", json_string(source.text)),
          ]),
        )
      }
      json_array(encoded)
    }
    Xml(_, source) | XmlFragments(_, source, _) | XmlOnly(source) =>
      json_string(source.text)
    Netconf(source) | NetconfXml(source) => json_string(source.text)
    NetconfFilter(source) => json_string(source.text)
    NoInput => "null"
  }
}

///|
pub fn render_case_envelope(
  result : CaseResult,
  toolchain : @profile.ToolchainEvidence,
) -> String {
  let descriptor = result.descriptor
  json_object([
    ("tool", json_string("moonconf")),
    ("profile", json_string(@profile.p0_profile_name())),
    ("envelope_version", json_string("1")),
    ("case_id", json_string(descriptor.case_id)),
    ("category", json_string(descriptor.category.as_string())),
    ("kind", json_string(descriptor.kind.as_string())),
    ("path", json_string(descriptor.path)),
    ("input", render_input(result.input)),
    ("standard", render_standard(descriptor.standard)),
    ("reference", render_reference(descriptor.reference)),
    ("na_reason", json_optional_text(descriptor.na_reason)),
    ("status", json_string(result.status.as_string())),
    ("verdict", json_string(result.verdict.as_string())),
    ("result", render_projection(result.result)),
    ("protocol_errors", render_protocol_errors(result.protocol_errors)),
    ("diagnostics", render_diagnostics(result.diagnostics)),
    ("differences", render_differences(result.differences)),
    ("reproduction", json_string(descriptor.reproduction)),
    ("toolchain", render_toolchain(toolchain)),
    ("scope", render_scope()),
  ])
}

///|
fn render_descriptor(descriptor : FixtureDescriptor) -> String {
  json_object([
    ("case_id", json_string(descriptor.case_id)),
    ("category", json_string(descriptor.category.as_string())),
    ("kind", json_string(descriptor.kind.as_string())),
    ("path", json_string(descriptor.path)),
    ("standard", render_standard(descriptor.standard)),
    ("reference", render_reference(descriptor.reference)),
    ("reproduction", json_string(descriptor.reproduction)),
    ("na_reason", json_optional_text(descriptor.na_reason)),
  ])
}

///|
pub fn render_fixture_manifest(
  descriptors : Array[FixtureDescriptor],
) -> String {
  let encoded : Array[String] = []
  let mut unique = true
  for index in 0..<descriptors.length() {
    encoded.push(render_descriptor(descriptors[index]))
    for other in 0..<index {
      if descriptors[other].case_id == descriptors[index].case_id {
        unique = false
      }
    }
  }
  json_object([
    ("tool", json_string("moonconf")),
    ("profile", json_string(@profile.p0_profile_name())),
    ("manifest_version", json_string("1")),
    ("count", Number(descriptors.length().to_string()) |> render_semantic_value),
    ("unique", unique.to_string()),
    ("cases", json_array(encoded)),
  ])
}

///|
pub fn render_acceptance_report(report : AcceptanceReport) -> String {
  let categories : Array[String] = []
  for summary in report.categories {
    categories.push(
      json_object([
        ("category", json_string(summary.category.as_string())),
        ("passed", summary.passed.to_string()),
        ("failed", summary.failed.to_string()),
        ("not_applicable", summary.not_applicable.to_string()),
        ("total", summary.total.to_string()),
      ]),
    )
  }
  let results : Array[String] = []
  for result in report.results {
    results.push(render_case_envelope(result, report.toolchain))
  }
  json_object([
    ("tool", json_string("moonconf")),
    ("profile", json_string(report.profile)),
    ("envelope_version", json_string("1")),
    ("passed", report.passed().to_string()),
    ("categories", json_array(categories)),
    ("results", json_array(results)),
    ("diagnostics", render_diagnostics(report.diagnostics)),
    ("toolchain", render_toolchain(report.toolchain)),
    ("scope", render_scope()),
  ])
}
