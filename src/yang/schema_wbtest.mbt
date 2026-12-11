///|
fn schema_source(name : String, text : String) -> YangSource {
  { name, text, }
}

///|
fn schema_child(node : SchemaNode, name : String) -> SchemaNode raise {
  for child in node.children {
    if child.name == name {
      return child
    }
  }
  fail("missing schema child: " + name)
}

///|
fn schema_context(
  diagnostic : @diagnostic.Diagnostic,
  name : String,
) -> String? {
  for field in diagnostic.context {
    if field.name == name {
      return Some(field.value)
    }
  }
  None
}

///|
fn expect_schema_failure(
  sources : Array[YangSource],
  code : @diagnostic.ErrorCode,
  reference : String?,
) -> Unit raise {
  let outcome = Ok(build_schema(sources, limits())) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code, code)
      assert_true(diagnostic.location is Some(_))
      match reference {
        Some(expected) =>
          assert_eq(schema_context(diagnostic, "reference"), Some(expected))
        None => ()
      }
    }
    Ok(_) =>
      fail(
        "expected schema construction to fail: " +
        sources.map(fn(source) { source.text }).join("\n"),
      )
  }
}

///|
fn reference_label(reference : ResolvedReference) -> String {
  let kind = match reference.kind {
    Import => "import"
    Include => "include"
    Typedef => "typedef"
    Grouping => "grouping"
    Uses => "uses"
  }
  kind + ":" + reference.target
}

///|
test "custom-yang-module-all-p0 builds resolved atomic schema" {
  let sources = [
    schema_source(
      "custom-root", "module custom-root {\n  yang-version 1.1;\n  namespace \"urn:custom:root\";\n  prefix cr;\n  import custom-types { prefix ct; }\n  include custom-part;\n  revision \"2026-12-06\";\n  revision \"2026-01-01\";\n  typedef local-name { type string; }\n  grouping reusable { leaf note { type string; } }\n  container root {\n    leaf id { type ct:identifier; }\n    leaf alias { type local-name; }\n    leaf-list tag { type string; }\n    list item {\n      key \"name\";\n      leaf name { type string; }\n      leaf value { type int32; }\n    }\n    choice transport {\n      case primary { leaf host { type string; } }\n      case secondary { leaf port { type uint16; } }\n    }\n    uses reusable;\n  }\n}",
    ),
    schema_source(
      "custom-types", "module custom-types {\n  yang-version 1.1;\n  namespace \"urn:custom:types\";\n  prefix ct;\n  typedef identifier { type string; }\n}",
    ),
    schema_source(
      "custom-part", "submodule custom-part {\n  yang-version 1.1;\n  belongs-to custom-root { prefix cr; }\n  container extra { leaf enabled { type boolean; } }\n}",
    ),
  ]
  let schema = build_schema(sources, limits())
  assert_eq(schema.documents.length(), 3)
  assert_eq(schema.primary.revisions().length(), 2)
  assert_eq(schema.primary.revisions()[0].value, "2026-12-06")
  assert_eq(schema.primary.revisions()[1].value, "2026-01-01")
  assert_eq(schema.documents[2].namespace_uri, "urn:custom:root")
  assert_eq(schema.roots.length(), 2)
  assert_eq(schema.roots[0].name, "root")
  assert_eq(schema.roots[1].name, "extra")
  let root = schema.roots[0]
  assert_eq(root.children.length(), 6)
  let identifier = schema_child(root, "id").type_ref.unwrap()
  assert_eq(identifier.builtin, String)
  assert_eq(identifier.typedef_name, Some("ct:identifier"))
  assert_eq(identifier.definition_location.unwrap().source_name, "custom-types")
  assert_eq(schema_child(root, "alias").type_ref.unwrap().builtin, String)
  assert_eq(schema_child(root, "item").key_names, ["name"])
  assert_eq(schema_child(root, "transport").cases.length(), 2)
  assert_eq(schema_child(root, "note").origin, ["uses:custom-root:reusable"])
  let labels : Array[String] = []
  for reference in schema.references {
    labels.push(reference_label(reference))
  }
  assert_eq(labels, [
    "import:custom-types", "include:custom-part", "typedef:local-name", "grouping:reusable",
    "uses:reusable",
  ])
  let again = build_schema(sources, limits())
  assert_eq(again, schema)
}

///|
test "schema rejects missing imports includes and invisible prefixes" {
  expect_schema_failure(
    [
      schema_source(
        "root", "module root { yang-version 1.1; namespace \"urn:root\"; prefix r; import absent { prefix a; } }",
      ),
    ],
    YangUnresolvedReference,
    Some("absent"),
  )
  expect_schema_failure(
    [
      schema_source(
        "root", "module root { yang-version 1.1; namespace \"urn:root\"; prefix r; include absent; }",
      ),
    ],
    YangUnresolvedReference,
    Some("absent"),
  )
  expect_schema_failure(
    [
      schema_source(
        "root", "module root { yang-version 1.1; namespace \"urn:root\"; prefix r; leaf value { type nope:name; } }",
      ),
    ],
    YangUnresolvedReference,
    Some("nope:name"),
  )
}

///|
test "schema rejects import include typedef and grouping cycles" {
  expect_schema_failure(
    [
      schema_source(
        "a", "module a { yang-version 1.1; namespace \"urn:a\"; prefix a; import b { prefix b; } }",
      ),
      schema_source(
        "b", "module b { yang-version 1.1; namespace \"urn:b\"; prefix b; import a { prefix a; } }",
      ),
    ],
    YangUnresolvedReference,
    Some("a"),
  )
  expect_schema_failure(
    [
      schema_source(
        "main", "module main { yang-version 1.1; namespace \"urn:main\"; prefix m; include a; }",
      ),
      schema_source(
        "a", "submodule a { yang-version 1.1; belongs-to main { prefix m; } include b; }",
      ),
      schema_source(
        "b", "submodule b { yang-version 1.1; belongs-to main { prefix m; } include a; }",
      ),
    ],
    YangUnresolvedReference,
    Some("a"),
  )
  expect_schema_failure(
    [
      schema_source(
        "types", "module types { yang-version 1.1; namespace \"urn:types\"; prefix t; typedef a { type b; } typedef b { type a; } }",
      ),
    ],
    YangUnresolvedReference,
    Some("b"),
  )
  expect_schema_failure(
    [
      schema_source(
        "groups", "module groups { yang-version 1.1; namespace \"urn:groups\"; prefix g; grouping a { uses b; } grouping b { uses a; } }",
      ),
    ],
    YangUnresolvedReference,
    Some("b"),
  )
}

///|
test "typedef and grouping cycle diagnostics use declaration order" {
  let cases = [
    (
      "types", "module types { yang-version 1.1; namespace \"urn:types\"; prefix t; typedef type-a { type type-b; } typedef type-b { type type-a; } }",
      "typedef", "type-a,type-b,type-a",
    ),
    (
      "groups", "module groups { yang-version 1.1; namespace \"urn:groups\"; prefix g; grouping group-a { uses group-b; } grouping group-b { uses group-a; } }",
      "uses", "group-a,group-b,group-a",
    ),
    (
      "three-types", "module three-types { yang-version 1.1; namespace \"urn:three-types\"; prefix t; typedef type-a { type type-b; } typedef type-b { type type-c; } typedef type-c { type type-a; } }",
      "typedef", "type-a,type-b,type-c,type-a",
    ),
  ]
  for case_ in cases {
    let outcome = Ok(build_schema([schema_source(case_.0, case_.1)], limits())) catch {
      error => Err(error)
    }
    match outcome {
      Err(error) => {
        let diagnostic = error.diagnostic()
        assert_eq(diagnostic.code, YangUnresolvedReference)
        assert_eq(schema_context(diagnostic, "reference_kind"), Some(case_.2))
        assert_eq(schema_context(diagnostic, "cycle"), Some(case_.3))
        assert_true(diagnostic.location is Some(_))
      }
      Ok(_) => fail("expected reference cycle to fail")
    }
  }
}

///|
test "schema rejects duplicate expansion bad keys and unevaluated restrictions" {
  expect_schema_failure(
    [
      schema_source(
        "duplicate", "module duplicate { yang-version 1.1; namespace \"urn:d\"; prefix d; grouping g { leaf value { type string; } } container root { leaf value { type string; } uses g; } }",
      ),
    ],
    YangUnresolvedReference,
    Some("value"),
  )
  expect_schema_failure(
    [
      schema_source(
        "keys", "module keys { yang-version 1.1; namespace \"urn:k\"; prefix k; list item { key \"missing\"; leaf name { type string; } } }",
      ),
    ],
    YangUnresolvedReference,
    Some("missing"),
  )
  expect_schema_failure(
    [
      schema_source(
        "range", "module range { yang-version 1.1; namespace \"urn:r\"; prefix r; leaf value { type int8 { range \"10..1\"; } } }",
      ),
    ],
    YangSyntaxError,
    None,
  )
  expect_schema_failure(
    [
      schema_source(
        "pattern", "module pattern { yang-version 1.1; namespace \"urn:p\"; prefix p; leaf value { type string { pattern \"[\"; } } }",
      ),
    ],
    YangSyntaxError,
    None,
  )
}

///|
test "schema rejects missing required builtin type constraints" {
  let declarations = [
    "type enumeration { }", "type bits { }", "type decimal64;", "type decimal64 { fraction-digits 19; }",
    "type decimal64 { fraction-digits 1_8; }", "type leafref;", "type identityref;",
  ]
  for declaration in declarations {
    expect_schema_failure(
      [
        schema_source(
          "constraints",
          "module constraints { yang-version 1.1; namespace \"urn:constraints\"; prefix c; leaf value { " +
          declaration +
          " } }",
        ),
      ],
      YangSyntaxError,
      None,
    )
  }
}

///|
test "YANG depth limit counts nested containers without rejecting their leaves" {
  let text = "module deep { yang-version 1.1; namespace \"urn:deep\"; prefix d; container l1 { container l2 { container l3 { container l4 { container l5 { leaf value { type string; } } } } } } }"
  let document = parse_yang(schema_source("deep", text), {
    ..limits(),
    max_yang_depth: 5,
  })
  assert_eq(document.name, "deep")
  let outcome = Ok(
    build_schema([schema_source("deep", text)], {
      ..limits(),
      max_yang_depth: 4,
    }),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Err(error) => {
      let diagnostic = error.diagnostic()
      assert_eq(diagnostic.code, InputLimitExceeded)
      assert_eq(schema_context(diagnostic, "item"), Some("yang_depth"))
      assert_eq(schema_context(diagnostic, "actual"), Some("5"))
      assert_eq(schema_context(diagnostic, "limit"), Some("4"))
      assert_true(diagnostic.location is Some(_))
    }
    Ok(_) => fail("five containers must exceed a depth limit of four")
  }
}
