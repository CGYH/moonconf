///|
fn netconf_limits() -> @profile.ProcessingLimits {
  @profile.ProcessingLimits::default()
}

///|
fn netconf_context(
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
fn message_type(message : NetconfMessage) -> String {
  match message {
    Hello(_) => "hello"
    Rpc(_) => "rpc"
    RpcReply(_) => "rpc-reply"
  }
}

///|
fn first_request(messages : Array[NetconfMessage]) -> Rpc raise {
  for message in messages {
    match message {
      Rpc(rpc) => return rpc
      _ => ()
    }
  }
  fail("missing rpc request")
}

///|
fn first_reply(messages : Array[NetconfMessage]) -> RpcReply raise {
  for message in messages {
    match message {
      RpcReply(reply) => return reply
      _ => ()
    }
  }
  fail("missing rpc reply")
}

///|
fn all_errors(messages : Array[NetconfMessage]) -> Array[RpcError] {
  let result : Array[RpcError] = []
  for message in messages {
    match message {
      RpcReply(reply) =>
        for error in reply.errors {
          result.push(error)
        }
      _ => ()
    }
  }
  result
}

///|
fn decode_fixture_messages(
  case_id : String,
  input : String,
  limits : @profile.ProcessingLimits,
) -> Array[NetconfMessage] raise @diagnostic.MoonconfError {
  if input.contains(CLASSIC_DELIMITER) ||
    case_id == "custom-netconf-missing-delimiter" ||
    looks_chunked(input) {
    return decode_frames({ name: case_id, text: input, }, limits)
  }
  let document = @xml.parse_xml({ name: case_id, text: input, }, limits)
  [parse_message_element(document.root, limits)]
}

///|
fn run_filter_success(
  case_id : String,
  input : String,
  expected_type : String,
) -> Unit raise {
  let filter = @xml.parse_xml({ name: case_id, text: input, }, netconf_limits()).root
  assert_eq(filter.name.local_name, "filter")
  assert_eq(filter.attribute("type").unwrap().value, expected_type)
  let encoded = @xml.encode_element(
    @operation.ensure_namespaces(filter, []),
    netconf_limits(),
  )
  let reparsed = @xml.parse_xml(
      { name: case_id + ".roundtrip", text: encoded, },
      netconf_limits(),
    ).root
  assert_true(@operation.xml_semantic_equal(filter, reparsed))
}

///|
fn run_netconf_success(
  case_id : String,
  input : String,
  types : Array[String],
  status : String,
) -> Array[NetconfMessage] raise {
  let messages = decode_fixture_messages(case_id, input, netconf_limits())
  assert_eq(messages.length(), types.length())
  for index in 0..<messages.length() {
    assert_eq(message_type(messages[index]), types[index])
  }
  let errors = all_errors(messages)
  if status == "protocol_error" {
    assert_true(errors.length() > 0)
  } else {
    assert_eq(errors.length(), 0)
  }
  let mut has_exchange = false
  for message in messages {
    if message is Rpc(_) {
      has_exchange = true
    }
  }
  if has_exchange && types.contains("rpc-reply") {
    associate_reply(first_request(messages), first_reply(messages)) |> ignore
  }
  for message in messages {
    let encoded = encode_frame(message, netconf_limits())
    assert_true(encoded.has_suffix(CLASSIC_DELIMITER))
    let reparsed = decode_frame(
      { name: case_id + ".roundtrip", text: encoded, },
      netconf_limits(),
    )
    assert_true(message.semantic_eq(reparsed))
    assert_eq(encode_frame(reparsed, netconf_limits()), encoded)
  }
  messages
}

///|
fn assert_hello(
  messages : Array[NetconfMessage],
  capabilities : Array[String],
  session_id : String?,
) -> Unit raise {
  match messages[0] {
    Hello(hello) => {
      assert_eq(hello.capabilities, capabilities)
      assert_eq(hello.session_id, session_id)
    }
    _ => fail("expected hello")
  }
}

///|
fn assert_common(
  messages : Array[NetconfMessage],
  expected : Array[String],
) -> Unit raise {
  match (messages[0], messages[1]) {
    (Hello(left), Hello(right)) =>
      assert_eq(common_capabilities(left, right), expected)
    _ => fail("expected two hello messages")
  }
}

///|
fn assert_request_operation(
  messages : Array[NetconfMessage],
  expected : String,
) -> Unit raise {
  assert_eq(first_request(messages).operation.name(), expected)
}

///|
fn assert_message_ids(
  messages : Array[NetconfMessage],
  expected : Array[String],
) -> Unit raise {
  let actual : Array[String] = []
  for message in messages {
    match message {
      Rpc(rpc) => actual.push(rpc.message_id)
      RpcReply(reply) =>
        actual.push(
          match reply.message_id {
            Some(value) => value
            None => "<missing>"
          },
        )
      Hello(_) => ()
    }
  }
  assert_eq(actual, expected)
}

///|
fn assert_error_strings(
  errors : Array[RpcError],
  field : String,
  expected : Array[String],
) -> Unit raise {
  let actual : Array[String] = []
  for error in errors {
    actual.push(
      match field {
        "error_tags" => error.error_tag
        "error_types" => error_type_text(error.error_type)
        "error_severities" => severity_text(error.severity)
        _ => fail("unknown error list field: " + field)
      },
    )
  }
  assert_eq(actual, expected)
}

///|
fn assert_error_fields(
  error : RpcError,
  fields : Array[(String, String)],
) -> Unit raise {
  for field in fields {
    match field.0 {
      "error_type" => assert_eq(error_type_text(error.error_type), field.1)
      "error_tag" => assert_eq(error.error_tag, field.1)
      "error_severity" => assert_eq(severity_text(error.severity), field.1)
      "error_app_tag" => assert_eq(error.app_tag, Some(field.1))
      "error_path" => assert_eq(error.path, Some(field.1))
      _ => fail("unknown error field: " + field.0)
    }
  }
}

///|
fn assert_error_message(
  error : RpcError,
  text : String,
  language : String?,
) -> Unit raise {
  let message = error.message.unwrap()
  assert_eq(message.text, text)
  assert_eq(message.language, language)
}

///|
fn assert_error_info(
  error : RpcError,
  root : String,
  namespace_uri : String,
  text : String,
) -> Unit raise {
  let info = error.info.unwrap().element_children()[0]
  assert_eq(info.name.local_name, root)
  assert_eq(info.name.namespace_uri, namespace_uri)
  assert_eq(info.text_content(), text)
}

///|
fn assert_error_info_detail(
  error : RpcError,
  root : String,
  namespace_uri : String,
  code : String,
  field : String,
  value : String,
) -> Unit raise {
  let info = error.info.unwrap().element_children()[0]
  assert_eq(info.name.local_name, root)
  assert_eq(info.name.namespace_uri, namespace_uri)
  assert_eq(info.attribute("code").unwrap().value, code)
  assert_eq(info.element_children()[0].name.local_name, field)
  assert_eq(info.element_children()[0].text_content(), value)
}

///|
fn run_netconf_failure(
  case_id : String,
  input : String,
  expected_code : String,
  fields : Array[(String, String)],
  mismatch : Bool,
) -> Unit raise {
  if mismatch {
    let messages = decode_frames(
      { name: case_id, text: input, },
      netconf_limits(),
    )
    let request = first_request(messages)
    let reply = first_reply(messages)
    let outcome = Ok(associate_reply(request, reply)) catch {
      error => Err(error)
    }
    match outcome {
      Ok(_) => fail("expected message-id mismatch")
      Err(error) => {
        assert_eq(error.diagnostic().code.as_string(), expected_code)
        for field in fields {
          assert_eq(netconf_context(error.diagnostic(), field.0), Some(field.1))
        }
      }
    }
    return
  }
  let limits = if case_id == "custom-netconf-frame-count-limit" {
    { ..netconf_limits(), max_frames: 2, }
  } else if case_id == "custom-netconf-error-count-limit" {
    { ..netconf_limits(), max_errors: 2, }
  } else {
    netconf_limits()
  }
  let outcome = Ok(decode_fixture_messages(case_id, input, limits)) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("expected NETCONF local failure: " + case_id)
    Err(error) => {
      assert_eq(error.diagnostic().code.as_string(), expected_code)
      for field in fields {
        assert_eq(netconf_context(error.diagnostic(), field.0), Some(field.1))
      }
    }
  }
}

///|
test "empty input chunked framing and trailing garbage fail explicitly" {
  let empty = Ok(decode_frame({ name: "empty", text: "", }, netconf_limits())) catch {
    error => Err(error)
  }
  match empty {
    Ok(_) => fail("decode_frame must reject an empty stream")
    Err(error) => assert_eq(error.diagnostic().code, NetconfFrameTruncated)
  }
  run_netconf_failure(
    "chunked",
    "\n#4\n<ok/>\n##\n",
    "NETCONF_FRAMING_UNSUPPORTED",
    [],
    false,
  )
  run_netconf_failure(
    "trailing",
    "<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>x</capability></capabilities></hello>]]>]]>garbage",
    "NETCONF_FRAME_TRUNCATED",
    [],
    false,
  )
}

///|
test "make_rpc rejects empty id and common capabilities allow empty intersection" {
  let outcome = Ok(make_rpc("", @operation.Operation::Get({ filter: None, }))) catch {
    error => Err(error)
  }
  match outcome {
    Ok(_) => fail("empty message-id must fail")
    Err(error) => assert_eq(error.diagnostic().code, NetconfMessageIdError)
  }
  let left = { capabilities: ["b", "a", "a"], session_id: None, }
  let right = { capabilities: ["c"], session_id: None, }
  assert_eq(common_capabilities(left, right), [])
}

///|
test "rpc-error missing required field is a local structural failure" {
  let input = "<rpc-reply xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><rpc-error><error-type>application</error-type><error-severity>error</error-severity></rpc-error></rpc-reply>]]>]]>"
  run_netconf_failure(
    "missing-error-tag",
    input,
    "RPC_ERROR_INCOMPLETE",
    [("missing_field", "error-tag"), ("error_index", "0")],
    false,
  )
}
