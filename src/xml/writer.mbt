///|
fn escape_text(out : StringBuilder, text : String) -> Unit {
  for ch in text {
    match ch {
      '&' => out.write_string("&amp;")
      '<' => out.write_string("&lt;")
      '>' => out.write_string("&gt;")
      _ => out.write_char(ch)
    }
  }
}

///|
fn escape_attribute(out : StringBuilder, text : String) -> Unit {
  for ch in text {
    match ch {
      '&' => out.write_string("&amp;")
      '<' => out.write_string("&lt;")
      '>' => out.write_string("&gt;")
      '"' => out.write_string("&quot;")
      '\'' => out.write_string("&apos;")
      '\t' => out.write_string("&#9;")
      '\n' => out.write_string("&#10;")
      '\r' => out.write_string("&#13;")
      _ => out.write_char(ch)
    }
  }
}

///|
fn emit_cdata(out : StringBuilder, text : String) -> Unit {
  out.write_string("<![CDATA[")
  let mut closing_brackets = 0
  for ch in text {
    if ch == '>' && closing_brackets >= 2 {
      out.write_string("]]><![CDATA[>")
      closing_brackets = 0
    } else {
      out.write_char(ch)
      if ch == ']' {
        closing_brackets += 1
      } else {
        closing_brackets = 0
      }
    }
  }
  out.write_string("]]>")
}

///|
fn emit_element(out : StringBuilder, element : XmlElement) -> Unit {
  out.write_char('<')
  out.write_string(element.name.qualified_name)
  for attribute in element.attributes {
    out.write_char(' ')
    out.write_string(attribute.name.qualified_name)
    out.write_string("=\"")
    escape_attribute(out, attribute.value)
    out.write_char('"')
  }
  if element.content.length() == 0 {
    out.write_string("/>")
  } else {
    out.write_char('>')
    for item in element.content {
      match item {
        Element(child) => emit_element(out, child)
        Text(text) => escape_text(out, text)
        CData(text) => emit_cdata(out, text)
      }
    }
    out.write_string("</")
    out.write_string(element.name.qualified_name)
    out.write_char('>')
  }
}

///|
fn checked_output(
  out : StringBuilder,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  let text = out.to_string()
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
pub fn encode_element(
  element : XmlElement,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  let out = StringBuilder()
  emit_element(out, element)
  checked_output(out, limits)
}

///|
pub fn encode_document(
  document : XmlDocument,
  limits : @profile.ProcessingLimits,
) -> String raise @diagnostic.MoonconfError {
  encode_element(document.root, limits)
}
