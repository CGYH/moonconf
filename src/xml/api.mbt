///|
#derive(@debug.Debug, Eq)
pub(all) struct XmlName {
  namespace_uri : String
  local_name : String
  prefix : String?
  qualified_name : String
}

///|
pub fn XmlName::make(
  namespace_uri : String,
  local_name : String,
  prefix~ : String? = None,
) -> XmlName {
  let qualified_name = match prefix {
    Some(value) => value + ":" + local_name
    None => local_name
  }
  { namespace_uri, local_name, prefix, qualified_name, }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct XmlSource {
  name : String
  text : String
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct XmlAttribute {
  name : XmlName
  value : String
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum XmlContent {
  Element(XmlElement)
  Text(String)
  CData(String)
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct XmlElement {
  name : XmlName
  attributes : Array[XmlAttribute]
  content : Array[XmlContent]
  location : @diagnostic.SourceSpan?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct XmlDocument {
  root : XmlElement
}

///|
pub fn XmlElement::element_children(self : XmlElement) -> Array[XmlElement] {
  let result : Array[XmlElement] = []
  for item in self.content {
    match item {
      Element(element) => result.push(element)
      Text(_) | CData(_) => ()
    }
  }
  result
}

///|
pub fn XmlElement::child(
  self : XmlElement,
  namespace_uri : String,
  local_name : String,
) -> XmlElement? {
  for item in self.content {
    match item {
      Element(element) =>
        if element.name.namespace_uri == namespace_uri &&
          element.name.local_name == local_name {
          return Some(element)
        }
      Text(_) | CData(_) => ()
    }
  }
  None
}

///|
pub fn XmlElement::attribute(
  self : XmlElement,
  local_name : String,
) -> XmlAttribute? {
  for attribute in self.attributes {
    if attribute.name.local_name == local_name {
      return Some(attribute)
    }
  }
  None
}

///|
pub fn XmlElement::text_content(self : XmlElement) -> String {
  let out = StringBuilder()
  for item in self.content {
    match item {
      Text(text) | CData(text) => out.write_string(text)
      Element(_) => ()
    }
  }
  out.to_string()
}

///|
fn convert_name(name : @moonxml.XmlName) -> XmlName {
  {
    namespace_uri: match name.namespace_uri {
      Some(uri) => uri
      None => ""
    },
    local_name: name.local_name,
    prefix: name.prefix,
    qualified_name: name.qualified_name,
  }
}

///|
fn bounded_reason(text : String) -> String {
  let out = StringBuilder()
  let mut count = 0
  for ch in text {
    if count == 128 {
      out.write_string("...")
      break
    }
    out.write_char(ch)
    count += 1
  }
  out.to_string()
}

///|
fn dependency_reason(kind : @moonxml.XmlErrorKind) -> String {
  match kind {
    UnexpectedEof => "UnexpectedEof"
    InvalidSyntax(message) => "InvalidSyntax: " + bounded_reason(message)
    UnmatchedTag(expected~, found~) =>
      "UnmatchedTag: expected " +
      bounded_reason(expected) +
      ", found " +
      bounded_reason(found)
    InvalidAttribute(message) => "InvalidAttribute: " + bounded_reason(message)
    InvalidEntity(message) => "InvalidEntity: " + bounded_reason(message)
    Encoding(message) => "Encoding: " + bounded_reason(message)
    IllegalChar(code) => "IllegalChar: " + code.to_string()
    IllegalName(message) => "IllegalName: " + bounded_reason(message)
    Structure(message) => "Structure: " + bounded_reason(message)
    External(message) => "External: " + bounded_reason(message)
  }
}

///|
fn xml_syntax_context(
  kind : @moonxml.XmlErrorKind,
) -> Array[@diagnostic.DiagnosticField] {
  match kind {
    InvalidSyntax(message) =>
      match message.split_once("unclosed element: <") {
        Some((prefix, suffix)) if prefix.length() == 0 =>
          match suffix.split_once(">") {
            Some((element, trailing)) if element.length() > 0 &&
              trailing.length() == 0 &&
              element.length() <= 128 =>
              [
                { name: "reason", value: "missing_end_tag", },
                { name: "element", value: bounded_reason(element.to_owned()), },
              ]
            _ => []
          }
        _ => []
      }
    _ => []
  }
}

///|
fn convert_span(
  source_name : String,
  span : @moonxml.SourceSpan,
) -> @diagnostic.SourceSpan {
  {
    source_name,
    line: Some(span.start.line),
    column: Some(span.start.column),
    end_line: Some(span.end.line),
    end_column: Some(span.end.column),
  }
}

///|
fn ensure_limit(
  item : String,
  actual : Int32,
  limit : Int32,
  source_name : String,
) -> Unit raise @diagnostic.MoonconfError {
  if actual > limit {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(
        item,
        actual,
        limit,
        location=Some(@diagnostic.SourceSpan::unknown(source_name)),
      ),
    )
  }
}

///|
fn convert_element(
  element : @moonxml.Element,
  source_name : String,
  limits : @profile.ProcessingLimits,
  depth : Int32,
  node_count : Array[Int32],
) -> XmlElement raise @diagnostic.MoonconfError {
  ensure_limit("xml_depth", depth, limits.max_xml_depth, source_name)
  node_count[0] += 1
  ensure_limit("xml_nodes", node_count[0], limits.max_xml_nodes, source_name)
  let attributes : Array[XmlAttribute] = []
  for attribute in element.attributes {
    attributes.push({
      name: convert_name(attribute.name),
      value: attribute.value,
    })
  }
  let content : Array[XmlContent] = []
  for node in element.children {
    match node {
      @moonxml.Node::Element(child) =>
        content.push(
          Element(
            convert_element(child, source_name, limits, depth + 1, node_count),
          ),
        )
      @moonxml.Node::Text(text) => {
        node_count[0] += 1
        ensure_limit(
          "xml_nodes",
          node_count[0],
          limits.max_xml_nodes,
          source_name,
        )
        content.push(Text(text))
      }
      @moonxml.Node::CData(text) => {
        node_count[0] += 1
        ensure_limit(
          "xml_nodes",
          node_count[0],
          limits.max_xml_nodes,
          source_name,
        )
        content.push(CData(text))
      }
      @moonxml.Node::Comment(_) | @moonxml.Node::PI(..) => ()
    }
  }
  { name: convert_name(element.name), attributes, content, location: None, }
}

///|
/// Parse one namespace-aware XML document without resolving external resources.
pub fn parse_xml(
  source : XmlSource,
  limits : @profile.ProcessingLimits,
) -> XmlDocument raise @diagnostic.MoonconfError {
  ensure_limit(
    "text_chars",
    source.text.length(),
    limits.max_text_chars,
    source.name,
  )
  if source.text.contains("<!DOCTYPE") || source.text.contains("<!ENTITY") {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.Diagnostic::make(
        XmlExternalResourceForbidden,
        "XML 输入包含 DTD 或实体声明，离线安全配置已拒绝",
        location=Some(@diagnostic.SourceSpan::unknown(source.name)),
        context=[{ name: "declaration", value: "DOCTYPE/ENTITY", }],
      ),
    )
  }
  let document = @moonxml.parse(source.text) catch {
    @moonxml.XmlError::At(error~, span~) =>
      raise @diagnostic.MoonconfError::from_diagnostic(
        @diagnostic.Diagnostic::make(
          XmlSyntaxError,
          "XML 文档结构无效",
          location=Some(convert_span(source.name, span)),
          cause=Some(dependency_reason(error)),
          context=xml_syntax_context(error),
        ),
      )
  }
  if document.doctype is Some(_) {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.Diagnostic::make(
        XmlExternalResourceForbidden,
        "XML DOCTYPE 不属于 P0 安全输入范围",
        location=Some(@diagnostic.SourceSpan::unknown(source.name)),
      ),
    )
  }
  { root: convert_element(document.root, source.name, limits, 1, [0]), }
}
