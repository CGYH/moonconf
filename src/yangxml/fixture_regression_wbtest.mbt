// Generated from the committed JSON fixtures; do not edit case data here.

///|
test "custom-type-string-normal" {
  let instance = run_fixture_success(
    "custom-type-string-normal",
    "leaf value { type string; }",
    "<value>hello &amp; moon</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["hello & moon"])
  assert_fixture_value_type(instance, "string")
}

///|
test "custom-type-string-invalid" {
  run_fixture_failure(
    "custom-type-string-invalid",
    "leaf value { type string; }",
    "<value>hello<nested/></value>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "string"), ("reason", "leaf_contains_element")],
  )
}

///|
test "custom-type-boolean-normal" {
  let instance = run_fixture_success(
    "custom-type-boolean-normal",
    "leaf value { type boolean; }",
    "<value>true</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["true"])
  assert_fixture_value_type(instance, "boolean")
}

///|
test "custom-type-boolean-invalid" {
  run_fixture_failure(
    "custom-type-boolean-invalid",
    "leaf value { type boolean; }",
    "<value>yes</value>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "boolean"), ("value", "yes")],
  )
}

///|
test "custom-type-enumeration-normal" {
  let instance = run_fixture_success(
    "custom-type-enumeration-normal",
    "leaf value { type enumeration { enum up; enum down; } }",
    "<value>up</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["up"])
  assert_fixture_value_type(instance, "enumeration")
}

///|
test "custom-type-enumeration-invalid" {
  run_fixture_failure(
    "custom-type-enumeration-invalid",
    "leaf value { type enumeration { enum up; enum down; } }",
    "<value>left</value>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "enumeration"), ("value", "left")],
  )
}

///|
test "custom-type-bits-normal" {
  let instance = run_fixture_success(
    "custom-type-bits-normal",
    "leaf value { type bits { bit read { position 0; } bit write { position 1; } } }",
    "<value>read write</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["read write"])
  assert_fixture_value_type(instance, "bits")
}

///|
test "custom-type-bits-invalid" {
  run_fixture_failure(
    "custom-type-bits-invalid",
    "leaf value { type bits { bit read { position 0; } bit write { position 1; } } }",
    "<value>read execute</value>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "bits"), ("value", "read execute"), ("unknown_bit", "execute")],
  )
}

///|
test "custom-type-decimal64-precision-normal" {
  let instance = run_fixture_success(
    "custom-type-decimal64-precision-normal",
    "leaf value { type decimal64 { fraction-digits 18; } }",
    "<value>0.123456789012345678</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["0.123456789012345678"])
  assert_fixture_value_type(instance, "decimal64")
}

///|
test "custom-type-decimal64-precision-invalid" {
  run_fixture_failure(
    "custom-type-decimal64-precision-invalid",
    "leaf value { type decimal64 { fraction-digits 18; } }",
    "<value>0.1234567890123456789</value>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "decimal64"),
      ("lexical", "0.1234567890123456789"),
      ("fraction_digits", "18"),
      ("actual_fraction_digits", "19"),
    ],
  )
}

///|
test "custom-type-binary-normal" {
  let instance = run_fixture_success(
    "custom-type-binary-normal",
    "leaf value { type binary; }",
    "<value>AP8=</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["AP8="])
  assert_fixture_value_type(instance, "binary")
}

///|
test "custom-type-binary-invalid" {
  run_fixture_failure(
    "custom-type-binary-invalid",
    "leaf value { type binary; }",
    "<value>A%</value>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "binary"), ("value", "A%")],
  )
}

///|
test "custom-type-leafref-normal" {
  run_fixture_success(
    "custom-type-leafref-normal",
    "container values { leaf id { type uint8; } leaf alias { type leafref { path \"../id\"; } } }",
    "<values><id>7</id><alias>7</alias></values>",
    None,
    None,
  )
  |> ignore
}

///|
test "custom-type-leafref-invalid" {
  run_fixture_failure(
    "custom-type-leafref-invalid",
    "container values { leaf id { type uint8; } leaf alias { type leafref { path \"../id\"; } } }",
    "<values><id>7</id><alias>x</alias></values>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "leafref"),
      ("path", "../id"),
      ("target_type", "uint8"),
      ("value", "x"),
    ],
  )
}

///|
test "custom-type-identityref-normal" {
  let instance = run_fixture_success(
    "custom-type-identityref-normal",
    "identity crypto; identity aes { base crypto; } leaf value { type identityref { base crypto; } }",
    "<value xmlns:c=\"urn:custom:identity\">c:aes</value>",
    None,
    None,
  )
  assert_fixture_values(instance, ["c:aes"])
  assert_fixture_value_type(instance, "identityref")
  assert_fixture_identity(instance, "urn:custom:identity", "aes")
}

///|
test "custom-type-identityref-invalid" {
  run_fixture_failure(
    "custom-type-identityref-invalid",
    "identity crypto; identity aes { base crypto; } leaf value { type identityref { base crypto; } }",
    "<value xmlns:c=\"urn:custom:identity\">c:unknown</value>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "identityref"),
      ("value", "c:unknown"),
      ("namespace_uri", "urn:custom:identity"),
    ],
  )
}

///|
test "custom-type-int8-bounds" {
  let instance = run_fixture_success(
    "custom-type-int8-bounds",
    "container values { leaf-list value { type int8; } }",
    "<values><value>-128</value><value>127</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["-128", "127"])
  assert_fixture_value_type(instance, "int8")
}

///|
test "custom-type-int8-underflow" {
  run_fixture_failure(
    "custom-type-int8-underflow",
    "container values { leaf-list value { type int8; } }",
    "<values><value>-129</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "int8"), ("value", "-129"), ("bound", "below_min")],
  )
}

///|
test "custom-type-int8-overflow" {
  run_fixture_failure(
    "custom-type-int8-overflow",
    "container values { leaf-list value { type int8; } }",
    "<values><value>128</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "int8"), ("value", "128"), ("bound", "above_max")],
  )
}

///|
test "custom-type-int16-bounds" {
  let instance = run_fixture_success(
    "custom-type-int16-bounds",
    "container values { leaf-list value { type int16; } }",
    "<values><value>-32768</value><value>32767</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["-32768", "32767"])
  assert_fixture_value_type(instance, "int16")
}

///|
test "custom-type-int16-underflow" {
  run_fixture_failure(
    "custom-type-int16-underflow",
    "container values { leaf-list value { type int16; } }",
    "<values><value>-32769</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "int16"), ("value", "-32769"), ("bound", "below_min")],
  )
}

///|
test "custom-type-int16-overflow" {
  run_fixture_failure(
    "custom-type-int16-overflow",
    "container values { leaf-list value { type int16; } }",
    "<values><value>32768</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "int16"), ("value", "32768"), ("bound", "above_max")],
  )
}

///|
test "custom-type-int32-bounds" {
  let instance = run_fixture_success(
    "custom-type-int32-bounds",
    "container values { leaf-list value { type int32; } }",
    "<values><value>-2147483648</value><value>2147483647</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["-2147483648", "2147483647"])
  assert_fixture_value_type(instance, "int32")
}

///|
test "custom-type-int32-underflow" {
  run_fixture_failure(
    "custom-type-int32-underflow",
    "container values { leaf-list value { type int32; } }",
    "<values><value>-2147483649</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "int32"), ("value", "-2147483649"), ("bound", "below_min")],
  )
}

///|
test "custom-type-int32-overflow" {
  run_fixture_failure(
    "custom-type-int32-overflow",
    "container values { leaf-list value { type int32; } }",
    "<values><value>2147483648</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "int32"), ("value", "2147483648"), ("bound", "above_max")],
  )
}

///|
test "custom-type-int64-bounds" {
  let instance = run_fixture_success(
    "custom-type-int64-bounds",
    "container values { leaf-list value { type int64; } }",
    "<values><value>-9223372036854775808</value><value>9223372036854775807</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, [
    "-9223372036854775808", "9223372036854775807",
  ])
  assert_fixture_value_type(instance, "int64")
}

///|
test "custom-type-int64-underflow" {
  run_fixture_failure(
    "custom-type-int64-underflow",
    "container values { leaf-list value { type int64; } }",
    "<values><value>-9223372036854775809</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "int64"),
      ("value", "-9223372036854775809"),
      ("bound", "below_min"),
    ],
  )
}

///|
test "custom-type-int64-overflow" {
  run_fixture_failure(
    "custom-type-int64-overflow",
    "container values { leaf-list value { type int64; } }",
    "<values><value>9223372036854775808</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "int64"),
      ("value", "9223372036854775808"),
      ("bound", "above_max"),
    ],
  )
}

///|
test "custom-type-uint8-bounds" {
  let instance = run_fixture_success(
    "custom-type-uint8-bounds",
    "container values { leaf-list value { type uint8; } }",
    "<values><value>0</value><value>255</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["0", "255"])
  assert_fixture_value_type(instance, "uint8")
}

///|
test "custom-type-uint8-underflow" {
  run_fixture_failure(
    "custom-type-uint8-underflow",
    "container values { leaf-list value { type uint8; } }",
    "<values><value>-1</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint8"), ("value", "-1"), ("bound", "below_min")],
  )
}

///|
test "custom-type-uint8-overflow" {
  run_fixture_failure(
    "custom-type-uint8-overflow",
    "container values { leaf-list value { type uint8; } }",
    "<values><value>256</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint8"), ("value", "256"), ("bound", "above_max")],
  )
}

///|
test "custom-type-uint16-bounds" {
  let instance = run_fixture_success(
    "custom-type-uint16-bounds",
    "container values { leaf-list value { type uint16; } }",
    "<values><value>0</value><value>65535</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["0", "65535"])
  assert_fixture_value_type(instance, "uint16")
}

///|
test "custom-type-uint16-underflow" {
  run_fixture_failure(
    "custom-type-uint16-underflow",
    "container values { leaf-list value { type uint16; } }",
    "<values><value>-1</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint16"), ("value", "-1"), ("bound", "below_min")],
  )
}

///|
test "custom-type-uint16-overflow" {
  run_fixture_failure(
    "custom-type-uint16-overflow",
    "container values { leaf-list value { type uint16; } }",
    "<values><value>65536</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint16"), ("value", "65536"), ("bound", "above_max")],
  )
}

///|
test "custom-type-uint32-bounds" {
  let instance = run_fixture_success(
    "custom-type-uint32-bounds",
    "container values { leaf-list value { type uint32; } }",
    "<values><value>0</value><value>4294967295</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["0", "4294967295"])
  assert_fixture_value_type(instance, "uint32")
}

///|
test "custom-type-uint32-underflow" {
  run_fixture_failure(
    "custom-type-uint32-underflow",
    "container values { leaf-list value { type uint32; } }",
    "<values><value>-1</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint32"), ("value", "-1"), ("bound", "below_min")],
  )
}

///|
test "custom-type-uint32-overflow" {
  run_fixture_failure(
    "custom-type-uint32-overflow",
    "container values { leaf-list value { type uint32; } }",
    "<values><value>4294967296</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint32"), ("value", "4294967296"), ("bound", "above_max")],
  )
}

///|
test "custom-type-uint64-bounds" {
  let instance = run_fixture_success(
    "custom-type-uint64-bounds",
    "container values { leaf-list value { type uint64; } }",
    "<values><value>0</value><value>18446744073709551615</value></values>",
    None,
    None,
  )
  assert_fixture_values(instance, ["0", "18446744073709551615"])
  assert_fixture_value_type(instance, "uint64")
}

///|
test "custom-type-uint64-underflow" {
  run_fixture_failure(
    "custom-type-uint64-underflow",
    "container values { leaf-list value { type uint64; } }",
    "<values><value>-1</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [("type", "uint64"), ("value", "-1"), ("bound", "below_min")],
  )
}

///|
test "custom-type-uint64-overflow" {
  run_fixture_failure(
    "custom-type-uint64-overflow",
    "container values { leaf-list value { type uint64; } }",
    "<values><value>18446744073709551616</value></values>",
    "YANG_VALUE_TYPE_ERROR",
    [
      ("type", "uint64"),
      ("value", "18446744073709551616"),
      ("bound", "above_max"),
    ],
  )
}

///|
test "custom-yangxml-namespace-normal" {
  let instance = run_fixture_success(
    "custom-yangxml-namespace-normal",
    "module custom-map { yang-version 1.1; namespace \"urn:custom:map\"; prefix cm; container root { leaf value { type string; } } }",
    "<root xmlns=\"urn:custom:map\"><value>ok</value></root>",
    Some("root"),
    Some("urn:custom:map"),
  )
  assert_fixture_values(instance, ["ok"])
}

///|
test "custom-yangxml-namespace-mismatch" {
  run_fixture_failure(
    "custom-yangxml-namespace-mismatch",
    "module custom-map { yang-version 1.1; namespace \"urn:custom:map\"; prefix cm; container root { leaf value { type string; } } }",
    "<root xmlns=\"urn:custom:other\"><value>ok</value></root>",
    "YANG_XML_NAMESPACE_MISMATCH",
    [
      ("expected_namespace", "urn:custom:map"),
      ("actual_namespace", "urn:custom:other"),
      ("path", "/root"),
    ],
  )
}

///|
test "custom-yangxml-list-key-missing" {
  run_fixture_failure(
    "custom-yangxml-list-key-missing",
    "module custom-list { yang-version 1.1; namespace \"urn:custom:list\"; prefix cl; container root { list user { key \"name\"; leaf name { type string; } leaf role { type string; } } } }",
    "<root xmlns=\"urn:custom:list\"><user><role>admin</role></user></root>",
    "YANG_XML_KEY_ERROR",
    [
      ("list", "/root/user"),
      ("key", "name"),
      ("instance_index", "0"),
      ("reason", "missing"),
    ],
  )
}

///|
test "custom-yangxml-list-key-conflict" {
  run_fixture_failure(
    "custom-yangxml-list-key-conflict",
    "module custom-list { yang-version 1.1; namespace \"urn:custom:list\"; prefix cl; container root { list user { key \"name\"; leaf name { type string; } leaf role { type string; } } } }",
    "<root xmlns=\"urn:custom:list\"><user><name>alice</name><role>admin</role></user><user><name>alice</name><role>operator</role></user></root>",
    "YANG_XML_KEY_ERROR",
    [
      ("list", "/root/user"),
      ("key", "name"),
      ("key_value", "alice"),
      ("instance_index", "1"),
      ("reason", "duplicate_identity"),
    ],
  )
}

///|
test "custom-yangxml-choice-normal" {
  run_fixture_success(
    "custom-yangxml-choice-normal",
    "module custom-choice { yang-version 1.1; namespace \"urn:custom:choice\"; prefix cc; container root { choice endpoint { case named { leaf host { type string; } leaf description { type string; } } case numbered { leaf port { type uint16; } } } } }",
    "<root xmlns=\"urn:custom:choice\"><host>example.net</host><description>primary</description></root>",
    None,
    None,
  )
  |> ignore
}

///|
test "custom-yangxml-choice-conflict" {
  run_fixture_failure(
    "custom-yangxml-choice-conflict",
    "module custom-choice { yang-version 1.1; namespace \"urn:custom:choice\"; prefix cc; container root { choice endpoint { case named { leaf host { type string; } leaf description { type string; } } case numbered { leaf port { type uint16; } } } } }",
    "<root xmlns=\"urn:custom:choice\"><host>example.net</host><port>443</port></root>",
    "YANG_XML_CHOICE_CONFLICT",
    [("choice", "endpoint"), ("cases", "named,numbered"), ("path", "/root")],
  )
}

///|
test "custom-yangxml-semantic-round-trip" {
  run_fixture_success(
    "custom-yangxml-semantic-round-trip",
    "module custom-roundtrip { yang-version 1.1; namespace \"urn:custom:roundtrip\"; prefix cr; container root { list user { key \"name\"; leaf name { type string; } leaf role { type string; } } container empty; choice endpoint { case named { leaf host { type string; } } case numbered { leaf port { type uint16; } } } leaf-list tag { type string; } } }",
    "<root xmlns=\"urn:custom:roundtrip\"><user><name>alice</name><role>admin</role></user><empty/><host>example.net</host><tag>one</tag><tag>two</tag></root>",
    None,
    Some("urn:custom:roundtrip"),
  )
  |> ignore
}

///|
test "rfc7950-4-2-2-1-leaf" {
  run_fixture_success(
    "rfc7950-4-2-2-1-leaf",
    "leaf host-name {\n  type string;\n  description\n    \"Hostname for this system.\";\n}",
    "<host-name>my.example.com</host-name>",
    Some("host-name"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-4-2-2-3-container" {
  run_fixture_success(
    "rfc7950-4-2-2-3-container",
    "container system {\n  container login {\n    leaf message {\n      type string;\n      description\n        \"Message given at start of login session.\";\n    }\n  }\n}",
    "<system>\n  <login>\n    <message>Good morning</message>\n  </login>\n</system>",
    Some("system"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-4-2-5-typedef" {
  run_fixture_success(
    "rfc7950-4-2-5-typedef",
    "typedef percent {\n  type uint8 {\n    range \"0 .. 100\";\n  }\n}\n\nleaf completed {\n  type percent;\n}",
    "<completed>20</completed>",
    Some("completed"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-4-2-6-grouping-uses" {
  run_fixture_success(
    "rfc7950-4-2-6-grouping-uses",
    "grouping target {\n  leaf address {\n    type inet:ip-address;\n    description \"Target IP address.\";\n  }\n  leaf port {\n    type inet:port-number;\n    description \"Target port number.\";\n  }\n}\n\ncontainer peer {\n  container destination {\n    uses target;\n  }\n}",
    "<peer>\n  <destination>\n    <address>2001:db8::2</address>\n    <port>830</port>\n  </destination>\n</peer>",
    Some("peer"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-5-6-5-yang-library" {
  run_fixture_success(
    "rfc7950-5-6-5-yang-library",
    "",
    "<modules-state\n    xmlns=\"urn:ietf:params:xml:ns:yang:ietf-yang-library\">\n  <module-set-id>ee1ecb017370cafd</module-set-id>\n  <module>\n    <name>a</name>\n    <revision>2015-01-01</revision>\n    <namespace>urn:example:a</namespace>\n    <feature>foo</feature>\n    <conformance-type>implement</conformance-type>\n  </module>\n  <module>\n    <name>b</name>\n    <revision>2015-04-04</revision>\n    <namespace>urn:example:b</namespace>\n    <conformance-type>implement</conformance-type>\n  </module>\n  <module>\n    <name>c</name>\n    <revision>2015-02-02</revision>\n    <namespace>urn:example:c</namespace>\n    <conformance-type>import</conformance-type>\n  </module>\n</modules-state>",
    Some("modules-state"),
    Some("urn:ietf:params:xml:ns:yang:ietf-yang-library"),
  )
  |> ignore
}

///|
test "rfc7950-6-4-1-1-data-tree" {
  run_fixture_success(
    "rfc7950-6-4-1-1-data-tree",
    "",
    "<a xmlns=\"urn:example:a\">\n  <b>\n    <id>1</id>\n  </b>\n  <b>\n    <id>2</id>\n  </b>\n</a>",
    Some("a"),
    Some("urn:example:a"),
  )
  |> ignore
}

///|
test "rfc7950-7-13-4-grouping-uses" {
  run_fixture_success(
    "rfc7950-7-13-4-grouping-uses",
    "import example-system {\n  prefix \"sys\";\n}\n\ncontainer http-server {\n  leaf name {\n    type string;\n  }\n  uses sys:endpoint;\n}",
    "<http-server>\n  <name>extern-web</name>\n  <ip>192.0.2.1</ip>\n  <port>80</port>\n</http-server>",
    Some("http-server"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-7-5-9-container" {
  run_fixture_success(
    "rfc7950-7-5-9-container",
    "container system {\n  description\n    \"Contains various system parameters.\";\n  container services {\n    description\n      \"Configure externally available services.\";\n    container \"ssh\" {\n      presence \"Enables SSH\";\n      description\n        \"SSH service-specific configuration.\";\n      // more leafs, containers, and stuff here...\n    }\n  }\n}",
    "<system>\n  <services>\n    <ssh/>\n  </services>\n</system>",
    Some("system"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-7-6-8-leaf" {
  run_fixture_success(
    "rfc7950-7-6-8-leaf",
    "leaf port {\n  type inet:port-number;\n  default 22;\n  description\n    \"The port to which the SSH server listens.\";\n}",
    "<port>2022</port>",
    Some("port"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-7-8-7-list" {
  run_fixture_success(
    "rfc7950-7-8-7-list",
    "list user {\n  key \"name\";\n  config true;\n  description\n    \"This is a list of users in the system.\";\n\n  leaf name {\n    type string;\n  }\n  leaf type {\n    type string;\n  }\n  leaf full-name {\n    type string;\n  }\n}",
    "<user>\n  <name>fred</name>\n  <type>admin</type>\n  <full-name>Fred Flintstone</full-name>\n</user>",
    Some("user"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-9-10-5-identityref-des" {
  run_fixture_success(
    "rfc7950-9-10-5-identityref-des",
    "leaf crypto {\n  type identityref {\n    base \"crypto:crypto-alg\";\n  }\n}",
    "<crypto xmlns:des=\"urn:example:des\">des:des3</crypto>",
    Some("crypto"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-9-10-5-identityref-mc" {
  run_fixture_success(
    "rfc7950-9-10-5-identityref-mc",
    "leaf crypto {\n  type identityref {\n    base \"crypto:crypto-alg\";\n  }\n}",
    "<crypto xmlns:mc=\"urn:example:my-crypto\">mc:aes</crypto>",
    Some("crypto"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-9-10-5-identityref-x" {
  run_fixture_success(
    "rfc7950-9-10-5-identityref-x",
    "leaf crypto {\n  type identityref {\n    base \"crypto:crypto-alg\";\n  }\n}",
    "<crypto xmlns:x=\"urn:example:des\">x:des3</crypto>",
    Some("crypto"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-9-6-5-enumeration" {
  run_fixture_success(
    "rfc7950-9-6-5-enumeration",
    "leaf myenum {\n  type enumeration {\n    enum zero;\n    enum one;\n    enum seven {\n      value 7;\n    }\n  }\n}",
    "<myenum>seven</myenum>",
    Some("myenum"),
    Some(""),
  )
  |> ignore
}

///|
test "rfc7950-9-7-5-bits" {
  run_fixture_success(
    "rfc7950-9-7-5-bits",
    "typedef mybits-type {\n  type bits {\n    bit disable-nagle {\n      position 0;\n    }\n    bit auto-sense-speed {\n      position 1;\n    }\n    bit ten-mb-only {\n      position 2;\n    }\n  }\n}\n\nleaf mybits {\n  type mybits-type;\n  default \"auto-sense-speed\";\n}",
    "<mybits>disable-nagle ten-mb-only</mybits>",
    Some("mybits"),
    Some(""),
  )
  |> ignore
}
