// Generated from committed NETCONF fixtures; do not edit case data here.

///|
test "custom-netconf-frame-count-limit message codec" {
  run_netconf_failure(
    "custom-netconf-frame-count-limit",
    "<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>urn:ietf:params:netconf:base:1.1</capability></capabilities><session-id>1</session-id></hello>\n]]>]]>\n<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>urn:ietf:params:netconf:base:1.1</capability></capabilities><session-id>2</session-id></hello>\n]]>]]>\n<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>urn:ietf:params:netconf:base:1.1</capability></capabilities><session-id>3</session-id></hello>\n]]>]]>",
    "INPUT_LIMIT_EXCEEDED",
    [("item", "frames"), ("actual", "3"), ("limit", "2")],
    false,
  )
}

///|
test "custom-netconf-error-count-limit message codec" {
  run_netconf_failure(
    "custom-netconf-error-count-limit",
    "<rpc-reply message-id=\"limit-errors\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><rpc-error><error-type>application</error-type><error-tag>operation-failed</error-tag><error-severity>error</error-severity></rpc-error><rpc-error><error-type>application</error-type><error-tag>invalid-value</error-tag><error-severity>error</error-severity></rpc-error><rpc-error><error-type>application</error-type><error-tag>data-missing</error-tag><error-severity>warning</error-severity></rpc-error></rpc-reply>\n]]>]]>",
    "INPUT_LIMIT_EXCEEDED",
    [("item", "rpc_errors"), ("actual", "3"), ("limit", "2")],
    false,
  )
}

///|
test "custom-netconf-empty-capabilities message codec" {
  run_netconf_failure(
    "custom-netconf-empty-capabilities",
    "<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities></capabilities><session-id>1</session-id></hello>\n]]>]]>",
    "NETCONF_CAPABILITY_ERROR",
    [("path", "/hello/capabilities"), ("declared_count", "0")],
    false,
  )
}

///|
test "custom-netconf-reordered-capabilities message codec" {
  let messages = run_netconf_success(
    "custom-netconf-reordered-capabilities",
    "<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>urn:ietf:params:netconf:base:1.1</capability><capability>urn:ietf:params:netconf:capability:candidate:1.0</capability><capability>urn:ietf:params:netconf:capability:startup:1.0</capability></capabilities></hello>\n]]>]]>\n<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>urn:ietf:params:netconf:capability:startup:1.0</capability><capability>urn:ietf:params:netconf:base:1.1</capability><capability>urn:ietf:params:netconf:capability:writable-running:1.0</capability></capabilities></hello>\n]]>]]>",
    ["hello", "hello"],
    "success",
  )
  assert_common(messages, [
    "urn:ietf:params:netconf:base:1.1", "urn:ietf:params:netconf:capability:startup:1.0",
  ])
}

///|
test "custom-netconf-consecutive-frames message codec" {
  let messages = run_netconf_success(
    "custom-netconf-consecutive-frames",
    "<rpc message-id=\"alpha\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get/></rpc>\n]]>]]>\n<rpc-reply message-id=\"alpha\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><data/></rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["alpha", "alpha"])
}

///|
test "custom-netconf-missing-delimiter message codec" {
  run_netconf_failure(
    "custom-netconf-missing-delimiter",
    "<rpc message-id=\"missing-frame-end\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><close-session/></rpc>",
    "NETCONF_FRAME_TRUNCATED",
    [("frame_index", "0"), ("reason", "missing_classic_delimiter")],
    false,
  )
}

///|
test "custom-netconf-message-id-missing message codec" {
  run_netconf_failure(
    "custom-netconf-message-id-missing",
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get/></rpc>\n]]>]]>",
    "NETCONF_MESSAGE_ID_ERROR",
    [
      ("message_type", "rpc"),
      ("request_message_id", "<missing>"),
      ("reason", "missing"),
    ],
    false,
  )
}

///|
test "custom-netconf-message-id-mismatch message codec" {
  run_netconf_failure(
    "custom-netconf-message-id-mismatch",
    "<rpc message-id=\"001\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get/></rpc>\n]]>]]>\n<rpc-reply message-id=\"1\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><data/></rpc-reply>\n]]>]]>",
    "NETCONF_MESSAGE_ID_ERROR",
    [
      ("request_message_id", "001"),
      ("reply_message_id", "1"),
      ("reason", "mismatch"),
    ],
    true,
  )
}

///|
test "custom-operation-get-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-get-round-trip",
    "<rpc message-id=\"op-get\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get><filter type=\"subtree\"><top xmlns=\"urn:custom:config\"><name/></top></filter></get></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["op-get"])
}

///|
test "custom-operation-get-config-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-get-config-round-trip",
    "<rpc message-id=\"op-get-config\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get-config><source><running/></source><filter type=\"subtree\"><top xmlns=\"urn:custom:config\"/></filter></get-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["op-get-config"])
}

///|
test "custom-operation-edit-merge-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-edit-merge-round-trip",
    "<rpc message-id=\"op-merge\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"merge\"><name>merge</name></top></config></edit-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["op-merge"])
}

///|
test "custom-operation-edit-replace-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-edit-replace-round-trip",
    "<rpc message-id=\"op-replace\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><candidate/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"replace\"><name>replace</name></top></config></edit-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["op-replace"])
}

///|
test "custom-operation-edit-create-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-edit-create-round-trip",
    "<rpc message-id=\"op-create\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"create\"><name>create</name></top></config></edit-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["op-create"])
}

///|
test "custom-operation-edit-delete-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-edit-delete-round-trip",
    "<rpc message-id=\"op-delete\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><candidate/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"delete\"><name>delete</name></top></config></edit-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["op-delete"])
}

///|
test "custom-operation-copy-config-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-copy-config-round-trip",
    "<rpc message-id=\"op-copy\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><copy-config><target><startup/></target><source><running/></source></copy-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "copy-config")
  assert_message_ids(messages, ["op-copy"])
}

///|
test "custom-operation-delete-config-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-delete-config-round-trip",
    "<rpc message-id=\"op-delete-config\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><delete-config><target><startup/></target></delete-config></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "delete-config")
  assert_message_ids(messages, ["op-delete-config"])
}

///|
test "custom-operation-lock-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-lock-round-trip",
    "<rpc message-id=\"op-lock\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><lock><target><running/></target></lock></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "lock")
  assert_message_ids(messages, ["op-lock"])
}

///|
test "custom-operation-unlock-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-unlock-round-trip",
    "<rpc message-id=\"op-unlock\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><unlock><target><candidate/></target></unlock></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "unlock")
  assert_message_ids(messages, ["op-unlock"])
}

///|
test "custom-operation-close-session-round-trip message codec" {
  let messages = run_netconf_success(
    "custom-operation-close-session-round-trip",
    "<rpc message-id=\"op-close\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><close-session/></rpc>\n]]>]]>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "close-session")
  assert_message_ids(messages, ["op-close"])
}

///|
test "custom-operation-edit-invalid-enum message codec" {
  run_netconf_failure(
    "custom-operation-edit-invalid-enum",
    "<rpc message-id=\"op-invalid\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"upsert\"><name>invalid</name></top></config></edit-config></rpc>\n]]>]]>",
    "EDIT_CONFIG_OPERATION_INVALID",
    [
      ("operation", "edit-config"),
      ("edit_operation", "upsert"),
      ("path", "/rpc/edit-config/config/top"),
    ],
    false,
  )
}

///|
test "custom-rpc-error-all-fields message codec" {
  let messages = run_netconf_success(
    "custom-rpc-error-all-fields",
    "<rpc-reply message-id=\"err-full\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:ex=\"urn:custom:error\"><rpc-error><error-type>application</error-type><error-tag>data-missing</error-tag><error-severity>warning</error-severity><error-app-tag>custom-warning</error-app-tag><error-path>/ex:root/ex:value</error-path><error-message xml:lang=\"zh-CN\">值缺失</error-message><error-info><ex:detail ex:code=\"E001\"><ex:field>value</ex:field></ex:detail></error-info></rpc-error></rpc-reply>\n]]>]]>",
    ["rpc-reply"],
    "protocol_error",
  )
  assert_message_ids(messages, ["err-full"])
  let errors = all_errors(messages)
  assert_eq(errors.length(), 1)
  assert_error_fields(errors[0], [
    ("error_type", "application"),
    ("error_tag", "data-missing"),
    ("error_severity", "warning"),
    ("error_app_tag", "custom-warning"),
    ("error_path", "/ex:root/ex:value"),
  ])
  assert_error_message(errors[0], "值缺失", Some("zh-CN"))
  assert_error_info_detail(
    errors[0],
    "detail",
    "urn:custom:error",
    "E001",
    "field",
    "value",
  )
}

///|
test "custom-rpc-error-multiple-order message codec" {
  let messages = run_netconf_success(
    "custom-rpc-error-multiple-order",
    "<rpc-reply message-id=\"err-order\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><rpc-error><error-type>transport</error-type><error-tag>access-denied</error-tag><error-severity>error</error-severity></rpc-error><rpc-error><error-type>rpc</error-type><error-tag>operation-failed</error-tag><error-severity>warning</error-severity></rpc-error><rpc-error><error-type>protocol</error-type><error-tag>invalid-value</error-tag><error-severity>error</error-severity></rpc-error><rpc-error><error-type>application</error-type><error-tag>data-missing</error-tag><error-severity>error</error-severity></rpc-error></rpc-reply>\n]]>]]>",
    ["rpc-reply"],
    "protocol_error",
  )
  assert_message_ids(messages, ["err-order"])
  let errors = all_errors(messages)
  assert_eq(errors.length(), 4)
  assert_error_strings(errors, "error_tags", [
    "access-denied", "operation-failed", "invalid-value", "data-missing",
  ])
  assert_error_strings(errors, "error_types", [
    "transport", "rpc", "protocol", "application",
  ])
  assert_error_strings(errors, "error_severities", [
    "error", "warning", "error", "error",
  ])
}

///|
test "custom-rpc-error-type-invalid message codec" {
  run_netconf_failure(
    "custom-rpc-error-type-invalid",
    "<rpc-reply message-id=\"err-type\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><rpc-error><error-type>network</error-type><error-tag>operation-failed</error-tag><error-severity>error</error-severity></rpc-error></rpc-reply>\n]]>]]>",
    "RPC_ERROR_ENUM_INVALID",
    [("field", "error-type"), ("value", "network"), ("error_index", "0")],
    false,
  )
}

///|
test "custom-rpc-error-severity-invalid message codec" {
  run_netconf_failure(
    "custom-rpc-error-severity-invalid",
    "<rpc-reply message-id=\"err-severity\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><rpc-error><error-type>application</error-type><error-tag>operation-failed</error-tag><error-severity>fatal</error-severity></rpc-error></rpc-reply>\n]]>]]>",
    "RPC_ERROR_ENUM_INVALID",
    [("field", "error-severity"), ("value", "fatal"), ("error_index", "0")],
    false,
  )
}

///|
test "rfc6241-e-1-1-lock-candidate message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-1-lock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><candidate/></target></lock>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "lock")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-1-lock-running message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-1-lock-running",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><running/></target></lock>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "lock")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-2-copy-config-checkpoint message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-2-copy-config-checkpoint",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><url>file://checkpoint.conf</url></target>\n    <source><running/></source>\n  </copy-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "copy-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-3-edit-config-candidate message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-3-edit-config-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><candidate/></target>\n    <config>\n      <!-- place incoming configuration changes here -->\n    </config>\n  </edit-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-4-edit-config-running message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-4-edit-config-running",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config>\n      <!-- place incoming configuration changes here -->\n    </config>\n  </edit-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-6-copy-config-startup message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-6-copy-config-startup",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><startup/></target>\n    <source><running/></source>\n  </copy-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "copy-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-7-unlock-candidate message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-7-unlock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><candidate/></target></unlock>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "unlock")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-e-1-7-unlock-running message codec" {
  let messages = run_netconf_success(
    "rfc6241-e-1-7-unlock-running",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><running/></target></unlock>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "unlock")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-edit-config-error message codec" {
  let messages = run_netconf_success(
    "rfc6241-edit-config-error",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config><top xmlns=\"http://example.com/schema/1.2/config\"><interface><name>Ethernet0/0</name><mtu>1500</mtu></interface></top></config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <rpc-error>\n    <error-type>application</error-type>\n    <error-tag>invalid-value</error-tag>\n    <error-severity>error</error-severity>\n    <error-app-tag>mtu-out-of-range</error-app-tag>\n    <error-path xmlns:t=\"http://example.com/schema/1.2/config\">/t:top/t:interface[t:name=\"Ethernet0/0\"]/t:mtu</error-path>\n    <error-message xml:lang=\"en\">MTU value 25000 is not within range 256..9192</error-message>\n    <error-info><t:bad-element xmlns:t=\"http://example.com/schema/1.2/config\">mtu</t:bad-element><t:bad-value xmlns:t=\"http://example.com/schema/1.2/config\">25000</t:bad-value></error-info>\n  </rpc-error>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "protocol_error",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101", "101"])
  let errors = all_errors(messages)
  assert_eq(errors.length(), 1)
  assert_error_fields(errors[0], [
    ("error_type", "application"),
    ("error_tag", "invalid-value"),
    ("error_severity", "error"),
    ("error_app_tag", "mtu-out-of-range"),
    ("error_path", "/t:top/t:interface[t:name=\"Ethernet0/0\"]/t:mtu"),
  ])
  assert_error_message(
    errors[0],
    "MTU value 25000 is not within range 256..9192",
    Some("en"),
  )
  assert_error_info(
    errors[0],
    "bad-element",
    "http://example.com/schema/1.2/config",
    "mtu",
  )
}

///|
test "rfc6241-get-config message codec" {
  let messages = run_netconf_success(
    "rfc6241-get-config",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\"><users/></top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name><type>superuser</type><full-name>Charlie Root</full-name><company-info><dept>1</dept><id>1</id></company-info></user>\n        <!-- additional <user> elements appear here... -->\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-hello message codec" {
  let messages = run_netconf_success(
    "rfc6241-hello",
    "<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <capabilities>\n    <capability>urn:ietf:params:netconf:base:1.1</capability>\n    <capability>urn:ietf:params:netconf:capability:startup:1.0</capability>\n    <capability>http://example.net/router/2.3/myfeature</capability>\n  </capabilities>\n  <session-id>4</session-id>\n</hello>\n]]>]]>",
    ["hello"],
    "success",
  )
  assert_hello(
    messages,
    [
      "urn:ietf:params:netconf:base:1.1", "urn:ietf:params:netconf:capability:startup:1.0",
      "http://example.net/router/2.3/myfeature",
    ],
    Some("4"),
  )
}

///|
test "rfc6241-s4-1-get-no-parameters message codec" {
  let messages = run_netconf_success(
    "rfc6241-s4-1-get-no-parameters",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get/>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s4-2-get-user-id-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s4-2-get-user-id-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:ex=\"http://example.net/content/1.0\" ex:user-id=\"fred\">\n  <get/>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:ex=\"http://example.net/content/1.0\" ex:user-id=\"fred\">\n  <data>\n    <!-- contents here... -->\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s4-3-missing-message-id-reply message codec" {
  let messages = run_netconf_success(
    "rfc6241-s4-3-missing-message-id-reply",
    "<rpc-reply xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <rpc-error>\n    <error-type>rpc</error-type>\n    <error-tag>missing-attribute</error-tag>\n    <error-severity>error</error-severity>\n    <error-info>\n      <bad-attribute>message-id</bad-attribute>\n      <bad-element>rpc</bad-element>\n    </error-info>\n  </rpc-error>\n</rpc-reply>",
    ["rpc-reply"],
    "protocol_error",
  )
  let errors = all_errors(messages)
  assert_error_strings(errors, "error_tags", ["missing-attribute"])
}

///|
test "rfc6241-s4-3-missing-message-id-request message codec" {
  run_netconf_failure(
    "rfc6241-s4-3-missing-message-id-request",
    "<rpc xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source>\n      <running/>\n    </source>\n  </get-config>\n</rpc>",
    "NETCONF_MESSAGE_ID_ERROR",
    [],
    false,
  )
}

///|
test "rfc6241-s4-3-multiple-errors message codec" {
  let messages = run_netconf_success(
    "rfc6241-s4-3-multiple-errors",
    "<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <rpc-error>\n    <error-type>application</error-type>\n    <error-tag>invalid-value</error-tag>\n    <error-severity>error</error-severity>\n    <error-path xmlns:t=\"http://example.com/schema/1.2/config\">/t:top/t:interface[t:name=\"Ethernet0/0\"]/t:mtu</error-path>\n    <error-message xml:lang=\"en\">MTU value 25000 is not within range 256..9192</error-message>\n  </rpc-error>\n  <rpc-error>\n    <error-type>application</error-type>\n    <error-tag>invalid-value</error-tag>\n    <error-severity>error</error-severity>\n    <error-path xmlns:t=\"http://example.com/schema/1.2/config\">/t:top/t:interface[t:name=\"Ethernet1/0\"]/t:address/t:name</error-path>\n    <error-message xml:lang=\"en\">Invalid IP address for interface Ethernet1/0</error-message>\n  </rpc-error>\n</rpc-reply>",
    ["rpc-reply"],
    "protocol_error",
  )
  assert_message_ids(messages, ["101"])
  let errors = all_errors(messages)
  assert_eq(errors.length(), 2)
  assert_error_strings(errors, "error_tags", ["invalid-value", "invalid-value"])
}

///|
test "rfc6241-s4-4-ok message codec" {
  let messages = run_netconf_success(
    "rfc6241-s4-4-ok",
    "<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>",
    ["rpc-reply"],
    "success",
  )
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s6-2-1-namespace-filter message codec" {
  run_filter_success(
    "rfc6241-s6-2-1-namespace-filter", "<filter type=\"subtree\">\n  <top xmlns=\"http://example.com/schema/1.2/config\"/>\n</filter>",
    "subtree",
  )
}

///|
test "rfc6241-s6-2-2-attribute-filter message codec" {
  run_filter_success(
    "rfc6241-s6-2-2-attribute-filter", "<filter type=\"subtree\">\n  <t:top xmlns:t=\"http://example.com/schema/1.2/config\">\n    <t:interfaces>\n      <t:interface t:ifName=\"eth0\"/>\n    </t:interfaces>\n  </t:top>\n</filter>",
    "subtree",
  )
}

///|
test "rfc6241-s6-2-3-containment-filter message codec" {
  run_filter_success(
    "rfc6241-s6-2-3-containment-filter", "<filter type=\"subtree\">\n  <top xmlns=\"http://example.com/schema/1.2/config\">\n    <users/>\n  </top>\n</filter>",
    "subtree",
  )
}

///|
test "rfc6241-s6-2-4-selection-filter message codec" {
  run_filter_success(
    "rfc6241-s6-2-4-selection-filter", "<filter type=\"subtree\">\n  <top xmlns=\"http://example.com/schema/1.2/config\">\n    <users/>\n  </top>\n</filter>",
    "subtree",
  )
}

///|
test "rfc6241-s6-2-5-content-match-filter message codec" {
  run_filter_success(
    "rfc6241-s6-2-5-content-match-filter", "<filter type=\"subtree\">\n  <top xmlns=\"http://example.com/schema/1.2/config\">\n    <users>\n      <user>\n        <name>fred</name>\n      </user>\n    </users>\n  </top>\n</filter>",
    "subtree",
  )
}

///|
test "rfc6241-s6-4-1-no-filter-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-1-no-filter-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get/>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <!-- ... entire set of data returned ... -->\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-2-empty-filter-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-2-empty-filter-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n    </filter>\n  </get>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-3-users-subtree-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-3-users-subtree-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\"><users/></top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name><type>superuser</type><full-name>Charlie Root</full-name><company-info><dept>1</dept><id>1</id></company-info></user>\n        <user><name>fred</name><type>admin</type><full-name>Fred Flintstone</full-name><company-info><dept>2</dept><id>2</id></company-info></user>\n        <user><name>barney</name><type>admin</type><full-name>Barney Rubble</full-name><company-info><dept>2</dept><id>3</id></company-info></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-3-users-user-request message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-3-users-user-request",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user/></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s6-4-4-names-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-4-names-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user><name/></user></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name></user>\n        <user><name>fred</name></user>\n        <user><name>barney</name></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-5-one-user-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-5-one-user-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user><name>fred</name></user></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>fred</name><type>admin</type><full-name>Fred Flintstone</full-name><company-info><dept>2</dept><id>2</id></company-info></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-6-user-elements-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-6-user-elements-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user><name>fred</name><type/><full-name/></user></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>fred</name><type>admin</type><full-name>Fred Flintstone</full-name></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-7-multiple-subtrees-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-7-multiple-subtrees-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users>\n          <user><name>root</name><company-info/></user>\n          <user><name>fred</name><company-info><id/></company-info></user>\n          <user><name>barney</name><type>superuser</type><company-info><dept/></company-info></user>\n        </users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name><company-info><dept>1</dept><id>1</id></company-info></user>\n        <user><name>fred</name><company-info><id>2</id></company-info></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-8-attribute-name-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-8-attribute-name-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n      <t:top xmlns:t=\"http://example.com/schema/1.2/stats\">\n        <t:interfaces><t:interface t:ifName=\"eth0\"/></t:interfaces>\n      </t:top>\n    </filter>\n  </get>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <t:top xmlns:t=\"http://example.com/schema/1.2/stats\">\n      <t:interfaces>\n        <t:interface t:ifName=\"eth0\"><t:ifInOctets>45621</t:ifInOctets><t:ifOutOctets>774344</t:ifOutOctets></t:interface>\n      </t:interfaces>\n    </t:top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s6-4-8-child-name-request message codec" {
  let messages = run_netconf_success(
    "rfc6241-s6-4-8-child-name-request",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/stats\">\n        <interfaces><interface><ifName>eth0</ifName></interface></interfaces>\n      </top>\n    </filter>\n  </get>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s7-2-edit-config-delete-interface-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-2-edit-config-delete-interface-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <default-operation>none</default-operation>\n    <config xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface xc:operation=\"delete\"><name>Ethernet0/0</name></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-2-edit-config-delete-ospf-interface-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-2-edit-config-delete-ospf-interface-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <default-operation>none</default-operation>\n    <config xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <protocols><ospf><area><name>0.0.0.0</name><interfaces><interface xc:operation=\"delete\"><name>192.0.2.4</name></interface></interfaces></area></ospf></protocols>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-2-edit-config-replace-interface-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-2-edit-config-replace-interface-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface xc:operation=\"replace\"><name>Ethernet0/0</name><mtu>1500</mtu><address><name>192.0.2.4</name><prefix-length>24</prefix-length></address></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-2-edit-config-set-mtu-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-2-edit-config-set-mtu-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config>\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface><name>Ethernet0/0</name><mtu>1500</mtu></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-3-copy-config-url-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-3-copy-config-url-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><running/></target>\n    <source><url>https://user:password@example.com/cfg/new.txt</url></source>\n  </copy-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "copy-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-4-delete-config-startup-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-4-delete-config-startup-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <delete-config>\n    <target><startup/></target>\n  </delete-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "delete-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-5-lock-denied-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-5-lock-denied-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><running/></target></lock>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <rpc-error> <!-- lock failed -->\n    <error-type>protocol</error-type>\n    <error-tag>lock-denied</error-tag>\n    <error-severity>error</error-severity>\n    <error-message>Lock failed, lock is already held</error-message>\n    <error-info>\n      <session-id>454</session-id>\n      <!-- lock is held by NETCONF session 454 -->\n    </error-info>\n  </rpc-error>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "protocol_error",
  )
  assert_request_operation(messages, "lock")
  assert_message_ids(messages, ["101", "101"])
  let errors = all_errors(messages)
  assert_error_strings(errors, "error_tags", ["lock-denied"])
}

///|
test "rfc6241-s7-5-lock-success-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-5-lock-success-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><running/></target></lock>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/> <!-- lock succeeded -->\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "lock")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-6-unlock-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-6-unlock-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><running/></target></unlock>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "unlock")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-7-get-stats-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-7-get-stats-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/stats\">\n        <interfaces><interface><ifName>eth0</ifName></interface></interfaces>\n      </top>\n    </filter>\n  </get>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/stats\">\n      <interfaces><interface><ifName>eth0</ifName><ifInOctets>45621</ifInOctets><ifOutOctets>774344</ifOutOctets></interface></interfaces>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s7-8-close-session-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s7-8-close-session-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <close-session/>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "close-session")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s8-3-5-1-get-config-candidate message codec" {
  let messages = run_netconf_success(
    "rfc6241-s8-3-5-1-get-config-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><candidate/></source>\n  </get-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s8-3-5-2-lock-candidate message codec" {
  let messages = run_netconf_success(
    "rfc6241-s8-3-5-2-lock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><candidate/></target></lock>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "lock")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s8-3-5-2-unlock-candidate message codec" {
  let messages = run_netconf_success(
    "rfc6241-s8-3-5-2-unlock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><candidate/></target></unlock>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "unlock")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s8-5-5-1-edit-config-rollback-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s8-5-5-1-edit-config-rollback-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <error-option>rollback-on-error</error-option>\n    <config>\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface><name>Ethernet0/0</name><mtu>100000</mtu></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "edit-config")
  assert_message_ids(messages, ["101", "101"])
}

///|
test "rfc6241-s8-7-5-1-copy-config-startup message codec" {
  let messages = run_netconf_success(
    "rfc6241-s8-7-5-1-copy-config-startup",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><startup/></target>\n    <source><running/></source>\n  </copy-config>\n</rpc>",
    ["rpc"],
    "success",
  )
  assert_request_operation(messages, "copy-config")
  assert_message_ids(messages, ["101"])
}

///|
test "rfc6241-s8-9-5-1-get-config-xpath-exchange message codec" {
  let messages = run_netconf_success(
    "rfc6241-s8-9-5-1-get-config-xpath-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <!-- get the user named fred -->\n    <filter xmlns:t=\"http://example.com/schema/1.2/config\" type=\"xpath\" select=\"/t:top/t:users/t:user[t:name='fred']\"/>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users><user><name>fred</name><company-info><id>2</id></company-info></user></users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    ["rpc", "rpc-reply"],
    "success",
  )
  assert_request_operation(messages, "get-config")
  assert_message_ids(messages, ["101", "101"])
}
