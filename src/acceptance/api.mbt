///|
#derive(@debug.Debug, Eq)
pub(all) enum TestCategory {
  Normal
  Bounds
  NotApplicable
  Truncation
  RoundTrip
  Reference
}

///|
pub fn TestCategory::as_string(self : TestCategory) -> String {
  match self {
    Normal => "normal"
    Bounds => "bounds"
    NotApplicable => "NA"
    Truncation => "truncation"
    RoundTrip => "round-trip"
    Reference => "reference"
  }
}

///|
pub fn TestCategory::from_string(value : String) -> TestCategory? {
  match value {
    "normal" => Some(Normal)
    "bounds" => Some(Bounds)
    "NA" => Some(NotApplicable)
    "truncation" => Some(Truncation)
    "round-trip" => Some(RoundTrip)
    "reference" => Some(Reference)
    _ => None
  }
}

///|
pub fn test_categories() -> Array[TestCategory] {
  [Normal, Bounds, NotApplicable, Truncation, RoundTrip, Reference]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum FixtureKind {
  Yang
  YangXml
  YangXmlFragment
  Xml
  Netconf
  NotApplicable
}

///|
pub fn FixtureKind::as_string(self : FixtureKind) -> String {
  match self {
    Yang => "yang"
    YangXml => "yangxml"
    YangXmlFragment => "yangxml-fragment"
    Xml => "xml"
    Netconf => "netconf"
    NotApplicable => "NA"
  }
}

///|
pub fn FixtureKind::from_string(value : String) -> FixtureKind? {
  match value {
    "yang" => Some(Yang)
    "yangxml" => Some(YangXml)
    "yangxml-fragment" => Some(YangXmlFragment)
    "xml" => Some(Xml)
    "netconf" => Some(Netconf)
    "NA" => Some(NotApplicable)
    _ => None
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum CaseStatus {
  Success
  ProtocolError
  LocalFailure
  NotApplicable
}

///|
pub fn CaseStatus::as_string(self : CaseStatus) -> String {
  match self {
    Success => "success"
    ProtocolError => "protocol_error"
    LocalFailure => "local_failure"
    NotApplicable => "na"
  }
}

///|
pub fn CaseStatus::from_string(value : String) -> CaseStatus? {
  match value {
    "success" => Some(Success)
    "protocol_error" => Some(ProtocolError)
    "local_failure" => Some(LocalFailure)
    "na" => Some(NotApplicable)
    _ => None
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum Verdict {
  Pass
  Fail
  NotApplicable
}

///|
pub fn Verdict::as_string(self : Verdict) -> String {
  match self {
    Pass => "pass"
    Fail => "fail"
    NotApplicable => "na"
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct StandardEvidence {
  rfc : String
  section : String
}

///|
pub fn StandardEvidence::make(
  rfc : String,
  section : String,
) -> StandardEvidence {
  { rfc, section, }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct ReferenceEvidence {
  project : String
  url : String
  commit : String
  license : String
  verified : Bool
}

///|
pub fn ReferenceEvidence::make(
  project : String,
  url : String,
  commit : String,
  license : String,
  verified : Bool,
) -> ReferenceEvidence {
  { project, url, commit, license, verified, }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct FixtureDescriptor {
  case_id : String
  category : TestCategory
  kind : FixtureKind
  path : String
  standard : StandardEvidence?
  reference : ReferenceEvidence?
  reproduction : String
  na_reason : String?
}

///|
pub fn FixtureDescriptor::make(
  case_id : String,
  category : TestCategory,
  kind : FixtureKind,
  path : String,
  standard~ : StandardEvidence? = None,
  reference~ : ReferenceEvidence? = None,
  na_reason~ : String? = None,
) -> FixtureDescriptor {
  {
    case_id,
    category,
    kind,
    path,
    standard,
    reference,
    reproduction: "moon run cmd/moonconf --target native -- fixture " + case_id,
    na_reason,
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum SemanticValue {
  Null
  Text(String)
  Boolean(Bool)
  Number(String)
  Int64Text(String)
  List(Array[SemanticValue])
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct SemanticField {
  path : String
  value : SemanticValue
}

///|
pub fn SemanticField::make(
  path : String,
  value : SemanticValue,
) -> SemanticField {
  { path, value, }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct ExpectedSemantic {
  status : CaseStatus
  fields : Array[SemanticField]
}

///|
pub fn ExpectedSemantic::make(
  status : CaseStatus,
  fields~ : Array[SemanticField] = [],
) -> ExpectedSemantic {
  { status, fields, }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct RoundTripExpectation {
  status : CaseStatus
  fields : Array[SemanticField]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum Expectation {
  Structured(ExpectedSemantic)
  LocalFailure(@diagnostic.ErrorCode, Array[@diagnostic.DiagnosticField])
  RoundTrip(RoundTripExpectation)
  NotApplicable
}

///|
pub fn Expectation::local_failure(
  code : @diagnostic.ErrorCode,
  context~ : Array[@diagnostic.DiagnosticField] = [],
) -> Expectation {
  LocalFailure(code, context)
}

///|
pub fn Expectation::structured(
  status : CaseStatus,
  fields~ : Array[SemanticField] = [],
) -> Expectation {
  Structured({ status, fields, })
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum CaseInput {
  Yang(Array[@yang.YangSource])
  Xml(@yang.YangSchema, @xml.XmlSource)
  XmlFragments(@yang.YangSchema, @xml.XmlSource, Array[@xml.XmlSource])
  XmlOnly(@xml.XmlSource)
  Netconf(@netconf.NetconfSource)
  NetconfXml(@netconf.NetconfSource)
  NetconfFilter(@xml.XmlSource)
  NoInput
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct FixtureCase {
  descriptor : FixtureDescriptor
  input : CaseInput
  expected : Expectation
  limits : @profile.ProcessingLimits
}

///|
pub fn FixtureCase::make(
  descriptor : FixtureDescriptor,
  input : CaseInput,
  expected : Expectation,
  limits~ : @profile.ProcessingLimits = @profile.ProcessingLimits::default(),
) -> FixtureCase {
  { descriptor, input, expected, limits, }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct CaseProjection {
  fields : Array[SemanticField]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct SemanticDifference {
  path : String
  expected : String
  actual : String
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct CaseResult {
  descriptor : FixtureDescriptor
  input : CaseInput
  status : CaseStatus
  verdict : Verdict
  result : CaseProjection?
  protocol_errors : Array[@netconf.RpcError]
  diagnostics : Array[@diagnostic.Diagnostic]
  differences : Array[SemanticDifference]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct CategorySummary {
  category : TestCategory
  passed : Int32
  failed : Int32
  not_applicable : Int32
  total : Int32
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct AcceptanceReport {
  results : Array[CaseResult]
  categories : Array[CategorySummary]
  profile : String
  toolchain : @profile.ToolchainEvidence
  toolchain_verified : Bool
  diagnostics : Array[@diagnostic.Diagnostic]
}

///|
pub fn AcceptanceReport::passed(self : AcceptanceReport) -> Bool {
  if !self.toolchain_verified {
    return false
  }
  for category in self.categories {
    if category.failed != 0 {
      return false
    }
  }
  true
}

///|
fn registered_fixture(
  case_id : String,
  category : TestCategory,
  kind : FixtureKind,
  path : String,
  standard~ : StandardEvidence? = None,
  reference~ : ReferenceEvidence? = None,
  na_reason~ : String? = None,
) -> FixtureDescriptor {
  FixtureDescriptor::make(
    case_id,
    category,
    kind,
    path,
    standard~,
    reference~,
    na_reason~,
  )
}

///|
fn registered_standard(rfc : String, section : String) -> StandardEvidence {
  StandardEvidence::make(rfc, section)
}

///|
fn registered_reference(
  project : String,
  url : String,
  commit : String,
  license : String,
  verified : Bool,
) -> ReferenceEvidence {
  ReferenceEvidence::make(project, url, commit, license, verified)
}
