///|
test "diagnostic preserves code location and typed context" {
  let span = SourceSpan::at("model.yang", 3, 7)
  let diagnostic = Diagnostic::make(
    YangSyntaxError,
    "YANG 语句缺少结束符",
    location=Some(span),
    context=[{ name: "statement", value: "leaf", }],
  )
  assert_eq(diagnostic.code.as_string(), "YANG_SYNTAX_ERROR")
  assert_eq(diagnostic.location.unwrap().line, Some(3))
  assert_eq(diagnostic.context[0].name, "statement")
  let unknown = SourceSpan::unknown("input.xml")
  assert_eq(unknown.line, None)
  assert_eq(unknown.column, None)
}

///|
test "MoonconfError carries Diagnostic without text parsing" {
  let expected = Diagnostic::make(InputLimitExceeded, "输入超过上限", context=[
    { name: "item", value: "text", },
  ])
  let error = MoonconfError::from_diagnostic(expected)
  assert_eq(error.diagnostic().code, InputLimitExceeded)
  let limit = input_limit_diagnostic("text", 11, 10)
  assert_eq(limit.code.as_string(), "INPUT_LIMIT_EXCEEDED")
  assert_eq(limit.context[1].value, "11")
  assert_eq(limit.context[2].value, "10")
}

///|
test "ErrorCode parse round-trips every stable code" {
  let codes : Array[ErrorCode] = [
    InputLimitExceeded,
    YangSyntaxError,
    YangUnsupportedStatement,
    YangUnresolvedReference,
    XmlSyntaxError,
    XmlExternalResourceForbidden,
    YangXmlNamespaceMismatch,
    YangXmlKeyError,
    YangXmlChoiceConflict,
    YangValueTypeError,
    NetconfFrameTruncated,
    NetconfFramingUnsupported,
    NetconfNamespaceError,
    NetconfMessageIdError,
    NetconfCapabilityError,
    NetconfOperationUnsupported,
    NetconfOperationIncomplete,
    EditConfigOperationInvalid,
    OfflineExecutionUnavailable,
    RpcErrorIncomplete,
    RpcErrorEnumInvalid,
    FixtureEvidenceIncomplete,
    FixtureMismatch,
    FixtureNaJustificationRequired,
    ToolchainVersionUnverified,
  ]
  for code in codes {
    assert_eq(ErrorCode::parse(code.as_string()), Some(code))
  }
  assert_eq(ErrorCode::parse("1.x"), None)
}
