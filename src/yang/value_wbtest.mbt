///|
fn value_type(
  builtin : BuiltinType,
  enum_values~ : Array[String] = [],
  bit_values~ : Array[String] = [],
  fraction_digits~ : Int32? = None,
  path~ : String? = None,
  bases~ : Array[String] = [],
  range~ : String? = None,
) -> TypeRef {
  {
    lexical: builtin.as_string(),
    builtin,
    typedef_name: None,
    constraints: {
      enum_values,
      bit_values,
      fraction_digits,
      path,
      bases,
      range,
      ranges: match range {
        Some(value) => [value]
        None => []
      },
      lengths: [],
      length_minimum: None,
      length_maximum: None,
      patterns: [],
      members: [],
      require_instance: None,
      type_default: None,
    },
    location: @diagnostic.SourceSpan::unknown("value-test.yang"),
    definition_location: None,
    default_value: None,
  }
}

///|
fn value_context(diagnostic : @diagnostic.Diagnostic, name : String) -> String? {
  for field in diagnostic.context {
    if field.name == name {
      return Some(field.value)
    }
  }
  None
}

///|
fn expect_value_failure(
  type_ref : TypeRef,
  text : String,
  reason : String,
  bound : String?,
) -> Unit raise {
  let outcome = Ok(
    parse_yang_value(
      type_ref,
      text,
      location=Some(@diagnostic.SourceSpan::unknown("value-input.xml")),
    ),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code, YangValueTypeError)
      assert_eq(value_context(diagnostic, "reason"), Some(reason))
      assert_eq(value_context(diagnostic, "bound"), bound)
      assert_eq(diagnostic.location.unwrap().source_name, "value-input.xml")
    }
    Ok(_) => fail("expected YANG value failure: " + text)
  }
}

///|
fn assert_signed_value(type_ref : TypeRef, text : String) -> Unit raise {
  match parse_yang_value(type_ref, text) {
    Signed(value) => assert_eq(value.to_string(), text)
    _ => fail("expected signed value")
  }
}

///|
fn assert_unsigned_value(type_ref : TypeRef, text : String) -> Unit raise {
  match parse_yang_value(type_ref, text) {
    Unsigned(value) => assert_eq(value.to_string(), text)
    _ => fail("expected unsigned value")
  }
}

///|
test "all signed integer widths preserve exact boundaries and reject overflow" {
  let cases = [
    (Int8, "-128", "127", "-129", "128"),
    (Int16, "-32768", "32767", "-32769", "32768"),
    (Int32, "-2147483648", "2147483647", "-2147483649", "2147483648"),
    (
      Int64,
      "-9223372036854775808",
      "9223372036854775807",
      "-9223372036854775809",
      "9223372036854775808",
    ),
  ]
  for item in cases {
    let type_ref = value_type(item.0)
    assert_signed_value(type_ref, item.1)
    assert_signed_value(type_ref, item.2)
    expect_value_failure(type_ref, item.3, "out_of_range", Some("below_min"))
    expect_value_failure(type_ref, item.4, "out_of_range", Some("above_max"))
    expect_value_failure(type_ref, "1_0", "invalid_lexical", None)
  }
}

///|
test "all unsigned integer widths include uint64 maximum without JSON numbers" {
  let cases = [
    (UInt8, "255", "256"),
    (UInt16, "65535", "65536"),
    (UInt32, "4294967295", "4294967296"),
    (UInt64, "18446744073709551615", "18446744073709551616"),
  ]
  for item in cases {
    let type_ref = value_type(item.0)
    assert_unsigned_value(type_ref, "0")
    assert_unsigned_value(type_ref, item.1)
    expect_value_failure(type_ref, "-1", "out_of_range", Some("below_min"))
    expect_value_failure(type_ref, item.2, "out_of_range", Some("above_max"))
  }
}

///|
test "string boolean enumeration bits and binary enforce their P0 contracts" {
  assert_eq(parse_yang_value(value_type(String), "hello"), Text("hello"))
  assert_eq(parse_yang_value(value_type(Boolean), "true"), Boolean(true))
  assert_eq(parse_yang_value(value_type(Boolean), "false"), Boolean(false))
  expect_value_failure(value_type(Boolean), "yes", "invalid_lexical", None)
  let enumeration = value_type(Enumeration, enum_values=["up", "down"])
  assert_eq(parse_yang_value(enumeration, "up"), Enumeration("up"))
  expect_value_failure(enumeration, "sideways", "unknown_enum", None)
  let bits = value_type(Bits, bit_values=["up", "rx", "tx"])
  assert_eq(parse_yang_value(bits, "up  tx"), Bits(["up", "tx"]))
  expect_value_failure(bits, "up unknown", "unknown_bit", None)
  expect_value_failure(bits, "up up", "duplicate_bit", None)
  assert_eq(parse_yang_value(value_type(Binary), "TWFu"), Binary("TWFu"))
  assert_eq(parse_yang_value(value_type(Binary), ""), Binary(""))
  expect_value_failure(value_type(Binary), "TWE", "invalid_base64", None)
  expect_value_failure(value_type(Binary), "=AAA", "invalid_base64", None)
}

///|
test "decimal64 retains lexical precision and checks scaled int64 boundaries" {
  let decimal = value_type(Decimal64, fraction_digits=Some(2))
  match parse_yang_value(decimal, "123.45") {
    Decimal64(value) => {
      assert_eq(value.lexical, "123.45")
      assert_eq(value.fraction_digits, 2)
    }
    _ => fail("expected decimal64")
  }
  expect_value_failure(decimal, "123.4", "invalid_lexical", None)
  expect_value_failure(decimal, "123.456", "invalid_lexical", None)
  let precise = value_type(Decimal64, fraction_digits=Some(18))
  match parse_yang_value(precise, "9.223372036854775807") {
    Decimal64(value) => assert_eq(value.lexical, "9.223372036854775807")
    _ => fail("expected precise decimal64")
  }
  match parse_yang_value(precise, "-9.223372036854775808") {
    Decimal64(value) => assert_eq(value.lexical, "-9.223372036854775808")
    _ => fail("expected precise decimal64 minimum")
  }
  expect_value_failure(
    precise,
    "9.223372036854775808",
    "out_of_range",
    Some("above_max"),
  )
}

///|
test "leafref identityref and declared numeric ranges retain constraints" {
  let leafref = value_type(Leafref, path=Some("/if:interfaces/if:name"))
  assert_eq(parse_yang_value(leafref, "eth0"), Leafref("eth0"))
  expect_value_failure(leafref, "", "empty_leafref", None)
  let identityref = value_type(Identityref, bases=["crypto:base"])
  match parse_yang_value(identityref, "des:des") {
    Identityref(name) => {
      assert_eq(name.prefix, Some("des"))
      assert_eq(name.local_name, "des")
      assert_eq(name.namespace_uri, None)
    }
    _ => fail("expected identityref")
  }
  expect_value_failure(identityref, "bad:name:extra", "invalid_lexical", None)
  expect_value_failure(identityref, "", "invalid_lexical", None)
  let signed = value_type(Int8, range=Some("0..10 | 20..30"))
  assert_signed_value(signed, "10")
  assert_signed_value(signed, "30")
  expect_value_failure(signed, "11", "outside_declared_range", None)
  let unsigned = value_type(UInt16, range=Some("1..1024"))
  assert_unsigned_value(unsigned, "1024")
  expect_value_failure(unsigned, "0", "outside_declared_range", None)
  let decimal = value_type(
    Decimal64,
    fraction_digits=Some(2),
    range=Some("0.00..10.00"),
  )
  assert_eq(
    parse_yang_value(decimal, "10.00"),
    Decimal64({ lexical: "10.00", fraction_digits: 2, }),
  )
  expect_value_failure(decimal, "10.01", "outside_declared_range", None)
}
