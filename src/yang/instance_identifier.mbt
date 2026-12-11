///|
/// RFC 7950 section 14 instance-identifier abbreviated XPath grammar.
priv struct InstancePathParser {
  text : String
  type_ref : TypeRef
  location : @diagnostic.SourceSpan?
  mut pos : Int32
}

///|
fn InstancePathParser::fail(
  self : InstancePathParser,
  reason : String,
) -> @diagnostic.MoonconfError {
  value_error(
    self.type_ref,
    self.text,
    reason + ":" + self.pos.to_string(),
    self.location,
    None,
  )
}

///|
fn InstancePathParser::peek(self : InstancePathParser) -> Int32 {
  if self.pos >= self.text.length() {
    -1
  } else {
    self.text.at(self.pos).to_int()
  }
}

///|
fn InstancePathParser::space(self : InstancePathParser) -> Unit {
  while is_space(self.peek()) {
    self.pos += 1
  }
}

///|
fn identifier_start(code : Int32) -> Bool {
  (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || code == 95
}

///|
fn identifier_part(code : Int32) -> Bool {
  identifier_start(code) ||
  (code >= 48 && code <= 57) ||
  code == 45 ||
  code == 46
}

///|
fn InstancePathParser::identifier(
  self : InstancePathParser,
) -> String raise @diagnostic.MoonconfError {
  let start = self.pos
  if !identifier_start(self.peek()) {
    raise self.fail("invalid_identifier")
  }
  self.pos += 1
  while identifier_part(self.peek()) {
    self.pos += 1
  }
  self.text[start:self.pos].to_owned()
}

///|
fn InstancePathParser::qualified_name(
  self : InstancePathParser,
) -> QualifiedName raise @diagnostic.MoonconfError {
  let first = self.identifier()
  if self.peek() == 58 {
    self.pos += 1
    { prefix: Some(first), local_name: self.identifier(), namespace_uri: None, }
  } else {
    { prefix: None, local_name: first, namespace_uri: None, }
  }
}

///|
fn InstancePathParser::quoted(
  self : InstancePathParser,
) -> String raise @diagnostic.MoonconfError {
  let quote = self.peek()
  if quote != 39 && quote != 34 {
    raise self.fail("quoted_string_required")
  }
  self.pos += 1
  let start = self.pos
  while self.pos < self.text.length() && self.peek() != quote {
    self.pos += 1
  }
  if self.peek() != quote {
    raise self.fail("unterminated_quoted_string")
  }
  let result = self.text[start:self.pos].to_owned()
  self.pos += 1
  result
}

///|
fn InstancePathParser::predicate(
  self : InstancePathParser,
) -> InstanceIdentifierPredicate raise @diagnostic.MoonconfError {
  self.pos += 1
  self.space()
  let result = if self.peek() == 46 {
    self.pos += 1
    self.space()
    if self.peek() != 61 {
      raise self.fail("leaf_list_equality_required")
    }
    self.pos += 1
    self.space()
    LeafListValue(self.quoted())
  } else if self.peek() >= 49 && self.peek() <= 57 {
    let start = self.pos
    self.pos += 1
    while self.peek() >= 48 && self.peek() <= 57 {
      self.pos += 1
    }
    let lexical = self.text[start:self.pos].to_owned()
    let position = @string.parse_uint64(lexical, radix=10) catch {
      _ => raise self.fail("position_out_of_range")
    }
    Position(position)
  } else {
    let key = self.qualified_name()
    self.space()
    if self.peek() != 61 {
      raise self.fail("key_equality_required")
    }
    self.pos += 1
    self.space()
    Key(key, self.quoted())
  }
  self.space()
  if self.peek() != 93 {
    raise self.fail("unterminated_predicate")
  }
  self.pos += 1
  result
}

///|
fn InstancePathParser::step(
  self : InstancePathParser,
) -> InstanceIdentifierStep raise @diagnostic.MoonconfError {
  let name = self.qualified_name()
  let predicates : Array[InstanceIdentifierPredicate] = []
  while self.peek() == 91 {
    let predicate = self.predicate()
    match predicate {
      Key(key, _) =>
        for previous in predicates {
          match previous {
            Key(other, _) =>
              if key.prefix == other.prefix &&
                key.local_name == other.local_name {
                raise self.fail("duplicate_key_predicate")
              }
            _ => ()
          }
        }
      _ => ()
    }
    if predicates.length() > 0 &&
      (predicate is LeafListValue(_) || predicate is Position(_)) {
      raise self.fail("multiple_non_key_predicates")
    }
    if predicate is Key(_, _) {
      for previous in predicates {
        if !(previous is Key(_, _)) {
          raise self.fail("mixed_predicate_kinds")
        }
      }
    }
    predicates.push(predicate)
  }
  { name, predicates, }
}

///|
/// Parse only instance-identifier grammar; no XPath or data-tree evaluation.
pub fn parse_instance_identifier(
  type_ref : TypeRef,
  text : String,
  location~ : @diagnostic.SourceSpan? = None,
) -> InstanceIdentifierValue raise @diagnostic.MoonconfError {
  if type_ref.builtin != InstanceIdentifier {
    raise value_error(
      type_ref,
      text,
      "instance_identifier_type_required",
      location,
      None,
    )
  }
  let parser = { text, type_ref, location, pos: 0, }
  let steps : Array[InstanceIdentifierStep] = []
  while parser.pos < text.length() {
    if parser.peek() != 47 {
      raise parser.fail("absolute_path_required")
    }
    parser.pos += 1
    steps.push(parser.step())
  }
  if steps.length() == 0 {
    raise parser.fail("path_step_required")
  }
  { lexical: text, steps, }
}

///|
fn qualified_name_semantic_eq(
  left : QualifiedName,
  right : QualifiedName,
) -> Bool {
  if left.local_name != right.local_name {
    return false
  }
  match (left.namespace_uri, right.namespace_uri) {
    (Some(left_uri), Some(right_uri)) => left_uri == right_uri
    _ => left.prefix == right.prefix
  }
}

///|
/// Instance identifier semantics use namespace URIs, not local XML prefixes.
pub fn InstanceIdentifierValue::semantic_eq(
  self : InstanceIdentifierValue,
  other : InstanceIdentifierValue,
) -> Bool {
  if self.steps.length() != other.steps.length() {
    return false
  }
  for index in 0..<self.steps.length() {
    let left = self.steps[index]
    let right = other.steps[index]
    if !qualified_name_semantic_eq(left.name, right.name) ||
      left.predicates.length() != right.predicates.length() {
      return false
    }
    for predicate_index in 0..<left.predicates.length() {
      match
        (left.predicates[predicate_index], right.predicates[predicate_index]) {
        (Key(left_key, left_value), Key(right_key, right_value)) =>
          if !qualified_name_semantic_eq(left_key, right_key) ||
            left_value != right_value {
            return false
          }
        (LeafListValue(left_value), LeafListValue(right_value)) =>
          if left_value != right_value {
            return false
          }
        (Position(left_value), Position(right_value)) =>
          if left_value != right_value {
            return false
          }
        _ => return false
      }
    }
  }
  true
}

///|
pub fn yang_value_semantic_eq(left : YangValue, right : YangValue) -> Bool {
  match (left, right) {
    (InstanceIdentifier(left_path), InstanceIdentifier(right_path)) =>
      left_path.semantic_eq(right_path)
    (UnionValue(left_union), UnionValue(right_union)) =>
      left_union.member_type.builtin == right_union.member_type.builtin &&
      yang_value_semantic_eq(left_union.value, right_union.value)
    _ => left == right
  }
}
