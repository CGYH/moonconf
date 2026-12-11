///|
test "stage A config and status inheritance reject illegal restoration and stale references" {
  expect_schema_failure(
    [
      schema_source(
        "bad-config", "module bad-config { yang-version 1.1; namespace \"urn:a:bad-config\"; prefix b; container state { config false; leaf invalid { type string; config true; } } }",
      ),
    ],
    YangSyntaxError,
    None,
  )
  expect_schema_failure(
    [
      schema_source(
        "bad-status", "module bad-status { yang-version 1.1; namespace \"urn:a:bad-status\"; prefix b; typedef old { type string; status obsolete; } leaf current { type old; status current; } }",
      ),
    ],
    YangSyntaxError,
    None,
  )
  let schema = stage_a_schema(
    "module inherited { yang-version 1.1; namespace \"urn:a:inherited\"; prefix i; container state { config false; status deprecated; leaf value { type string; } } }",
  )
  assert_eq(
    schema.roots[0].children[0].effective_config(
      schema.roots[0].effective_config(true),
    ),
    false,
  )
  assert_eq(
    schema.roots[0].children[0].effective_status(
      schema.roots[0].effective_status("current"),
    ),
    "deprecated",
  )
}

///|
test "stage A decimal ranges and multi-layer length are narrowed and enforced" {
  let text = "module layered-a { yang-version 1.1; namespace \"urn:a:layered\"; prefix l; typedef base { type decimal64 { fraction-digits 2; range \"0.00..10.00\"; } } typedef derived { type base { range \"1.00..max\"; } } typedef text { type string { length \"1..10\"; } } typedef shorter { type text { length \"2..max\"; } } leaf value { type derived; } leaf name { type shorter; } }"
  let outcome = Ok(build_schema([schema_source("layered-a", text)], limits())) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) =>
      fail(
        error.diagnostic().message_zh +
        " at=" +
        error.diagnostic().location.unwrap().line.unwrap().to_string() +
        ":" +
        error.diagnostic().location.unwrap().column.unwrap().to_string(),
      )
    Ok(schema) => {
      assert_eq(
        parse_yang_value(schema.roots[0].type_ref.unwrap(), "1.00"),
        Decimal64({ lexical: "1.00", fraction_digits: 2, }),
      )
      expect_value_failure(
        schema.roots[0].type_ref.unwrap(),
        "0.00",
        "outside_declared_range",
        None,
      )
      expect_value_failure(
        schema.roots[0].type_ref.unwrap(),
        "10.01",
        "outside_declared_range",
        None,
      )
      assert_eq(
        parse_yang_value(schema.roots[1].type_ref.unwrap(), "ab"),
        Text("ab"),
      )
      expect_value_failure(
        schema.roots[1].type_ref.unwrap(),
        "a",
        "outside_declared_length",
        None,
      )
    }
  }
  expect_schema_failure(
    [
      schema_source(
        "bad-length", "module bad-length { yang-version 1.1; namespace \"urn:a:bad-length\"; prefix b; typedef text { type string { length \"1..10\"; } } leaf bad { type text { length \"0..max\"; } } }",
      ),
    ],
    YangSyntaxError,
    None,
  )
}
