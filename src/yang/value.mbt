///|
fn bounded_value(text : String) -> String {
  if text.length() > 160 {
    text[:160].to_owned() + "..."
  } else {
    text
  }
}

///|
fn value_error(
  type_ref : TypeRef,
  text : String,
  reason : String,
  location : @diagnostic.SourceSpan?,
  bound : String?,
) -> @diagnostic.MoonconfError {
  let context : Array[@diagnostic.DiagnosticField] = [
    { name: "type", value: type_ref.builtin.as_string(), },
    { name: "value", value: bounded_value(text), },
    { name: "reason", value: reason, },
  ]
  match bound {
    Some(value) => context.push({ name: "bound", value, })
    None => ()
  }
  @diagnostic.MoonconfError::from_diagnostic(
    @diagnostic.Diagnostic::make(
      YangValueTypeError,
      "YANG 值不符合声明类型 " + type_ref.builtin.as_string(),
      location~,
      context~,
    ),
  )
}

///|
fn digits_only(text : String, start : Int32) -> Bool {
  if start >= text.length() {
    return false
  }
  for index in start..<text.length() {
    let code = text.at(index).to_int()
    if code < 48 || code > 57 {
      return false
    }
  }
  true
}

///|
fn signed_lexical_valid(text : String) -> Bool {
  if text.length() == 0 {
    return false
  }
  let first = text.at(0).to_int()
  let start = if first == 43 || first == 45 { 1 } else { 0 }
  digits_only(text, start)
}

///|
fn unsigned_lexical_valid(text : String) -> Bool {
  if text.length() == 0 {
    return false
  }
  let start = if text.at(0).to_int() == 43 { 1 } else { 0 }
  digits_only(text, start)
}

///|
fn signed_bounds(builtin : BuiltinType) -> (Int64, Int64) {
  match builtin {
    Int8 => (-128L, 127L)
    Int16 => (-32768L, 32767L)
    Int32 => (-2147483648L, 2147483647L)
    Int64 => (-9223372036854775807L - 1L, 9223372036854775807L)
    _ => (-9223372036854775807L - 1L, 9223372036854775807L)
  }
}

///|
fn unsigned_maximum(builtin : BuiltinType) -> UInt64 {
  match builtin {
    UInt8 => 255UL
    UInt16 => 65535UL
    UInt32 => 4294967295UL
    UInt64 => 18446744073709551615UL
    _ => 18446744073709551615UL
  }
}

///|
fn is_signed_integer(builtin : BuiltinType) -> Bool {
  match builtin {
    Int8 | Int16 | Int32 | Int64 => true
    _ => false
  }
}

///|
fn is_unsigned_integer(builtin : BuiltinType) -> Bool {
  match builtin {
    UInt8 | UInt16 | UInt32 | UInt64 => true
    _ => false
  }
}

///|
fn trimmed(text : String) -> String {
  text.trim().to_owned()
}

///|
fn parse_signed_value(
  type_ref : TypeRef,
  text : String,
  location : @diagnostic.SourceSpan?,
) -> YangValue raise @diagnostic.MoonconfError {
  if !signed_lexical_valid(text) {
    raise value_error(type_ref, text, "invalid_lexical", location, None)
  }
  let value = @string.parse_int64(text, radix=10) catch {
    _ => {
      let bound = if text.at(0).to_int() == 45 {
        "below_min"
      } else {
        "above_max"
      }
      raise value_error(type_ref, text, "out_of_range", location, Some(bound))
    }
  }
  let (minimum, maximum) = signed_bounds(type_ref.builtin)
  if value < minimum {
    raise value_error(
      type_ref,
      text,
      "out_of_range",
      location,
      Some("below_min"),
    )
  }
  if value > maximum {
    raise value_error(
      type_ref,
      text,
      "out_of_range",
      location,
      Some("above_max"),
    )
  }
  for range in type_ref.constraints.ranges {
    if !signed_in_range(range, value, type_ref.builtin, type_ref.location) {
      raise value_error(
        type_ref,
        text,
        "outside_declared_range",
        location,
        None,
      )
    }
  }
  Signed(value)
}

///|
fn parse_unsigned_value(
  type_ref : TypeRef,
  text : String,
  location : @diagnostic.SourceSpan?,
) -> YangValue raise @diagnostic.MoonconfError {
  if text.length() > 0 && text.at(0).to_int() == 45 && digits_only(text, 1) {
    raise value_error(
      type_ref,
      text,
      "out_of_range",
      location,
      Some("below_min"),
    )
  }
  if !unsigned_lexical_valid(text) {
    raise value_error(type_ref, text, "invalid_lexical", location, None)
  }
  let value = @string.parse_uint64(text, radix=10) catch {
    _ =>
      raise value_error(
        type_ref,
        text,
        "out_of_range",
        location,
        Some("above_max"),
      )
  }
  if value > unsigned_maximum(type_ref.builtin) {
    raise value_error(
      type_ref,
      text,
      "out_of_range",
      location,
      Some("above_max"),
    )
  }
  for range in type_ref.constraints.ranges {
    if !unsigned_in_range(range, value, type_ref.builtin, type_ref.location) {
      raise value_error(
        type_ref,
        text,
        "outside_declared_range",
        location,
        None,
      )
    }
  }
  Unsigned(value)
}

///|
fn parse_decimal_value(
  type_ref : TypeRef,
  text : String,
  location : @diagnostic.SourceSpan?,
) -> YangValue raise @diagnostic.MoonconfError {
  let fraction_digits = match type_ref.constraints.fraction_digits {
    Some(value) => value
    None =>
      raise error_at(
        YangSyntaxError,
        "decimal64 缺少 fraction-digits",
        type_ref.location,
      )
  }
  let scaled = match decimal_scaled_lexical(text, fraction_digits, true) {
    Some(value) => value
    None => raise value_error(type_ref, text, "invalid_lexical", location, None)
  }
  let value = @string.parse_int64(scaled, radix=10) catch {
    _ => {
      let bound = if text.at(0).to_int() == 45 {
        "below_min"
      } else {
        "above_max"
      }
      raise value_error(type_ref, text, "out_of_range", location, Some(bound))
    }
  }
  for range in type_ref.constraints.ranges {
    if !decimal_in_range(range, value, fraction_digits, type_ref.location) {
      raise value_error(
        type_ref,
        text,
        "outside_declared_range",
        location,
        None,
      )
    }
  }
  Decimal64({ lexical: text, fraction_digits, })
}

///|
fn base64_valid(text : String) -> Bool {
  if text.length() % 4 != 0 {
    return false
  }
  for index in 0..<text.length() {
    let code = text.at(index).to_int()
    let alphabet = (code >= 65 && code <= 90) ||
      (code >= 97 && code <= 122) ||
      (code >= 48 && code <= 57) ||
      code == 43 ||
      code == 47
    if alphabet {
      continue
    }
    if code == 61 {
      let is_last = index == text.length() - 1
      let is_penultimate = index == text.length() - 2 &&
        text.at(text.length() - 1).to_int() == 61
      if !is_last && !is_penultimate {
        return false
      }
    } else {
      return false
    }
  }
  true
}

///|
fn parse_bits_value(
  type_ref : TypeRef,
  text : String,
  location : @diagnostic.SourceSpan?,
) -> YangValue raise @diagnostic.MoonconfError {
  let values = split_words(text)
  let seen : Array[String] = []
  for value in values {
    if !contains_string(type_ref.constraints.bit_values, value) {
      raise value_error(type_ref, text, "unknown_bit", location, None)
    }
    if contains_string(seen, value) {
      raise value_error(type_ref, text, "duplicate_bit", location, None)
    }
    seen.push(value)
  }
  Bits(values)
}

///|
fn parse_identityref_value(
  type_ref : TypeRef,
  text : String,
  location : @diagnostic.SourceSpan?,
) -> YangValue raise @diagnostic.MoonconfError {
  match split_qualified_name(text) {
    Some((prefix, local_name)) =>
      Identityref({ prefix, local_name, namespace_uri: None, })
    None => raise value_error(type_ref, text, "invalid_lexical", location, None)
  }
}

///|
/// Convert one lexical value without passing through Double or JSON numbers.
pub fn parse_yang_value(
  type_ref : TypeRef,
  text : String,
  location~ : @diagnostic.SourceSpan? = None,
) -> YangValue raise @diagnostic.MoonconfError {
  validate_constraints(
    type_ref.builtin,
    type_ref.constraints,
    type_ref.location,
  )
  match type_ref.builtin {
    String | Binary => {
      enforce_value_restrictions(type_ref, text, location)
      if type_ref.builtin == String {
        Text(text)
      } else if base64_valid(text) {
        Binary(text)
      } else {
        raise value_error(type_ref, text, "invalid_base64", location, None)
      }
    }
    Int8 | Int16 | Int32 | Int64 => parse_signed_value(type_ref, text, location)
    UInt8 | UInt16 | UInt32 | UInt64 =>
      parse_unsigned_value(type_ref, text, location)
    Boolean =>
      match text {
        "true" => Boolean(true)
        "false" => Boolean(false)
        _ =>
          raise value_error(type_ref, text, "invalid_lexical", location, None)
      }
    Enumeration =>
      if contains_string(type_ref.constraints.enum_values, text) {
        Enumeration(text)
      } else {
        raise value_error(type_ref, text, "unknown_enum", location, None)
      }
    Bits => parse_bits_value(type_ref, text, location)
    Decimal64 => parse_decimal_value(type_ref, text, location)
    Leafref =>
      if text.length() == 0 {
        raise value_error(type_ref, text, "empty_leafref", location, None)
      } else {
        Leafref(text)
      }
    Identityref => parse_identityref_value(type_ref, text, location)
    Empty => Empty
    Union => {
      for member_type in type_ref.constraints.members {
        let outcome = Ok(parse_yang_value(member_type, text, location~)) catch {
          error => Err(error)
        }
        match outcome {
          Ok(value) => return UnionValue({ member_type, value, })
          Err(_) => ()
        }
      }
      raise value_error(type_ref, text, "no_union_member_match", location, None)
    }
    InstanceIdentifier =>
      InstanceIdentifier(parse_instance_identifier(type_ref, text, location~))
  }
}
