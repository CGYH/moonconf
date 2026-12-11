///|
fn operation_limits() -> @profile.ProcessingLimits {
  @profile.ProcessingLimits::default()
}

///|
fn operation_context(
  diagnostic : @diagnostic.Diagnostic,
  name : String,
) -> String? {
  for field in diagnostic.context {
    if field.name == name {
      return Some(field.value)
    }
  }
  None
}

///|
fn request_operation_element(
  case_id : String,
  input : String,
) -> @xml.XmlElement raise {
  let xml = match input.split_once("]]>]]>") {
    Some((first, _)) => first.to_owned()
    None => input
  }
  let document = @xml.parse_xml(
    { name: case_id + ".xml", text: xml, },
    operation_limits(),
  )
  assert_eq(document.root.name.local_name, "rpc")
  assert_eq(document.root.name.namespace_uri, NETCONF_BASE_NAMESPACE)
  let children = document.root.element_children()
  assert_true(children.length() > 0)
  children[0]
}

///|
fn operation_source(operation : Operation) -> String? {
  match operation {
    GetConfig(value) => Some(value.source.name())
    CopyConfig(value) => Some(value.source.name())
    _ => None
  }
}

///|
fn operation_target(operation : Operation) -> String? {
  match operation {
    EditConfig(value) => Some(value.target.name())
    CopyConfig(value) => Some(value.target.name())
    DeleteConfig(value) => Some(value.target.name())
    Lock(value) => Some(value.target.name())
    Unlock(value) => Some(value.target.name())
    _ => None
  }
}

///|
fn assert_operation_field(
  operation : Operation,
  name : String,
  expected : String,
) -> Unit raise {
  match name {
    "operation" => assert_eq(operation.name(), expected)
    "source" => assert_eq(operation_source(operation), Some(expected))
    "target" => assert_eq(operation_target(operation), Some(expected))
    "edit_operation" =>
      match operation {
        EditConfig(value) =>
          assert_eq(value.edit_operation().as_string(), expected)
        _ => fail("edit_operation on non-edit operation")
      }
    "default_operation" =>
      match operation {
        EditConfig(value) => assert_eq(value.default_operation, Some(expected))
        _ => fail("default_operation on non-edit operation")
      }
    "error_option" =>
      match operation {
        EditConfig(value) => assert_eq(value.error_option, Some(expected))
        _ => fail("error_option on non-edit operation")
      }
    "test_option" =>
      match operation {
        EditConfig(value) => assert_eq(value.test_option, Some(expected))
        _ => fail("test_option on non-edit operation")
      }
    "filter_type" =>
      match operation {
        Get(value) =>
          assert_eq(
            value.filter.unwrap().attribute("type").unwrap().value,
            expected,
          )
        GetConfig(value) =>
          assert_eq(
            value.filter.unwrap().attribute("type").unwrap().value,
            expected,
          )
        _ => fail("filter on non-get operation")
      }
    "filter_root" =>
      match operation {
        Get(value) =>
          assert_eq(
            value.filter.unwrap().element_children()[0].name.local_name,
            expected,
          )
        GetConfig(value) =>
          assert_eq(
            value.filter.unwrap().element_children()[0].name.local_name,
            expected,
          )
        _ => fail("filter on non-get operation")
      }
    "config_root" =>
      match operation {
        EditConfig(value) =>
          assert_eq(
            value.config.element_children()[0].name.local_name,
            expected,
          )
        _ => fail("config on non-edit operation")
      }
    _ => fail("unsupported operation expectation field: " + name)
  }
}

///|
fn run_operation_success(
  case_id : String,
  input : String,
  fields : Array[(String, String)],
) -> Operation raise {
  let operation = parse_operation(request_operation_element(case_id, input))
  for field in fields {
    assert_operation_field(operation, field.0, field.1)
  }
  let encoded = encode_operation(operation, operation_limits())
  assert_true(!encoded.contains("]]>]]>"))
  let reparsed = parse_operation(
    @xml.parse_xml(
      { name: case_id + ".roundtrip.xml", text: encoded, },
      operation_limits(),
    ).root,
  )
  assert_true(operation.semantic_eq(reparsed))
  assert_eq(encode_operation(reparsed, operation_limits()), encoded)
  operation
}

///|
fn run_operation_failure(
  case_id : String,
  input : String,
  expected_code : String,
  fields : Array[(String, String)],
) -> Unit raise {
  let element = request_operation_element(case_id, input)
  let outcome = Ok(parse_operation(element)) catch { error => Err(error) }
  match outcome {
    Ok(_) => fail("expected operation failure: " + case_id)
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code.as_string(), expected_code)
      for field in fields {
        assert_eq(operation_context(diagnostic, field.0), Some(field.1))
      }
    }
  }
}

///|
fn expect_operation_xml_failure(
  xml : String,
  code : @diagnostic.ErrorCode,
  field : String?,
) -> Unit raise {
  let document = @xml.parse_xml(
    { name: "negative.xml", text: xml, },
    operation_limits(),
  )
  let outcome = Ok(parse_operation(document.root.element_children()[0])) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("expected operation XML failure")
    Err(error) => {
      assert_eq(error.diagnostic().code, code)
      match field {
        Some(expected) =>
          assert_eq(
            operation_context(error.diagnostic(), "missing_field"),
            Some(expected),
          )
        None => ()
      }
    }
  }
}

///|
test "all missing required operation fields are explicit local failures" {
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get-config/></rpc>",
    NetconfOperationIncomplete,
    Some("source"),
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target></edit-config></rpc>",
    NetconfOperationIncomplete,
    Some("config"),
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><copy-config><source><running/></source></copy-config></rpc>",
    NetconfOperationIncomplete,
    Some("target"),
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><delete-config/></rpc>",
    NetconfOperationIncomplete,
    Some("target"),
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><lock/></rpc>",
    NetconfOperationIncomplete,
    Some("target"),
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><unlock/></rpc>",
    NetconfOperationIncomplete,
    Some("target"),
  )
}

///|
test "unknown operations wrong namespaces and close parameters are rejected" {
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><reboot/></rpc>",
    NetconfOperationUnsupported,
    None,
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get xmlns=\"urn:other\"/></rpc>",
    NetconfNamespaceError,
    None,
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><close-session><force/></close-session></rpc>",
    NetconfOperationUnsupported,
    None,
  )
}

///|
test "nested invalid edit operation retains its value and path" {
  let input = "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom\"><child nc:operation=\"upsert\"/></top></config></edit-config></rpc>"
  run_operation_failure(
    "nested-invalid",
    input,
    "EDIT_CONFIG_OPERATION_INVALID",
    [
      ("operation", "edit-config"),
      ("edit_operation", "upsert"),
      ("path", "/rpc/edit-config/config/top/child"),
    ],
  )
}

///|
test "strongly constructed get-config is deterministic and offline" {
  let operation = Operation::GetConfig({ source: Running, filter: None, })
  let encoded = encode_operation(operation, operation_limits())
  assert_eq(
    encoded, "<get-config xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><source><running/></source></get-config>",
  )
  let reparsed = decode_operation(
    { name: "constructed.xml", text: encoded, },
    operation_limits(),
  )
  assert_true(operation.semantic_eq(reparsed))
  let outcome = Ok(require_device_execution(operation)) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("offline codec must not report device execution")
    Err(error) => {
      assert_eq(error.diagnostic().code, OfflineExecutionUnavailable)
      assert_eq(
        operation_context(error.diagnostic(), "operation"),
        Some("get-config"),
      )
    }
  }
}

///|
test "root default and nested explicit edit operations remain distinct" {
  let operation = parse_operation(
    request_operation_element(
      "nested-replace", "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom\"><child nc:operation=\"replace\"/></top></config></edit-config></rpc>",
    ),
  )
  match operation {
    EditConfig(value) => {
      assert_eq(value.root_operation(), Merge)
      assert_eq(value.edit_operation(), Replace)
    }
    _ => fail("expected edit-config")
  }
}

///|
test "duplicate optional fields invalid options and empty URL are rejected" {
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get><filter/><filter/></get></rpc>",
    NetconfOperationIncomplete,
    Some("duplicate:filter"),
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><default-operation>upsert</default-operation><config/></edit-config></rpc>",
    NetconfOperationUnsupported,
    None,
  )
  expect_operation_xml_failure(
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><copy-config><target><url/></target><source><running/></source></copy-config></rpc>",
    NetconfOperationIncomplete,
    Some("target:url"),
  )
}

///|
test "named datastore extensions retain their qualified XML name offline" {
  let name = @xml.XmlName::make("urn:custom:datastore", "backup")
  let operation = Operation::DeleteConfig({ target: Named(name), })
  let encoded = encode_operation(operation, operation_limits())
  assert_true(encoded.contains("xmlns=\"urn:custom:datastore\""))
  let reparsed = decode_operation(
    { name: "named-datastore.xml", text: encoded, },
    operation_limits(),
  )
  assert_true(operation.semantic_eq(reparsed))
  assert_eq(operation_target(reparsed), Some("backup"))
}

///|
test "operation encoder enforces output limits" {
  let outcome = Ok(
    encode_operation(Operation::Get({ filter: None, }), {
      ..operation_limits(),
      max_output_chars: 8,
    }),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("oversized operation output must fail")
    Err(error) => {
      assert_eq(error.diagnostic().code, InputLimitExceeded)
      assert_eq(
        operation_context(error.diagnostic(), "item"),
        Some("output_chars"),
      )
    }
  }
}
