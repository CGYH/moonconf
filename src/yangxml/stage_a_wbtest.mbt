///|
let stage_a_presence_yang = "module stage-a-presence { yang-version 1.1; namespace \"urn:a:presence\"; prefix p; typedef port { type uint16; default 22; } container root { presence \"explicit\"; leaf port { type port; } leaf required { type string; mandatory true; } leaf-list aliases { type string; min-elements 1; max-elements 2; ordered-by user; } choice endpoint { mandatory true; case named { leaf host { type string; } } case numbered { leaf port-number { type uint16; } } } container implicit { leaf hidden-required { type string; mandatory true; } } } }"

///|
fn expect_presence_failure(
  xml : String,
  path : String,
  reason : String,
) -> Unit raise {
  run_fixture_failure(
    "stage-a-presence",
    stage_a_presence_yang,
    xml,
    "YANG_VALUE_TYPE_ERROR",
    [("path", path), ("reason", reason)],
  )
}

///|
test "stage A mandatory min max ordered-by and default affect real instances" {
  expect_presence_failure(
    "<root xmlns=\"urn:a:presence\"><aliases>a</aliases><host>h</host></root>", "/root/required",
    "mandatory_missing",
  )
  expect_presence_failure(
    "<root xmlns=\"urn:a:presence\"><required>x</required><host>h</host></root>",
    "/root/aliases", "min_elements:1",
  )
  expect_presence_failure(
    "<root xmlns=\"urn:a:presence\"><required>x</required><aliases>a</aliases><aliases>b</aliases><aliases>c</aliases><host>h</host></root>",
    "/root/aliases", "max_elements:2",
  )
  expect_presence_failure(
    "<root xmlns=\"urn:a:presence\"><required>x</required><aliases>a</aliases></root>",
    "/root/endpoint", "mandatory_choice_missing",
  )
  let instance = run_fixture_success(
    "stage-a-presence",
    stage_a_presence_yang,
    "<root xmlns=\"urn:a:presence\"><required>x</required><aliases>b</aliases><aliases>a</aliases><host>h</host><implicit/></root>",
    Some("root"),
    Some("urn:a:presence"),
  )
  assert_eq(
    encode_instance(instance, mapping_limits()),
    "<root xmlns=\"urn:a:presence\"><required>x</required><aliases>b</aliases><aliases>a</aliases><host>h</host><implicit/></root>",
  )
}

///|
test "stage A when is not silently treated as true before XPath evaluation" {
  run_fixture_failure(
    "stage-a-when",
    "module stage-a-when { yang-version 1.1; namespace \"urn:a:when\"; prefix w; container root { presence \"yes\"; leaf value { type string; when \"../enabled = 'true'\"; } leaf enabled { type boolean; } } }",
    "<root xmlns=\"urn:a:when\"><enabled>true</enabled><value>x</value></root>",
    "YANG_VALUE_TYPE_ERROR",
    [("path", "/root/value")],
  )
}
