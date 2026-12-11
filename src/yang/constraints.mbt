// Exact range parsing and declaration subset checks (RFC 7950 9.2.4, 9.4.4).

///|
priv struct NumericRange {
  lower : UInt64
  upper : UInt64
  negative_lower : Bool
  negative_upper : Bool
}

///|
fn declaration_number_error(
  message : String,
  location : @diagnostic.SourceSpan,
) -> @diagnostic.MoonconfError {
  error_at(YangSyntaxError, message, location)
}

///|
fn parse_signed_endpoint(
  lexical : String,
  builtin : BuiltinType,
  location : @diagnostic.SourceSpan,
) -> Int64 raise @diagnostic.MoonconfError {
  let text = trimmed(lexical)
  let (minimum, maximum) = signed_bounds(builtin)
  if text == "min" {
    return minimum
  }
  if text == "max" {
    return maximum
  }
  if !signed_lexical_valid(text) {
    raise declaration_number_error(
      "range 的有符号整数边界无效", location,
    )
  }
  let value = @string.parse_int64(text, radix=10) catch {
    _ =>
      raise declaration_number_error(
        "range 的有符号整数边界越界", location,
      )
  }
  if value < minimum || value > maximum {
    raise declaration_number_error(
      "range 边界超出内置类型值域", location,
    )
  }
  value
}

///|
fn parse_unsigned_endpoint(
  lexical : String,
  builtin : BuiltinType,
  location : @diagnostic.SourceSpan,
) -> UInt64 raise @diagnostic.MoonconfError {
  let text = trimmed(lexical)
  if text == "min" {
    return 0UL
  }
  if text == "max" {
    return unsigned_maximum(builtin)
  }
  if !unsigned_lexical_valid(text) {
    raise declaration_number_error(
      "range 的无符号整数边界无效", location,
    )
  }
  let value = @string.parse_uint64(text, radix=10) catch {
    _ =>
      raise declaration_number_error(
        "range 的无符号整数边界越界", location,
      )
  }
  if value > unsigned_maximum(builtin) {
    raise declaration_number_error(
      "range 边界超出内置类型值域", location,
    )
  }
  value
}

///|
fn decimal_scaled_lexical(
  text : String,
  fraction_digits : Int32,
  exact_fraction : Bool,
) -> String? {
  if text.length() == 0 {
    return None
  }
  let negative = text.at(0).to_int() == 45
  let start = if negative || text.at(0).to_int() == 43 { 1 } else { 0 }
  if start >= text.length() {
    return None
  }
  let unsigned = text[start:].to_owned()
  let (whole, fraction, has_point) = match unsigned.split_once(".") {
    Some((left, right)) =>
      if right.contains(".") {
        return None
      } else {
        (left.to_owned(), right.to_owned(), true)
      }
    None => (unsigned, "", false)
  }
  if !digits_only(whole, 0) {
    return None
  }
  if has_point && !digits_only(fraction, 0) {
    return None
  }
  if fraction.length() > fraction_digits {
    return None
  }
  if exact_fraction && has_point && fraction.length() != fraction_digits {
    return None
  }
  let padded = fraction + "0".repeat(fraction_digits - fraction.length())
  Some((if negative { "-" } else { "" }) + whole + padded)
}

///|
fn parse_decimal_endpoint(
  lexical : String,
  fraction_digits : Int32,
  location : @diagnostic.SourceSpan,
) -> Int64 raise @diagnostic.MoonconfError {
  let text = trimmed(lexical)
  if text == "min" {
    return -9223372036854775807L - 1L
  }
  if text == "max" {
    return 9223372036854775807L
  }
  match decimal_scaled_lexical(text, fraction_digits, false) {
    Some(scaled) =>
      @string.parse_int64(scaled, radix=10) catch {
        _ =>
          raise declaration_number_error(
            "decimal64 range 边界越界", location,
          )
      }
    None =>
      raise declaration_number_error("decimal64 range 边界无效", location)
  }
}

///|
fn compare_numeric(left : (UInt64, Bool), right : (UInt64, Bool)) -> Int32 {
  if left.1 != right.1 {
    return if left.1 { -1 } else { 1 }
  }
  if left.0 == right.0 {
    return 0
  }
  if left.1 {
    return if left.0 > right.0 { -1 } else { 1 }
  }
  if left.0 < right.0 {
    -1
  } else {
    1
  }
}

///|
fn numeric_ranges(
  builtin : BuiltinType,
  expression : String,
  constraints : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Array[NumericRange] raise @diagnostic.MoonconfError {
  if !is_signed_integer(builtin) &&
    !is_unsigned_integer(builtin) &&
    builtin != Decimal64 {
    raise error_at(
      YangUnsupportedStatement,
      "该内置类型不支持 range 限制",
      location,
    )
  }
  let result : Array[NumericRange] = []
  for alternative in expression.split("|") {
    let part = trimmed(alternative.to_owned())
    if part.length() == 0 {
      raise declaration_number_error("range 不能包含空分支", location)
    }
    let (lower_text, upper_text) = match part.split_once("..") {
      Some((lower, upper)) => (lower.to_owned(), upper.to_owned())
      None => (part, part)
    }
    if lower_text.contains("..") || upper_text.contains("..") {
      raise declaration_number_error("range 分支含有多余 ..", location)
    }
    let (lower, upper, negative_lower, negative_upper) = if is_signed_integer(
        builtin,
      ) {
      let lo = parse_signed_endpoint(lower_text, builtin, location)
      let hi = parse_signed_endpoint(upper_text, builtin, location)
      (
        if lo < 0L {
          (0L - lo).reinterpret_as_uint64()
        } else {
          lo.reinterpret_as_uint64()
        },
        if hi < 0L {
          (0L - hi).reinterpret_as_uint64()
        } else {
          hi.reinterpret_as_uint64()
        },
        lo < 0L,
        hi < 0L,
      )
    } else if is_unsigned_integer(builtin) {
      (
        parse_unsigned_endpoint(lower_text, builtin, location),
        parse_unsigned_endpoint(upper_text, builtin, location),
        false,
        false,
      )
    } else {
      let digits = match constraints.fraction_digits {
        Some(value) => value
        None =>
          raise declaration_number_error(
            "decimal64 缺少 fraction-digits", location,
          )
      }
      let lo = parse_decimal_endpoint(lower_text, digits, location)
      let hi = parse_decimal_endpoint(upper_text, digits, location)
      (
        if lo < 0L {
          (0L - lo).reinterpret_as_uint64()
        } else {
          lo.reinterpret_as_uint64()
        },
        if hi < 0L {
          (0L - hi).reinterpret_as_uint64()
        } else {
          hi.reinterpret_as_uint64()
        },
        lo < 0L,
        hi < 0L,
      )
    }
    if compare_numeric((lower, negative_lower), (upper, negative_upper)) > 0 {
      raise declaration_number_error("range 下界不能大于上界", location)
    }
    if result.length() > 0 &&
      compare_numeric(
        (lower, negative_lower),
        (
          result[result.length() - 1].upper,
          result[result.length() - 1].negative_upper,
        ),
      ) <=
      0 {
      raise declaration_number_error(
        "range 必须按升序排列且互不重叠", location,
      )
    }
    result.push({ lower, upper, negative_lower, negative_upper, })
  }
  if result.length() == 0 {
    raise declaration_number_error("range 不能为空", location)
  }
  result
}

///|
fn validate_declared_range(
  builtin : BuiltinType,
  range : String,
  constraints : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  numeric_ranges(builtin, range, constraints, location) |> ignore
}

///|
fn signed_in_range(
  range : String,
  value : Int64,
  builtin : BuiltinType,
  location : @diagnostic.SourceSpan,
) -> Bool raise @diagnostic.MoonconfError {
  for part in numeric_ranges(builtin, range, TypeConstraints::empty(), location) {
    let value_number = if value < 0L {
      ((0L - value).reinterpret_as_uint64(), true)
    } else {
      (value.reinterpret_as_uint64(), false)
    }
    if compare_numeric(value_number, (part.lower, part.negative_lower)) >= 0 &&
      compare_numeric(value_number, (part.upper, part.negative_upper)) <= 0 {
      return true
    }
  }
  false
}

///|
fn unsigned_in_range(
  range : String,
  value : UInt64,
  builtin : BuiltinType,
  location : @diagnostic.SourceSpan,
) -> Bool raise @diagnostic.MoonconfError {
  for alternative in range.split("|") {
    let part = trimmed(alternative.to_owned())
    let (lower_text, upper_text) = match part.split_once("..") {
      Some((lower, upper)) => (lower.to_owned(), upper.to_owned())
      None => (part, part)
    }
    if value >= parse_unsigned_endpoint(lower_text, builtin, location) &&
      value <= parse_unsigned_endpoint(upper_text, builtin, location) {
      return true
    }
  }
  false
}

///|
fn decimal_in_range(
  range : String,
  value : Int64,
  fraction_digits : Int32,
  location : @diagnostic.SourceSpan,
) -> Bool raise @diagnostic.MoonconfError {
  let constraints = {
    ..TypeConstraints::empty(),
    fraction_digits: Some(fraction_digits),
  }
  for
    part in effective_numeric_ranges(
      Decimal64,
      { ..constraints, ranges: [range], },
      location,
    ) {
    let value_number = if value < 0L {
      ((0L - value).reinterpret_as_uint64(), true)
    } else {
      (value.reinterpret_as_uint64(), false)
    }
    if compare_numeric(value_number, (part.lower, part.negative_lower)) >= 0 &&
      compare_numeric(value_number, (part.upper, part.negative_upper)) <= 0 {
      return true
    }
  }
  false
}

///|
fn parse_length_bound(
  text : String,
  location : @diagnostic.SourceSpan,
) -> UInt64 raise @diagnostic.MoonconfError {
  let value = trimmed(text)
  if value == "min" {
    return 0UL
  }
  if value == "max" {
    return 18446744073709551615UL
  }
  if !unsigned_lexical_valid(value) {
    raise declaration_number_error(
      "length 边界必须是非负整数、min 或 max", location,
    )
  }
  @string.parse_uint64(value, radix=10) catch {
    _ => raise declaration_number_error("length 边界超出 uint64", location)
  }
}

///|
fn length_ranges(
  text : String,
  location : @diagnostic.SourceSpan,
) -> Array[(UInt64, UInt64)] raise @diagnostic.MoonconfError {
  let result : Array[(UInt64, UInt64)] = []
  for alternative in text.split("|") {
    let part = trimmed(alternative.to_owned())
    if part.length() == 0 {
      raise declaration_number_error("length 不能包含空分支", location)
    }
    let (lo, hi) = match part.split_once("..") {
      Some((left, right)) => (left.to_owned(), right.to_owned())
      None => (part, part)
    }
    let lower = parse_length_bound(lo, location)
    let upper = parse_length_bound(hi, location)
    if lower > upper {
      raise declaration_number_error(
        "length 下界不能大于上界", location,
      )
    }
    if result.length() > 0 && lower <= result[result.length() - 1].1 {
      raise declaration_number_error(
        "length 必须按升序排列且互不重叠", location,
      )
    }
    result.push((lower, upper))
  }
  if result.length() == 0 {
    raise declaration_number_error("length 不能为空", location)
  }
  result
}

///|
fn validate_declared_length(
  text : String,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  length_ranges(text, location) |> ignore
}

///|
fn signed_endpoint_number(
  text : String,
  builtin : BuiltinType,
  parent : Array[NumericRange],
  lower_bound : Bool,
  location : @diagnostic.SourceSpan,
) -> (UInt64, Bool) raise @diagnostic.MoonconfError {
  let keyword = if lower_bound { "min" } else { "max" }
  if trimmed(text) == keyword && parent.length() > 0 {
    let range = if lower_bound {
      parent[0]
    } else {
      parent[parent.length() - 1]
    }
    return if lower_bound {
      (range.lower, range.negative_lower)
    } else {
      (range.upper, range.negative_upper)
    }
  }
  let value = parse_signed_endpoint(text, builtin, location)
  if value < 0L {
    ((0L - value).reinterpret_as_uint64(), true)
  } else {
    (value.reinterpret_as_uint64(), false)
  }
}

///|
fn relative_numeric_ranges(
  builtin : BuiltinType,
  expression : String,
  constraints : TypeConstraints,
  parent : Array[NumericRange],
  location : @diagnostic.SourceSpan,
) -> Array[NumericRange] raise @diagnostic.MoonconfError {
  if parent.length() == 0 {
    return numeric_ranges(builtin, expression, constraints, location)
  }
  if is_signed_integer(builtin) {
    let result : Array[NumericRange] = []
    for alternative in expression.split("|") {
      let part = trimmed(alternative.to_owned())
      let (lo, hi) = match part.split_once("..") {
        Some((left, right)) => (left.to_owned(), right.to_owned())
        None => (part, part)
      }
      let lower = signed_endpoint_number(lo, builtin, parent, true, location)
      let upper = signed_endpoint_number(hi, builtin, parent, false, location)
      if compare_numeric(lower, upper) > 0 {
        raise declaration_number_error(
          "range 下界不能大于上界", location,
        )
      }
      result.push({
        lower: lower.0,
        upper: upper.0,
        negative_lower: lower.1,
        negative_upper: upper.1,
      })
    }
    return result
  }
  numeric_ranges(builtin, expression, constraints, location)
}

///|

///|
fn effective_length_ranges(
  constraints : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Array[(UInt64, UInt64)] raise @diagnostic.MoonconfError {
  let mut result = [(0UL, 18446744073709551615UL)]
  let mut index = constraints.lengths.length() - 1
  while index >= 0 {
    let parent_min = result[0].0
    let parent_max = result[result.length() - 1].1
    result = relative_length_ranges(
      constraints.lengths[index],
      parent_min,
      parent_max,
      location,
    )
    if result.length() == 0 {
      raise declaration_number_error("派生 length 形成空值域", location)
    }
    if result[0].0 < parent_min || result[result.length() - 1].1 > parent_max {
      raise declaration_number_error(
        "派生 length 不得放宽基础类型", location,
      )
    }
    index -= 1
  }
  result
}

///|
fn relative_length_ranges(
  text : String,
  parent_min : UInt64,
  parent_max : UInt64,
  location : @diagnostic.SourceSpan,
) -> Array[(UInt64, UInt64)] raise @diagnostic.MoonconfError {
  let result : Array[(UInt64, UInt64)] = []
  for alternative in text.split("|") {
    let part = trimmed(alternative.to_owned())
    let (lo, hi) = match part.split_once("..") {
      Some((left, right)) => (left.to_owned(), right.to_owned())
      None => (part, part)
    }
    let lower = if trimmed(lo) == "min" {
      parent_min
    } else {
      parse_length_bound(lo, location)
    }
    let upper = if trimmed(hi) == "max" {
      parent_max
    } else {
      parse_length_bound(hi, location)
    }
    if lower > upper {
      raise declaration_number_error(
        "length 下界不能大于上界", location,
      )
    }
    if result.length() > 0 && lower <= result[result.length() - 1].1 {
      raise declaration_number_error(
        "length 必须按升序排列且互不重叠", location,
      )
    }
    result.push((lower, upper))
  }
  result
}

///|
fn decimal_number_to_parts(value : Int64) -> (UInt64, Bool) {
  if value < 0L {
    ((0L - value).reinterpret_as_uint64(), true)
  } else {
    (value.reinterpret_as_uint64(), false)
  }
}

///|
fn decimal_relative_ranges(
  expression : String,
  digits : Int32,
  parent : Array[NumericRange],
  location : @diagnostic.SourceSpan,
) -> Array[NumericRange] raise @diagnostic.MoonconfError {
  let result : Array[NumericRange] = []
  for alternative in expression.split("|") {
    let part = trimmed(alternative.to_owned())
    let (lo, hi) = match part.split_once("..") {
      Some((left, right)) => (left.to_owned(), right.to_owned())
      None => (part, part)
    }
    let lower = if trimmed(lo) == "min" && parent.length() > 0 {
      (parent[0].lower, parent[0].negative_lower)
    } else {
      decimal_number_to_parts(parse_decimal_endpoint(lo, digits, location))
    }
    let upper = if trimmed(hi) == "max" && parent.length() > 0 {
      (
        parent[parent.length() - 1].upper,
        parent[parent.length() - 1].negative_upper,
      )
    } else {
      decimal_number_to_parts(parse_decimal_endpoint(hi, digits, location))
    }
    if compare_numeric(lower, upper) > 0 {
      raise declaration_number_error("range 下界不能大于上界", location)
    }
    if result.length() > 0 &&
      compare_numeric(
        lower,
        (
          result[result.length() - 1].upper,
          result[result.length() - 1].negative_upper,
        ),
      ) <=
      0 {
      raise declaration_number_error(
        "range 必须按升序排列且互不重叠", location,
      )
    }
    result.push({
      lower: lower.0,
      upper: upper.0,
      negative_lower: lower.1,
      negative_upper: upper.1,
    })
  }
  result
}

///|
fn effective_numeric_ranges(
  builtin : BuiltinType,
  constraints : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Array[NumericRange] raise @diagnostic.MoonconfError {
  let mut result : Array[NumericRange] = []
  let mut index = constraints.ranges.length() - 1
  while index >= 0 {
    result = if builtin == Decimal64 {
      match constraints.fraction_digits {
        Some(digits) =>
          decimal_relative_ranges(
            constraints.ranges[index],
            digits,
            result,
            location,
          )
        None =>
          raise declaration_number_error(
            "decimal64 缺少 fraction-digits", location,
          )
      }
    } else {
      relative_numeric_ranges(
        builtin,
        constraints.ranges[index],
        constraints,
        result,
        location,
      )
    }
    index -= 1
  }
  result
}

///|
fn validate_restriction_subsets(
  builtin : BuiltinType,
  constraints : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  // Arrays are ordered outermost restriction to base restriction.
  if constraints.ranges.length() > 1 {
    for i in 0..<(constraints.ranges.length() - 1) {
      let base = effective_numeric_ranges(
        builtin,
        { ..constraints, ranges: constraints.ranges[i + 1:].to_owned(), },
        location,
      )
      let outer = if builtin == Decimal64 {
        match constraints.fraction_digits {
          Some(digits) =>
            decimal_relative_ranges(
              constraints.ranges[i],
              digits,
              base,
              location,
            )
          None =>
            raise declaration_number_error(
              "decimal64 缺少 fraction-digits", location,
            )
        }
      } else {
        relative_numeric_ranges(
          builtin,
          constraints.ranges[i],
          constraints,
          base,
          location,
        )
      }
      for candidate in outer {
        let mut covered = false
        for allowed in base {
          if compare_numeric(
              (candidate.lower, candidate.negative_lower),
              (allowed.lower, allowed.negative_lower),
            ) >=
            0 &&
            compare_numeric(
              (candidate.upper, candidate.negative_upper),
              (allowed.upper, allowed.negative_upper),
            ) <=
            0 {
            covered = true
          }
        }
        if !covered {
          raise declaration_number_error(
            "派生 range 不得放宽基础类型", location,
          )
        }
      }
    }
  }
}

///|
fn binary_octet_length(text : String) -> UInt64 {
  let chars = text.length()
  let padding = if chars >= 2 && text[chars - 2:].to_owned() == "==" {
    2
  } else if chars >= 1 && text[chars - 1:].to_owned() == "=" {
    1
  } else {
    0
  }
  (chars / 4 * 3 - padding).to_uint64()
}

///|
fn enforce_value_restrictions(
  type_ref : TypeRef,
  text : String,
  location : @diagnostic.SourceSpan?,
) -> Unit raise @diagnostic.MoonconfError {
  let actual = if type_ref.builtin == Binary {
    binary_octet_length(text)
  } else {
    let mut count = 0UL
    for _ in text {
      count += 1
    }
    count
  }
  for expression in type_ref.constraints.lengths {
    let parent_min = match type_ref.constraints.length_minimum {
      Some(value) => value
      None => 0UL
    }
    let parent_max = match type_ref.constraints.length_maximum {
      Some(value) => value
      None => 18446744073709551615UL
    }
    let mut found = false
    for
      part in relative_length_ranges(
        expression,
        parent_min,
        parent_max,
        type_ref.location,
      ) {
      if actual >= part.0 && actual <= part.1 {
        found = true
      }
    }
    if !found {
      raise value_error(
        type_ref,
        text,
        "outside_declared_length",
        location,
        None,
      )
    }
  }
  for pattern in type_ref.constraints.patterns {
    let matched = xsd_pattern_matches(
      pattern.expression,
      text,
      type_ref.location,
    )
    if matched == pattern.invert_match {
      let error = value_error(
        type_ref,
        text,
        "pattern_mismatch",
        location,
        None,
      )
      let diagnostic = error.diagnostic()
      diagnostic.context.push({ name: "pattern", value: pattern.expression, })
      match pattern.error_message {
        Some(message) =>
          diagnostic.context.push({ name: "error_message", value: message, })
        None => ()
      }
      match pattern.error_app_tag {
        Some(tag) =>
          diagnostic.context.push({ name: "error_app_tag", value: tag, })
        None => ()
      }
      raise @diagnostic.MoonconfError::from_diagnostic(diagnostic)
    }
  }
}
