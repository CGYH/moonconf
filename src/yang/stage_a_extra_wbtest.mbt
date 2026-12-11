///|
test "stage A pattern diagnostics and choice default rules" {
  let text = "module more-a { yang-version 1.1; namespace \"urn:a:more\"; prefix m; typedef base-text { type string { length \"1..8\"; } } typedef short-text { type base-text { length \"2..max\"; } } leaf code { type string { pattern '(ab|cd){1,2}[0-9]' { error-message \"invalid code\"; error-app-tag \"bad-code\"; } } } choice endpoint { default named; case named { leaf host { type string; default localhost; } } case numeric { leaf port { type uint16; } } } }"
  let result = Ok(build_schema([schema_source("more-a", text)], limits())) catch {
    error => Err(error)
  }
  match result {
    Err(error) =>
      fail(
        error.diagnostic().code.as_string() +
        " " +
        error.diagnostic().message_zh,
      )
    Ok(schema) => {
      let short_text = schema.primary.root.children_named("typedef")[1]
      assert_eq(short_text.child("type").unwrap().arg(), "base-text")
      let type_ref = schema.roots[0].type_ref.unwrap()
      assert_eq(parse_yang_value(type_ref, "ab1"), Text("ab1"))
      assert_eq(parse_yang_value(type_ref, "cdab9"), Text("cdab9"))
      expect_value_failure(type_ref, "ab", "pattern_mismatch", None)
      let outcome = Ok(parse_yang_value(type_ref, "bad")) catch {
        error => Err(error)
      }
      match outcome {
        Err(error) => {
          assert_eq(
            schema_context(error.diagnostic(), "error_message"),
            Some("invalid code"),
          )
          assert_eq(
            schema_context(error.diagnostic(), "error_app_tag"),
            Some("bad-code"),
          )
          assert_eq(
            schema_context(error.diagnostic(), "pattern"),
            Some("(ab|cd){1,2}[0-9]"),
          )
        }
        Ok(_) => fail("expected diagnostic fields")
      }
      assert_eq(schema.roots[1].cases[0].name, "named")
      assert_eq(schema.roots[1].cases[0].children[0].effective_defaults(), [
        "localhost",
      ])
    }
  }
  expect_schema_failure(
    [
      schema_source(
        "bad-default", "module bad-default { yang-version 1.1; namespace \"urn:a:bad-default\"; prefix b; choice x { default a; case a { leaf required { type string; mandatory true; } } } }",
      ),
    ],
    YangSyntaxError,
    None,
  )
  expect_schema_failure(
    [
      schema_source(
        "missing-default", "module missing-default { yang-version 1.1; namespace \"urn:a:missing-default\"; prefix b; choice x { default absent; case a { leaf value { type string; } } } }",
      ),
    ],
    YangUnresolvedReference,
    Some("absent"),
  )
}
