///|
#derive(@debug.Debug, Eq)
pub(all) struct YangSource {
  name : String
  text : String
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct YangStatement {
  keyword : String
  argument : String?
  children : Array[YangStatement]
  location : @diagnostic.SourceSpan
}

///|
pub fn YangStatement::arg(self : YangStatement) -> String {
  match self.argument {
    Some(value) => value
    None => ""
  }
}

///|
pub fn YangStatement::child(
  self : YangStatement,
  keyword : String,
) -> YangStatement? {
  for statement in self.children {
    if statement.keyword == keyword {
      return Some(statement)
    }
  }
  None
}

///|
pub fn YangStatement::children_named(
  self : YangStatement,
  keyword : String,
) -> Array[YangStatement] {
  let result : Array[YangStatement] = []
  for statement in self.children {
    if statement.keyword == keyword {
      result.push(statement)
    }
  }
  result
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum YangDocumentKind {
  Module
  Submodule
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct Revision {
  value : String
  location : @diagnostic.SourceSpan
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct YangDocument {
  kind : YangDocumentKind
  name : String
  namespace_uri : String
  prefix : String
  belongs_to : String?
  root : YangStatement
}

///|
pub fn YangDocument::revisions(self : YangDocument) -> Array[Revision] {
  let result : Array[Revision] = []
  for statement in self.root.children {
    if statement.keyword == "revision" {
      result.push({ value: statement.arg(), location: statement.location, })
    }
  }
  result
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum BuiltinType {
  String
  Int8
  Int16
  Int32
  Int64
  UInt8
  UInt16
  UInt32
  UInt64
  Boolean
  Enumeration
  Bits
  Decimal64
  Binary
  Leafref
  Identityref
  Empty
  Union
  InstanceIdentifier
}

///|
pub fn BuiltinType::parse(text : String) -> BuiltinType? {
  match text {
    "string" => Some(String)
    "int8" => Some(Int8)
    "int16" => Some(Int16)
    "int32" => Some(Int32)
    "int64" => Some(Int64)
    "uint8" => Some(UInt8)
    "uint16" => Some(UInt16)
    "uint32" => Some(UInt32)
    "uint64" => Some(UInt64)
    "boolean" => Some(Boolean)
    "enumeration" => Some(Enumeration)
    "bits" => Some(Bits)
    "decimal64" => Some(Decimal64)
    "binary" => Some(Binary)
    "leafref" => Some(Leafref)
    "identityref" => Some(Identityref)
    "empty" => Some(Empty)
    "union" => Some(Union)
    "instance-identifier" => Some(InstanceIdentifier)
    _ => None
  }
}

///|
pub fn BuiltinType::as_string(self : BuiltinType) -> String {
  match self {
    String => "string"
    Int8 => "int8"
    Int16 => "int16"
    Int32 => "int32"
    Int64 => "int64"
    UInt8 => "uint8"
    UInt16 => "uint16"
    UInt32 => "uint32"
    UInt64 => "uint64"
    Boolean => "boolean"
    Enumeration => "enumeration"
    Bits => "bits"
    Decimal64 => "decimal64"
    Binary => "binary"
    Leafref => "leafref"
    Identityref => "identityref"
    Empty => "empty"
    Union => "union"
    InstanceIdentifier => "instance-identifier"
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct TypeConstraints {
  enum_values : Array[String]
  bit_values : Array[String]
  fraction_digits : Int32?
  path : String?
  bases : Array[String]
  range : String?
  // Outermost restriction first. Every typedef layer remains enforced.
  ranges : Array[String]
  lengths : Array[String]
  length_minimum : UInt64?
  length_maximum : UInt64?
  patterns : Array[PatternConstraint]
  members : Array[TypeRef]
  require_instance : Bool?
  type_default : String?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct PatternConstraint {
  expression : String
  invert_match : Bool
  error_message : String?
  error_app_tag : String?
}

///|
pub fn TypeConstraints::empty() -> TypeConstraints {
  {
    enum_values: [],
    bit_values: [],
    fraction_digits: None,
    path: None,
    bases: [],
    range: None,
    ranges: [],
    lengths: [],
    length_minimum: None,
    length_maximum: None,
    patterns: [],
    members: [],
    require_instance: Some(true),
    type_default: None,
  }
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct TypeRef {
  lexical : String
  builtin : BuiltinType
  typedef_name : String?
  constraints : TypeConstraints
  location : @diagnostic.SourceSpan
  definition_location : @diagnostic.SourceSpan?
  default_value : String?
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum ReferenceKind {
  Import
  Include
  Typedef
  Grouping
  Uses
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct ResolvedReference {
  kind : ReferenceKind
  target : String
  origin : @diagnostic.SourceSpan
  definition : @diagnostic.SourceSpan
  source_chain : Array[String]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum SchemaNodeKind {
  Container
  Leaf
  LeafList
  List
  Choice
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct SchemaCase {
  name : String
  children : Array[SchemaNode]
  mandatory : Bool
  when : String?
  if_features : Array[String]
  location : @diagnostic.SourceSpan
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum OrderedBy {
  System
  User
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct SchemaNode {
  kind : SchemaNodeKind
  name : String
  namespace_uri : String
  type_ref : TypeRef?
  key_names : Array[String]
  children : Array[SchemaNode]
  cases : Array[SchemaCase]
  config : Bool?
  mandatory : Bool
  defaults : Array[String]
  presence : Bool
  min_elements : Int32
  max_elements : Int32?
  ordered_by : OrderedBy
  status : String
  when : String?
  if_features : Array[String]
  location : @diagnostic.SourceSpan
  origin : Array[String]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct YangSchema {
  documents : Array[YangDocument]
  primary : YangDocument
  roots : Array[SchemaNode]
  references : Array[ResolvedReference]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct QualifiedName {
  prefix : String?
  local_name : String
  namespace_uri : String?
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct Decimal64Value {
  lexical : String
  fraction_digits : Int32
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum YangValue {
  Text(String)
  Signed(Int64)
  Unsigned(UInt64)
  Boolean(Bool)
  Enumeration(String)
  Bits(Array[String])
  Decimal64(Decimal64Value)
  Binary(String)
  Leafref(String)
  Identityref(QualifiedName)
  Empty
  UnionValue(UnionValue)
  InstanceIdentifier(InstanceIdentifierValue)
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct UnionValue {
  member_type : TypeRef
  value : YangValue
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct InstanceIdentifierValue {
  lexical : String
  steps : Array[InstanceIdentifierStep]
}

///|
#derive(@debug.Debug, Eq)
pub(all) struct InstanceIdentifierStep {
  name : QualifiedName
  predicates : Array[InstanceIdentifierPredicate]
}

///|
#derive(@debug.Debug, Eq)
pub(all) enum InstanceIdentifierPredicate {
  Key(QualifiedName, String)
  LeafListValue(String)
  Position(UInt64)
}

///|
fn error_at(
  code : @diagnostic.ErrorCode,
  message : String,
  location : @diagnostic.SourceSpan,
) -> @diagnostic.MoonconfError {
  @diagnostic.MoonconfError::from_diagnostic(
    @diagnostic.Diagnostic::make(code, message, location=Some(location)),
  )
}
