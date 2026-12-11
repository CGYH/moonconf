///|
fn test_descriptor(
  case_id : String,
  category : TestCategory,
  kind : FixtureKind,
) -> FixtureDescriptor {
  FixtureDescriptor::make(
    case_id,
    category,
    kind,
    "fixtures/custom/" + case_id + ".json",
  )
}

///|
fn hello_case(case_id : String, capabilities : Array[String]) -> FixtureCase {
  let input = "<hello xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><capabilities><capability>urn:ietf:params:netconf:base:1.1</capability></capabilities><session-id>4</session-id></hello>\n]]>]]>"
  FixtureCase::make(
    test_descriptor(case_id, Normal, Netconf),
    Netconf({ name: case_id, text: input, }),
    Expectation::structured(Success, fields=[
      { path: "/message_types", value: List([Text("hello")]), },
      { path: "/capabilities", value: string_list(capabilities), },
      { path: "/session_id", value: Text("4"), },
      { path: "/frame_count", value: Number("1"), },
      { path: "/round_trip", value: Boolean(true), },
    ]),
  )
}

///|
fn truncation_case(case_id : String) -> FixtureCase {
  FixtureCase::make(
    test_descriptor(case_id, Truncation, Netconf),
    Netconf({
      name: case_id,
      text: "<rpc message-id=\"x\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get/></rpc>",
    }),
    Expectation::local_failure(NetconfFrameTruncated, context=[
      { name: "frame_index", value: "0", },
      { name: "reason", value: "missing_classic_delimiter", },
    ]),
  )
}

///|
fn protocol_error_case() -> FixtureCase {
  let input = "<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><rpc-error><error-type>application</error-type><error-tag>invalid-value</error-tag><error-severity>error</error-severity><error-app-tag>mtu-out-of-range</error-app-tag><error-path>/top/mtu</error-path><error-message xml:lang=\"en\">bad mtu</error-message><error-info><bad-value xmlns=\"urn:test\">25000</bad-value></error-info></rpc-error></rpc-reply>]]>]]>"
  FixtureCase::make(
    test_descriptor("protocol-error", Normal, Netconf),
    Netconf({ name: "protocol-error", text: input, }),
    Expectation::structured(ProtocolError, fields=[
      { path: "/message_types", value: List([Text("rpc-reply")]), },
      { path: "/message_id", value: Text("101"), },
      { path: "/error_count", value: Number("1"), },
      { path: "/error_tags", value: List([Text("invalid-value")]), },
      { path: "/errors/0/error_type", value: Text("application"), },
      { path: "/errors/0/error_severity", value: Text("error"), },
      { path: "/errors/0/error_app_tag", value: Text("mtu-out-of-range"), },
      { path: "/errors/0/error_message/text", value: Text("bad mtu"), },
      { path: "/errors/0/error_info/root", value: Text("bad-value"), },
      { path: "/errors/0/error_info/text", value: Text("25000"), },
    ]),
  )
}

///|
fn na_case(case_id : String, reason : String?) -> FixtureCase {
  FixtureCase::make(
    FixtureDescriptor::make(
      case_id,
      NotApplicable,
      NotApplicable,
      "fixtures/rfc6241/na-inventory.json",
      na_reason=reason,
    ),
    NoInput,
    NotApplicable,
  )
}

///|
test "registry contains all 245 unique fixtures and six categories" {
  let descriptors = fixture_descriptors()
  assert_eq(descriptors.length(), 245)
  for index in 0..<descriptors.length() {
    assert_true(descriptors[index].path.has_prefix("fixtures/"))
    assert_true(
      descriptors[index].reproduction.contains(descriptors[index].case_id),
    )
    for other in 0..<index {
      assert_true(descriptors[other].case_id != descriptors[index].case_id)
    }
  }
  for category in test_categories() {
    assert_true(descriptors.any(fn(d) { d.category == category }))
  }
  let manifest = render_fixture_manifest(descriptors)
  assert_eq(manifest, render_fixture_manifest(fixture_descriptors()))
  assert_true(manifest.contains("\"count\":245"))
  assert_true(manifest.contains("\"unique\":true"))
  assert_true(manifest.contains("\"case_id\":\"rfc6241-hello\""))
}

///|
test "successful hello has structured result and deterministic JSON" {
  let result = run_fixture(
    hello_case("hello-json", ["urn:ietf:params:netconf:base:1.1"]),
  )
  assert_eq(result.status, Success)
  assert_eq(result.verdict, Pass)
  let toolchain = @profile.ToolchainEvidence::expected_baseline()
  let json = render_case_envelope(result, toolchain)
  assert_eq(json, render_case_envelope(result, toolchain))
  assert_true(json.contains("\"case_id\":\"hello-json\""))
  assert_true(
    json.contains("\"capabilities\":[\"urn:ietf:params:netconf:base:1.1\"]"),
  )
  assert_true(json.contains("\"input\":\"<hello"))
  assert_true(json.contains("\\n]]>]]>"))
  assert_true(json.contains("\"status\":\"success\""))
  assert_true(json.contains("\"verdict\":\"pass\""))
  assert_true(json.contains("\"protocol_errors\":[]"))
}

///|
test "expected truncation is local failure and passing verdict" {
  let result = run_fixture(truncation_case("truncated-frame"))
  assert_eq(result.status, LocalFailure)
  assert_eq(result.verdict, Pass)
  assert_eq(result.diagnostics[0].code, NetconfFrameTruncated)
  let json = render_case_envelope(
    result,
    @profile.ToolchainEvidence::expected_baseline(),
  )
  assert_true(json.contains("\"status\":\"local_failure\""))
  assert_true(json.contains("\"verdict\":\"pass\""))
  assert_true(json.contains("\"location\":null"))
  assert_true(json.contains("\"NETCONF_FRAME_TRUNCATED\""))
}

///|
test "protocol error passes with result and ordered error data" {
  let result = run_fixture(protocol_error_case())
  assert_eq(result.status, ProtocolError)
  assert_eq(result.verdict, Pass)
  assert_eq(result.protocol_errors.length(), 1)
  assert_eq(result.diagnostics.length(), 0)
  assert_true(result.result is Some(_))
  let json = render_case_envelope(
    result,
    @profile.ToolchainEvidence::expected_baseline(),
  )
  assert_true(json.contains("\"status\":\"protocol_error\""))
  assert_true(json.contains("\"error_tag\":\"invalid-value\""))
  assert_true(json.contains("\"error_app_tag\":\"mtu-out-of-range\""))
  assert_true(json.contains("\"error_info\""))
  assert_true(json.contains("\"qualified_name\":\"bad-value\""))
}

///|
test "semantic mismatch has a path and missing fields never pass" {
  let wrong = run_fixture(hello_case("wrong-capability", []))
  assert_eq(wrong.verdict, Fail)
  assert_eq(wrong.differences[0].path, "/capabilities")
  assert_eq(wrong.diagnostics[0].code, FixtureMismatch)
  let mut missing = hello_case("missing-projection", [
    "urn:ietf:params:netconf:base:1.1",
  ])
  missing = {
    ..missing,
    expected: Expectation::structured(Success, fields=[
      { path: "/not-implemented", value: Boolean(true), },
    ]),
  }
  let missing_result = run_fixture(missing)
  assert_eq(missing_result.verdict, Fail)
  assert_eq(missing_result.differences[0].actual, "<missing>")
}

///|
test "suite continues after failure and conserves six category totals" {
  let cases = [
    hello_case("wrong-capability", []),
    truncation_case("truncated-frame"),
    na_case("valid-na", Some("范围外协议能力")),
  ]
  let report = run_suite(cases, @profile.ToolchainEvidence::expected_baseline())
  assert_eq(report.results.length(), 3)
  assert_eq(report.results[0].verdict, Fail)
  assert_eq(report.results[1].verdict, Pass)
  assert_eq(report.results[2].verdict, NotApplicable)
  assert_eq(report.categories.length(), 6)
  let mut total = 0
  for category in report.categories {
    assert_eq(
      category.total,
      category.passed + category.failed + category.not_applicable,
    )
    total += category.total
  }
  assert_eq(total, 3)
  assert_false(report.passed())
  let json = render_acceptance_report(report)
  assert_eq(json, render_acceptance_report(report))
  assert_true(json.contains("\"category\":\"round-trip\""))
  assert_true(json.contains("\"category\":\"reference\""))
}

///|
test "unjustified NA and duplicate IDs are evidence failures" {
  let unjustified = run_fixture(na_case("bad-na", None))
  assert_eq(unjustified.status, NotApplicable)
  assert_eq(unjustified.verdict, Fail)
  assert_eq(unjustified.diagnostics[0].code, FixtureNaJustificationRequired)
  let duplicate = hello_case("duplicate", ["urn:ietf:params:netconf:base:1.1"])
  let report = run_suite(
    [duplicate, duplicate],
    @profile.ToolchainEvidence::expected_baseline(),
  )
  assert_eq(report.results[0].verdict, Fail)
  assert_eq(report.results[1].verdict, Fail)
  assert_eq(report.results[0].diagnostics[0].code, FixtureEvidenceIncomplete)
  let manifest = render_fixture_manifest([
    duplicate.descriptor,
    duplicate.descriptor,
  ])
  assert_true(manifest.contains("\"unique\":false"))
}

///|
test "fuzzy toolchain invalidates suite and int64 stays a JSON string" {
  let fuzzy : @profile.ToolchainEvidence = {
    moon: "1.x",
    moonc: "latest",
    moonrun: "0.1.20261126 (ccd306a)",
    core: "v1.0.0-rc1+3c0520448",
  }
  let report = run_suite([truncation_case("truncated-frame")], fuzzy)
  assert_false(report.toolchain_verified)
  assert_false(report.passed())
  assert_eq(report.results[0].verdict, Fail)
  assert_eq(report.results[0].diagnostics[1].code, ToolchainVersionUnverified)
  assert_eq(
    render_semantic_value(Int64Text("18446744073709551615")),
    "\"18446744073709551615\"",
  )
  assert_eq(render_semantic_value(Text("a\n\t\u0001")), "\"a\\n\\t\\u0001\"")
}

///|
test "reference cases require verified commit and license evidence" {
  let descriptor = FixtureDescriptor::make(
    "bad-reference",
    Reference,
    Xml,
    "fixtures/reference/missing.json",
  )
  let case = FixtureCase::make(
    descriptor,
    XmlOnly({ name: "bad-reference", text: "<root/>", }),
    Expectation::structured(Success),
  )
  let result = run_fixture(case)
  assert_eq(result.verdict, Fail)
  assert_eq(result.diagnostics[0].code, FixtureEvidenceIncomplete)
}
