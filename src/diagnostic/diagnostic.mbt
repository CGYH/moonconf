///|
/// Stable machine-readable local failure codes. Protocol error-tag values are
/// deliberately modeled elsewhere and never reuse this enum.
#derive(@debug.Debug, Eq)
pub(all) enum ErrorCode {
  InputLimitExceeded
  YangSyntaxError
  YangUnsupportedStatement
  YangUnresolvedReference
  XmlSyntaxError
  XmlExternalResourceForbidden
  YangXmlNamespaceMismatch
  YangXmlKeyError
  YangXmlChoiceConflict
  YangValueTypeError
  NetconfFrameTruncated
  NetconfFramingUnsupported
  NetconfNamespaceError
  NetconfMessageIdError
  NetconfCapabilityError
  NetconfOperationUnsupported
  NetconfOperationIncomplete
  EditConfigOperationInvalid
  OfflineExecutionUnavailable
  RpcErrorIncomplete
  RpcErrorEnumInvalid
  FixtureEvidenceIncomplete
  FixtureMismatch
  FixtureNaJustificationRequired
  ToolchainVersionUnverified
}

///|
pub fn ErrorCode::as_string(self : ErrorCode) -> String {
  match self {
    InputLimitExceeded => "INPUT_LIMIT_EXCEEDED"
    YangSyntaxError => "YANG_SYNTAX_ERROR"
    YangUnsupportedStatement => "YANG_UNSUPPORTED_STATEMENT"
    YangUnresolvedReference => "YANG_UNRESOLVED_REFERENCE"
    XmlSyntaxError => "XML_SYNTAX_ERROR"
    XmlExternalResourceForbidden => "XML_EXTERNAL_RESOURCE_FORBIDDEN"
    YangXmlNamespaceMismatch => "YANG_XML_NAMESPACE_MISMATCH"
    YangXmlKeyError => "YANG_XML_KEY_ERROR"
    YangXmlChoiceConflict => "YANG_XML_CHOICE_CONFLICT"
    YangValueTypeError => "YANG_VALUE_TYPE_ERROR"
    NetconfFrameTruncated => "NETCONF_FRAME_TRUNCATED"
    NetconfFramingUnsupported => "NETCONF_FRAMING_UNSUPPORTED"
    NetconfNamespaceError => "NETCONF_NAMESPACE_ERROR"
    NetconfMessageIdError => "NETCONF_MESSAGE_ID_ERROR"
    NetconfCapabilityError => "NETCONF_CAPABILITY_ERROR"
    NetconfOperationUnsupported => "NETCONF_OPERATION_UNSUPPORTED"
    NetconfOperationIncomplete => "NETCONF_OPERATION_INCOMPLETE"
    EditConfigOperationInvalid => "EDIT_CONFIG_OPERATION_INVALID"
    OfflineExecutionUnavailable => "OFFLINE_EXECUTION_UNAVAILABLE"
    RpcErrorIncomplete => "RPC_ERROR_INCOMPLETE"
    RpcErrorEnumInvalid => "RPC_ERROR_ENUM_INVALID"
    FixtureEvidenceIncomplete => "FIXTURE_EVIDENCE_INCOMPLETE"
    FixtureMismatch => "FIXTURE_MISMATCH"
    FixtureNaJustificationRequired => "FIXTURE_NA_JUSTIFICATION_REQUIRED"
    ToolchainVersionUnverified => "TOOLCHAIN_VERSION_UNVERIFIED"
  }
}

///|
pub fn ErrorCode::parse(value : String) -> ErrorCode? {
  match value {
    "INPUT_LIMIT_EXCEEDED" => Some(InputLimitExceeded)
    "YANG_SYNTAX_ERROR" => Some(YangSyntaxError)
    "YANG_UNSUPPORTED_STATEMENT" => Some(YangUnsupportedStatement)
    "YANG_UNRESOLVED_REFERENCE" => Some(YangUnresolvedReference)
    "XML_SYNTAX_ERROR" => Some(XmlSyntaxError)
    "XML_EXTERNAL_RESOURCE_FORBIDDEN" => Some(XmlExternalResourceForbidden)
    "YANG_XML_NAMESPACE_MISMATCH" => Some(YangXmlNamespaceMismatch)
    "YANG_XML_KEY_ERROR" => Some(YangXmlKeyError)
    "YANG_XML_CHOICE_CONFLICT" => Some(YangXmlChoiceConflict)
    "YANG_VALUE_TYPE_ERROR" => Some(YangValueTypeError)
    "NETCONF_FRAME_TRUNCATED" => Some(NetconfFrameTruncated)
    "NETCONF_FRAMING_UNSUPPORTED" => Some(NetconfFramingUnsupported)
    "NETCONF_NAMESPACE_ERROR" => Some(NetconfNamespaceError)
    "NETCONF_MESSAGE_ID_ERROR" => Some(NetconfMessageIdError)
    "NETCONF_CAPABILITY_ERROR" => Some(NetconfCapabilityError)
    "NETCONF_OPERATION_UNSUPPORTED" => Some(NetconfOperationUnsupported)
    "NETCONF_OPERATION_INCOMPLETE" => Some(NetconfOperationIncomplete)
    "EDIT_CONFIG_OPERATION_INVALID" => Some(EditConfigOperationInvalid)
    "OFFLINE_EXECUTION_UNAVAILABLE" => Some(OfflineExecutionUnavailable)
    "RPC_ERROR_INCOMPLETE" => Some(RpcErrorIncomplete)
    "RPC_ERROR_ENUM_INVALID" => Some(RpcErrorEnumInvalid)
    "FIXTURE_EVIDENCE_INCOMPLETE" => Some(FixtureEvidenceIncomplete)
    "FIXTURE_MISMATCH" => Some(FixtureMismatch)
    "FIXTURE_NA_JUSTIFICATION_REQUIRED" => Some(FixtureNaJustificationRequired)
    "TOOLCHAIN_VERSION_UNVERIFIED" => Some(ToolchainVersionUnverified)
    _ => None
  }
}

///|
/// Source coordinates use one-based line/column values. Unknown coordinates
/// remain None; zero is never used as a substitute for missing evidence.
#derive(@debug.Debug, Eq)
pub(all) struct SourceSpan {
  source_name : String
  line : Int32?
  column : Int32?
  end_line : Int32?
  end_column : Int32?
}

///|
pub fn SourceSpan::unknown(source_name : String) -> SourceSpan {
  { source_name, line: None, column: None, end_line: None, end_column: None, }
}

///|
pub fn SourceSpan::at(
  source_name : String,
  line : Int32,
  column : Int32,
) -> SourceSpan {
  {
    source_name,
    line: Some(line),
    column: Some(column),
    end_line: None,
    end_column: None,
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct DiagnosticField {
  name : String
  value : String
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct Diagnostic {
  code : ErrorCode
  message_zh : String
  location : SourceSpan?
  cause : String?
  context : Array[DiagnosticField]
}

///|
pub fn Diagnostic::make(
  code : ErrorCode,
  message_zh : String,
  location~ : SourceSpan? = None,
  cause~ : String? = None,
  context~ : Array[DiagnosticField] = [],
) -> Diagnostic {
  { code, message_zh, location, cause, context, }
}

///|
/// Structured error wrapper used by all fallible public core interfaces.
#derive(@debug.Debug)
pub(all) suberror MoonconfError {
  Failure(Diagnostic)
}

///|
pub extend MoonconfError with @debug.Debug::{to_repr}

///|
pub fn MoonconfError::from_diagnostic(diagnostic : Diagnostic) -> MoonconfError {
  Failure(diagnostic)
}

///|
pub fn MoonconfError::diagnostic(self : MoonconfError) -> Diagnostic {
  match self {
    Failure(diagnostic) => diagnostic
  }
}

///|
pub fn input_limit_diagnostic(
  item : String,
  actual : Int32,
  limit : Int32,
  location~ : SourceSpan? = None,
) -> Diagnostic {
  Diagnostic::make(
    InputLimitExceeded,
    "输入超过声明的处理上限，请缩小输入或显式调整上限",
    location~,
    context=[
      { name: "item", value: item, },
      { name: "actual", value: actual.to_string(), },
      { name: "limit", value: limit.to_string(), },
    ],
  )
}
