///|
fn source(text : String) -> XmlSource {
  { name: "test.xml", text, }
}

///|
fn expect_local_failure(
  outcome : Result[XmlDocument, @diagnostic.MoonconfError],
  expected : @diagnostic.ErrorCode,
) -> Unit raise {
  match outcome {
    Err(error) => assert_eq(error.diagnostic().code, expected)
    Ok(_) => fail("expected local XML failure")
  }
}

///|
test "XML namespace attributes and empty elements are preserved" {
  let document = parse_xml(
    source("<nc:rpc xmlns:nc=\"urn:nc\" message-id=\"001\"><nc:get/></nc:rpc>"),
    @profile.ProcessingLimits::default(),
  )
  assert_eq(document.root.name.namespace_uri, "urn:nc")
  assert_eq(document.root.name.local_name, "rpc")
  assert_eq(document.root.attribute("message-id").unwrap().value, "001")
  assert_eq(
    document.root.attribute("message-id").unwrap().name.namespace_uri,
    "",
  )
  let children = document.root.element_children()
  assert_eq(children.length(), 1)
  assert_eq(children[0].name.namespace_uri, "urn:nc")
  assert_eq(children[0].content.length(), 0)
}

///|
test "same local name in different namespaces stays distinct" {
  let document = parse_xml(
    source("<r xmlns:a=\"urn:a\" xmlns:b=\"urn:b\"><a:item/><b:item/></r>"),
    @profile.ProcessingLimits::default(),
  )
  let children = document.root.element_children()
  assert_eq(children.length(), 2)
  assert_eq(children[0].name.namespace_uri, "urn:a")
  assert_eq(children[1].name.namespace_uri, "urn:b")
  assert_true(children[0].name != children[1].name)
}

///|
test "malformed XML maps to stable diagnostic with source position" {
  let outcome = Ok(
    parse_xml(source("<r><x></r>"), @profile.ProcessingLimits::default()),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) => {
      assert_eq(error.diagnostic().code, @diagnostic.XmlSyntaxError)
      assert_true(error.diagnostic().location is Some(_))
      assert_true(error.diagnostic().cause is Some(_))
    }
    Ok(_) => fail("malformed XML must fail")
  }
}

///|
test "truncated XML root exposes stable missing end tag context" {
  let outcome = Ok(
    parse_xml(
      source("<root><value>text</value>"),
      @profile.ProcessingLimits::default(),
    ),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code, @diagnostic.XmlSyntaxError)
      assert_eq(
        diagnostic.cause,
        Some("InvalidSyntax: unclosed element: <root>"),
      )
      assert_eq(diagnostic.context, [
        { name: "reason", value: "missing_end_tag", },
        { name: "element", value: "root", },
      ])
      assert_eq(diagnostic.location.unwrap().line, Some(1))
    }
    Ok(_) => fail("truncated XML must fail")
  }
}

///|
test "DTD and entity declarations are rejected before resource resolution" {
  expect_local_failure(
    Ok(
      parse_xml(
        source("<!DOCTYPE r SYSTEM \"file:///secret\"><r/>"),
        @profile.ProcessingLimits::default(),
      ),
    ) catch {
      error => Err(error)
    },
    @diagnostic.XmlExternalResourceForbidden,
  )
  expect_local_failure(
    Ok(
      parse_xml(
        source(
          "<!DOCTYPE r [<!ENTITY xxe SYSTEM \"file:///secret\">]><r>&xxe;</r>",
        ),
        @profile.ProcessingLimits::default(),
      ),
    ) catch {
      error => Err(error)
    },
    @diagnostic.XmlExternalResourceForbidden,
  )
}

///|
test "XML depth and node limits have explicit diagnostics" {
  let limits : @profile.ProcessingLimits = {
    max_text_chars: 1000,
    max_output_chars: 2000,
    max_xml_depth: 2,
    max_yang_depth: 64,
    max_xml_nodes: 100,
    max_frames: 10,
    max_errors: 10,
  }
  expect_local_failure(
    Ok(parse_xml(source("<r><x><y/></x></r>"), limits)) catch {
      error => Err(error)
    },
    @diagnostic.InputLimitExceeded,
  )
  let tiny = { ..limits, max_xml_depth: 10, max_xml_nodes: 2, }
  expect_local_failure(
    Ok(parse_xml(source("<r><x/><y/></r>"), tiny)) catch {
      error => Err(error)
    },
    @diagnostic.InputLimitExceeded,
  )
}

///|
test "writer escapes content and splits CDATA terminators" {
  let root : XmlElement = {
    name: XmlName::make("urn:e", "r"),
    attributes: [
      { name: XmlName::make("", "a"), value: "<&\"'", },
      { name: XmlName::make("", "xmlns"), value: "urn:e", },
    ],
    content: [Text("<&>"), CData("a]]>b")],
    location: None,
  }
  let encoded = encode_element(root, @profile.ProcessingLimits::default())
  assert_true(encoded.contains("&lt;&amp;&gt;"))
  assert_true(encoded.contains("&quot;&apos;"))
  assert_true(encoded.contains("]]]]><![CDATA[>"))
  let reparsed = parse_xml(
    source(encoded),
    @profile.ProcessingLimits::default(),
  )
  assert_eq(reparsed.root.text_content(), "<&>a]]>b")
  assert_eq(
    encode_document(reparsed, @profile.ProcessingLimits::default()),
    encoded,
  )
}
