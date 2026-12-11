///|
fn limits() -> @profile.ProcessingLimits {
  @profile.ProcessingLimits::default()
}

///|
fn module_source(text : String) -> YangSource {
  { name: "test.yang", text, }
}

///|
test "YANG parser preserves statements revisions and source positions" {
  let document = parse_yang(
    module_source(
      "module demo {\n  yang-version 1.1;\n  namespace \"urn:demo\";\n  prefix d;\n  revision \"2026-12-06\";\n  revision \"2026-01-01\";\n  container root {\n    leaf name { type string; }\n  }\n}",
    ),
    limits(),
  )
  assert_eq(document.kind, Module)
  assert_eq(document.name, "demo")
  assert_eq(document.namespace_uri, "urn:demo")
  assert_eq(document.revisions().length(), 2)
  assert_eq(document.revisions()[0].value, "2026-12-06")
  let container = document.root.child("container").unwrap()
  assert_eq(container.location.line, Some(7))
  assert_eq(container.location.column, Some(3))
  assert_eq(
    container.child("leaf").unwrap().child("type").unwrap().arg(),
    "string",
  )
}

///|
test "YANG parser handles comments quoted concatenation and submodule" {
  let document = parse_yang(
    module_source(
      "submodule part { /* c */ yang-version 1.1; belongs-to root { prefix r; } description \"a\" + 'b'; }",
    ),
    limits(),
  )
  assert_eq(document.kind, Submodule)
  assert_eq(document.belongs_to, Some("root"))
  assert_eq(document.prefix, "r")
  assert_eq(document.root.child("description").unwrap().arg(), "ab")
}

///|
fn expect_yang_error(text : String, code : @diagnostic.ErrorCode) -> Unit raise {
  let outcome = Ok(parse_yang(module_source(text), limits())) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) => assert_eq(error.diagnostic().code, code)
    Ok(_) => fail("expected YANG failure")
  }
}

///|
test "YANG parser rejects truncation unsupported statements and extra roots" {
  expect_yang_error("module x { yang-version 1.1;", YangSyntaxError)
  expect_yang_error(
    "module x { yang-version 1.1; namespace \"urn:x\"; prefix x; unknown-extension \"true\"; }",
    YangUnsupportedStatement,
  )
  expect_yang_error(
    "module x { yang-version 1.1; namespace \"urn:x\"; prefix x; } module y { yang-version 1.1; namespace \"urn:y\"; prefix y; }",
    YangSyntaxError,
  )
}
