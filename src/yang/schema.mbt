///|
priv struct Definition {
  document : YangDocument
  statement : YangStatement
}

///|
fn contains_string(values : Array[String], expected : String) -> Bool {
  for value in values {
    if value == expected {
      return true
    }
  }
  false
}

///|
fn join_strings(left : Array[String], right : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for value in left {
    result.push(value)
  }
  for value in right {
    result.push(value)
  }
  result
}

///|
fn with_origin(origin : Array[String], item : String) -> Array[String] {
  join_strings(origin, [item])
}

///|
fn reference_error(
  message : String,
  location : @diagnostic.SourceSpan,
  reference : String,
  reference_kind~ : String? = None,
  cycle~ : Array[String]? = None,
) -> @diagnostic.MoonconfError {
  let context : Array[@diagnostic.DiagnosticField] = [
    { name: "reference", value: reference, },
  ]
  match reference_kind {
    Some(kind) => context.push({ name: "reference_kind", value: kind, })
    None => ()
  }
  match cycle {
    Some(values) => {
      let rendered = StringBuilder()
      for index, value in values {
        if index > 0 {
          rendered.write_string(",")
        }
        rendered.write_string(value)
      }
      context.push({ name: "cycle", value: rendered.to_string(), })
    }
    None => ()
  }
  @diagnostic.MoonconfError::from_diagnostic(
    @diagnostic.Diagnostic::make(
      YangUnresolvedReference,
      message,
      location=Some(location),
      context~,
    ),
  )
}

///|
fn cycle_suffix(stack : Array[String], target : String) -> Array[String] {
  let cycle : Array[String] = []
  let mut active = false
  let target_key = match target.split_once(":") {
    Some((_, local_name)) => local_name.to_owned()
    None => target
  }
  for item in stack {
    let key = match item.split_once(":") {
      Some((_, local_name)) => local_name.to_owned()
      None => item
    }
    if key == target_key {
      active = true
    }
    if active {
      cycle.push(key)
    }
  }
  cycle.push(target_key)
  cycle
}

///|
fn declaration_cycle(
  stack : Array[String],
  target : String,
  document : YangDocument,
  keyword : String,
) -> Array[String] {
  let cycle = cycle_suffix(stack, target)
  if cycle.length() <= 2 {
    return cycle
  }
  let initial = match document.root.children_named(keyword).get(0) {
    Some(statement) => statement.arg()
    None => ""
  }
  let rotated : Array[String] = []
  let mut start = 0
  for index in 0..<(cycle.length() - 1) {
    if cycle[index] == initial {
      start = index
      break
    }
  }
  for offset in 0..<(cycle.length() - 1) {
    rotated.push(cycle[(start + offset) % (cycle.length() - 1)])
  }
  rotated.push(rotated[0])
  rotated
}

///|
fn find_document(
  documents : Array[YangDocument],
  name : String,
) -> YangDocument? {
  for document in documents {
    if document.name == name {
      return Some(document)
    }
  }
  None
}

///|
fn owner_module(
  document : YangDocument,
  documents : Array[YangDocument],
) -> YangDocument raise @diagnostic.MoonconfError {
  match document.kind {
    Module => document
    Submodule =>
      match document.belongs_to {
        Some(parent_name) =>
          match find_document(documents, parent_name) {
            Some(parent) =>
              match parent.kind {
                Module => parent
                Submodule =>
                  raise reference_error(
                    "submodule 的 belongs-to 必须指向 module",
                    document.root.location,
                    parent_name,
                  )
              }
            None =>
              raise reference_error(
                "submodule 的 belongs-to 目标未显式提供",
                document.root.location,
                parent_name,
              )
          }
        None =>
          raise error_at(
            YangSyntaxError,
            "submodule 缺少 belongs-to",
            document.root.location,
          )
      }
  }
}

///|
fn effective_namespace(
  document : YangDocument,
  documents : Array[YangDocument],
) -> String raise @diagnostic.MoonconfError {
  owner_module(document, documents).namespace_uri
}

///|
fn split_qualified_name(text : String) -> (String?, String)? {
  match text.split_once(":") {
    Some((prefix, local_name)) =>
      if prefix.length() == 0 ||
        local_name.length() == 0 ||
        local_name.contains(":") {
        None
      } else {
        Some((Some(prefix.to_owned()), local_name.to_owned()))
      }
    None => if text.length() == 0 { None } else { Some((None, text)) }
  }
}

///|
fn split_words(text : String) -> Array[String] {
  let result : Array[String] = []
  let mut start = 0
  let mut pos = 0
  while pos < text.length() {
    let code = text.at(pos).to_int()
    if is_space(code) {
      if pos > start {
        result.push(text[start:pos].to_owned())
      }
      start = pos + 1
    }
    pos += 1
  }
  if pos > start {
    result.push(text[start:pos].to_owned())
  }
  result
}

///|
fn module_includes(
  document : YangDocument,
  target : String,
  documents : Array[YangDocument],
  visited : Array[String],
) -> Bool {
  if contains_string(visited, document.name) {
    return false
  }
  visited.push(document.name)
  for statement in document.root.children_named("include") {
    if statement.arg() == target {
      return true
    }
    match find_document(documents, statement.arg()) {
      Some(included) =>
        if module_includes(included, target, documents, visited) {
          return true
        }
      None => ()
    }
  }
  false
}

///|
fn validate_revision_date(
  statement : YangStatement,
  target : YangDocument,
) -> Unit raise @diagnostic.MoonconfError {
  match statement.child("revision-date") {
    Some(revision_date) => {
      let expected = revision_date.arg()
      for revision in target.revisions() {
        if revision.value == expected {
          return
        }
      }
      raise reference_error(
        "import/include 指定的 revision-date 在目标文档中不存在",
        revision_date.location,
        target.name + "@" + expected,
      )
    }
    None => ()
  }
}

///|
fn validate_dependencies(
  document : YangDocument,
  documents : Array[YangDocument],
  active : Array[String],
  validated : Array[String],
) -> Unit raise @diagnostic.MoonconfError {
  if contains_string(active, document.name) {
    raise reference_error(
      "YANG import/include 存在循环依赖",
      document.root.location,
      document.name,
      reference_kind=Some(
        if document.kind == Module {
          "import"
        } else {
          "include"
        },
      ),
      cycle=Some(cycle_suffix(active, document.name)),
    )
  }
  if contains_string(validated, document.name) {
    return
  }
  active.push(document.name)
  match document.kind {
    Module => {
      if document.namespace_uri.length() == 0 {
        raise error_at(
          YangSyntaxError,
          "module 的 namespace 不能为空",
          document.root.location,
        )
      }
      if document.prefix.length() == 0 {
        raise error_at(
          YangSyntaxError,
          "module 的 prefix 不能为空",
          document.root.location,
        )
      }
    }
    Submodule => {
      if document.root.child("namespace") is Some(statement) {
        raise error_at(
          YangSyntaxError,
          "submodule 不得声明独立 namespace",
          statement.location,
        )
      }
      let parent = owner_module(document, documents)
      if !module_includes(parent, document.name, documents, []) {
        raise reference_error(
          "submodule 未被其所属 module 显式 include",
          document.root.location,
          document.name,
        )
      }
    }
  }
  let import_prefixes : Array[String] = []
  for statement in document.root.children_named("import") {
    let prefix = required_child(statement, "prefix").arg()
    if prefix.length() == 0 {
      raise error_at(
        YangSyntaxError,
        "import 的 prefix 不能为空",
        statement.location,
      )
    }
    if contains_string(import_prefixes, prefix) {
      raise reference_error(
        "同一文档中 import prefix 重复",
        statement.location,
        prefix,
      )
    }
    import_prefixes.push(prefix)
    match find_document(documents, statement.arg()) {
      Some(target) => {
        match target.kind {
          Module => ()
          Submodule =>
            raise reference_error(
              "import 目标必须是 module",
              statement.location,
              statement.arg(),
            )
        }
        validate_revision_date(statement, target)
        validate_dependencies(target, documents, active, validated)
      }
      None =>
        raise reference_error(
          "import 目标未在调用方 sources 中显式提供",
          statement.location,
          statement.arg(),
          reference_kind=Some("import"),
        )
    }
  }
  for statement in document.root.children_named("include") {
    match find_document(documents, statement.arg()) {
      Some(target) => {
        match target.kind {
          Submodule => ()
          Module =>
            raise reference_error(
              "include 目标必须是 submodule",
              statement.location,
              statement.arg(),
            )
        }
        let owner = owner_module(document, documents)
        if target.belongs_to != Some(owner.name) {
          raise reference_error(
            "include 的 submodule 与所属 module 不一致",
            statement.location,
            statement.arg(),
          )
        }
        validate_revision_date(statement, target)
        validate_dependencies(target, documents, active, validated)
      }
      None =>
        raise reference_error(
          "include 目标未在调用方 sources 中显式提供",
          statement.location,
          statement.arg(),
          reference_kind=Some("include"),
        )
    }
  }
  active.pop() |> ignore
  validated.push(document.name)
}

///|
fn normalize_namespaces(
  documents : Array[YangDocument],
) -> Array[YangDocument] raise @diagnostic.MoonconfError {
  let result : Array[YangDocument] = []
  for document in documents {
    match document.kind {
      Module => result.push(document)
      Submodule =>
        result.push({
          ..document,
          namespace_uri: effective_namespace(document, documents),
        })
    }
  }
  result
}

///|
fn collect_include_family(
  document : YangDocument,
  documents : Array[YangDocument],
  visited : Array[String],
  result : Array[YangDocument],
) -> Unit raise @diagnostic.MoonconfError {
  if contains_string(visited, document.name) {
    return
  }
  visited.push(document.name)
  result.push(document)
  for statement in document.root.children_named("include") {
    match find_document(documents, statement.arg()) {
      Some(target) => collect_include_family(target, documents, visited, result)
      None =>
        raise reference_error(
          "include 目标未显式提供",
          statement.location,
          statement.arg(),
        )
    }
  }
}

///|
fn include_family(
  document : YangDocument,
  documents : Array[YangDocument],
) -> Array[YangDocument] raise @diagnostic.MoonconfError {
  let result : Array[YangDocument] = []
  collect_include_family(
    owner_module(document, documents),
    documents,
    [],
    result,
  )
  result
}

///|
fn imported_with_prefix(
  document : YangDocument,
  prefix : String,
  documents : Array[YangDocument],
) -> YangDocument? raise @diagnostic.MoonconfError {
  for statement in document.root.children_named("import") {
    if required_child(statement, "prefix").arg() == prefix {
      return find_document(documents, statement.arg())
    }
  }
  None
}

///|
fn resolve_prefix(
  document : YangDocument,
  prefix : String,
  documents : Array[YangDocument],
) -> YangDocument? raise @diagnostic.MoonconfError {
  let owner = owner_module(document, documents)
  if prefix == document.prefix || prefix == owner.prefix {
    return Some(owner)
  }
  match imported_with_prefix(document, prefix, documents) {
    Some(target) => return Some(target)
    None => ()
  }
  if document.name != owner.name {
    match imported_with_prefix(owner, prefix, documents) {
      Some(target) => return Some(target)
      None => ()
    }
  }
  None
}

///|
fn find_definition(
  document : YangDocument,
  lexical : String,
  keyword : String,
  documents : Array[YangDocument],
  location : @diagnostic.SourceSpan,
) -> Definition raise @diagnostic.MoonconfError {
  let (prefix, local_name) = match split_qualified_name(lexical) {
    Some(parts) => parts
    None => raise reference_error("YANG 引用名称无效", location, lexical)
  }
  let search_documents = match prefix {
    Some(value) =>
      match resolve_prefix(document, value, documents) {
        Some(target) => include_family(target, documents)
        None =>
          raise reference_error(
            "引用使用了不可见的 prefix", location, lexical,
          )
      }
    None => include_family(document, documents)
  }
  let matches : Array[Definition] = []
  for candidate_document in search_documents {
    for statement in candidate_document.root.children {
      if statement.keyword == keyword && statement.arg() == local_name {
        matches.push({ document: candidate_document, statement, })
      }
    }
  }
  if matches.length() == 0 {
    raise reference_error(
      "YANG " + keyword + " 引用没有可见目标",
      location,
      lexical,
      reference_kind=Some(if keyword == "grouping" { "uses" } else { keyword }),
    )
  }
  if matches.length() > 1 {
    raise reference_error(
      "YANG " + keyword + " 定义重复",
      location,
      lexical,
    )
  }
  matches[0]
}

///|
fn parse_fraction_digits(
  statement : YangStatement,
) -> Int32 raise @diagnostic.MoonconfError {
  let lexical = statement.arg()
  if !digits_only(lexical, 0) {
    raise error_at(
      YangSyntaxError,
      "fraction-digits 必须只包含十进制数字",
      statement.location,
    )
  }
  let value = @string.parse_int64(lexical, radix=10) catch {
    _ =>
      raise error_at(
        YangSyntaxError,
        "fraction-digits 必须是 1..18 的整数",
        statement.location,
      )
  }
  if value < 1L || value > 18L {
    raise error_at(
      YangSyntaxError,
      "fraction-digits 必须位于 1..18",
      statement.location,
    )
  }
  value.to_int()
}

///|
fn constraints_from_statement(
  statement : YangStatement,
) -> TypeConstraints raise @diagnostic.MoonconfError {
  if statement.children_named("range").length() > 1 ||
    statement.children_named("length").length() > 1 ||
    statement.children_named("fraction-digits").length() > 1 ||
    statement.children_named("path").length() > 1 ||
    statement.children_named("require-instance").length() > 1 {
    raise error_at(
      YangSyntaxError,
      "type 的限制语句重复",
      statement.location,
    )
  }
  let patterns : Array[PatternConstraint] = []
  for pattern in statement.children_named("pattern") {
    let invert_match = match pattern.child("modifier") {
      None => false
      Some(modifier) if modifier.arg() == "invert-match" => true
      Some(modifier) =>
        raise error_at(
          YangSyntaxError,
          "pattern 的 modifier 只能是 invert-match",
          modifier.location,
        )
    }
    match pattern.child("error-message") {
      Some(message) if message.arg().length() == 0 =>
        raise error_at(
          YangSyntaxError,
          "error-message 不能为空",
          message.location,
        )
      _ => ()
    }
    patterns.push({
      expression: pattern.arg(),
      invert_match,
      error_message: pattern.child("error-message").map(fn(item) { item.arg() }),
      error_app_tag: pattern.child("error-app-tag").map(fn(item) { item.arg() }),
    })
    validate_xsd_pattern(pattern.arg(), pattern.location)
  }
  let ranges : Array[String] = []
  match statement.child("range") {
    Some(child) => {
      ranges.push(child.arg())
      match BuiltinType::parse(statement.arg()) {
        Some(builtin) if builtin != Decimal64 =>
          validate_declared_range(
            builtin,
            child.arg(),
            TypeConstraints::empty(),
            statement.location,
          )
        Some(_) => ()
        None => ()
      }
    }
    None => ()
  }
  let lengths : Array[String] = []
  match statement.child("length") {
    Some(child) => {
      lengths.push(child.arg())
      if statement.arg() == "string" || statement.arg() == "binary" {
        validate_declared_length(child.arg(), child.location)
      } else if BuiltinType::parse(statement.arg()) is Some(_) {
        raise error_at(
          YangUnsupportedStatement,
          "该内置类型不支持 length 限制",
          child.location,
        )
      }
    }
    None => ()
  }
  let enum_values : Array[String] = []
  for child in statement.children_named("enum") {
    if statement.arg() != "enumeration" {
      continue
    }
    if contains_string(enum_values, child.arg()) {
      raise error_at(
        YangSyntaxError,
        "enumeration 的 enum 名称重复",
        child.location,
      )
    }
    enum_values.push(child.arg())
  }
  let bit_values : Array[String] = []
  for child in statement.children_named("bit") {
    if statement.arg() != "bits" {
      continue
    }
    if contains_string(bit_values, child.arg()) {
      raise error_at(
        YangSyntaxError,
        "bits 的 bit 名称重复",
        child.location,
      )
    }
    bit_values.push(child.arg())
  }
  let bases : Array[String] = []
  for child in statement.children_named("base") {
    if statement.arg() != "identityref" {
      continue
    }
    if contains_string(bases, child.arg()) {
      raise error_at(
        YangSyntaxError,
        "identityref 的 base 重复",
        child.location,
      )
    }
    bases.push(child.arg())
  }
  {
    enum_values,
    bit_values,
    fraction_digits: match statement.child("fraction-digits") {
      Some(child) => Some(parse_fraction_digits(child))
      None => None
    },
    path: match statement.child("path") {
      Some(child) => Some(child.arg())
      None => None
    },
    bases,
    range: match statement.child("range") {
      Some(child) => Some(child.arg())
      None => None
    },
    ranges,
    lengths,
    length_minimum: None,
    length_maximum: None,
    patterns,
    type_default: None,
    members: [],
    require_instance: match statement.child("require-instance") {
      Some(child) =>
        match child.arg() {
          "true" => Some(true)
          "false" => Some(false)
          _ =>
            raise error_at(
              YangSyntaxError,
              "require-instance 必须是 true 或 false",
              child.location,
            )
        }
      None => None
    },
  }
}

///|
fn join_patterns(
  left : Array[PatternConstraint],
  right : Array[PatternConstraint],
) -> Array[PatternConstraint] {
  let result : Array[PatternConstraint] = []
  for item in left {
    result.push(item)
  }
  for item in right {
    result.push(item)
  }
  result
}

///|
fn validate_length_overlay(
  base : TypeConstraints,
  overlay : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  if overlay.lengths.length() == 0 {
    return
  }
  let parent = effective_length_ranges(base, location)
  let candidate = relative_length_ranges(
    overlay.lengths[0],
    parent[0].0,
    parent[parent.length() - 1].1,
    location,
  )
  for child in candidate {
    let mut covered = false
    for allowed in parent {
      if child.0 >= allowed.0 && child.1 <= allowed.1 {
        covered = true
      }
    }
    if !covered {
      raise declaration_number_error(
        "派生 length 不得放宽基础类型", location,
      )
    }
  }
}

///|
fn effective_length_bounds(
  base : TypeConstraints,
  overlay : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> (UInt64, UInt64) raise @diagnostic.MoonconfError {
  let parent = effective_length_ranges(base, location)
  if overlay.lengths.length() > 0 {
    let candidate = relative_length_ranges(
      overlay.lengths[0],
      parent[0].0,
      parent[parent.length() - 1].1,
      location,
    )
    let mut fully_covered = candidate.length() > 0
    for child in candidate {
      let mut covered = false
      for allowed in parent {
        if child.0 >= allowed.0 && child.1 <= allowed.1 {
          covered = true
        }
      }
      if !covered {
        fully_covered = false
      }
    }
    if !fully_covered {
      raise declaration_number_error(
        "派生 length 不得放宽基础类型", location,
      )
    }
  }
  let constraints = {
    ..base,
    lengths: join_strings(overlay.lengths, base.lengths),
  }
  let ranges = effective_length_ranges(constraints, location)
  (ranges[0].0, ranges[ranges.length() - 1].1)
}

///|
fn merge_constraints(
  base : TypeConstraints,
  overlay : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> TypeConstraints raise @diagnostic.MoonconfError {
  let (effective_min, effective_max) = effective_length_bounds(
    base, overlay, location,
  )
  let length_minimum = Some(effective_min)
  let length_maximum = Some(effective_max)
  {
    enum_values: if overlay.enum_values.length() > 0 {
      overlay.enum_values
    } else {
      base.enum_values
    },
    bit_values: if overlay.bit_values.length() > 0 {
      overlay.bit_values
    } else {
      base.bit_values
    },
    fraction_digits: match overlay.fraction_digits {
      Some(value) => Some(value)
      None => base.fraction_digits
    },
    path: match overlay.path {
      Some(value) => Some(value)
      None => base.path
    },
    bases: if overlay.bases.length() > 0 {
      overlay.bases
    } else {
      base.bases
    },
    range: match overlay.range {
      Some(value) => Some(value)
      None => base.range
    },
    ranges: join_strings(overlay.ranges, base.ranges),
    lengths: join_strings(overlay.lengths, base.lengths),
    length_minimum,
    length_maximum,
    patterns: join_patterns(overlay.patterns, base.patterns),
    members: if overlay.members.length() > 0 {
      overlay.members
    } else {
      base.members
    },
    require_instance: match overlay.require_instance {
      Some(value) => Some(value)
      None => base.require_instance
    },
    type_default: match overlay.type_default {
      Some(value) => Some(value)
      None => base.type_default
    },
  }
}

///|
fn validate_constraints(
  builtin : BuiltinType,
  constraints : TypeConstraints,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  match builtin {
    String | Binary => ()
    _ =>
      if constraints.lengths.length() > 0 {
        raise error_at(
          YangUnsupportedStatement,
          "该内置类型不支持 length 限制",
          location,
        )
      }
  }
  match builtin {
    String => ()
    _ =>
      if constraints.patterns.length() > 0 {
        raise error_at(
          YangUnsupportedStatement,
          "该内置类型不支持 pattern 限制",
          location,
        )
      }
  }
  match builtin {
    Enumeration =>
      if constraints.enum_values.length() == 0 {
        raise error_at(
          YangSyntaxError,
          "enumeration 至少需要一个 enum",
          location,
        )
      }
    Bits =>
      if constraints.bit_values.length() == 0 {
        raise error_at(YangSyntaxError, "bits 至少需要一个 bit", location)
      }
    Decimal64 =>
      match constraints.fraction_digits {
        Some(_) => ()
        None =>
          raise error_at(
            YangSyntaxError,
            "decimal64 缺少 fraction-digits",
            location,
          )
      }
    Leafref =>
      match constraints.path {
        Some(path) =>
          if path.length() == 0 {
            raise error_at(
              YangSyntaxError,
              "leafref 的 path 不能为空",
              location,
            )
          }
        None => raise error_at(YangSyntaxError, "leafref 缺少 path", location)
      }
    Identityref =>
      if constraints.bases.length() == 0 {
        raise error_at(
          YangSyntaxError,
          "identityref 至少需要一个 base",
          location,
        )
      }
    Union =>
      if constraints.members.length() == 0 {
        raise error_at(
          YangSyntaxError,
          "union 至少需要一个成员 type",
          location,
        )
      }
    _ => ()
  }
  match constraints.range {
    Some(range) =>
      validate_declared_range(builtin, range, constraints, location)
    None => ()
  }
  validate_restriction_subsets(builtin, constraints, location)
}

///|
fn validate_typedef_constraints(
  base : TypeRef,
  statement : YangStatement,
) -> Unit raise @diagnostic.MoonconfError {
  if base.builtin == String || base.builtin == Binary {
    let parent_ranges = effective_length_ranges(
      base.constraints,
      statement.location,
    )
    let parent_min = parent_ranges[0].0
    let parent_max = parent_ranges[parent_ranges.length() - 1].1
    match statement.child("length") {
      Some(length) => {
        let effective = relative_length_ranges(
          length.arg(),
          parent_min,
          parent_max,
          length.location,
        )
        if effective.length() == 0 ||
          effective[0].0 < parent_min ||
          effective[effective.length() - 1].1 > parent_max {
          raise declaration_number_error(
            "派生 length 不得放宽基础类型",
            length.location,
          )
        }
      }
      None => ()
    }
  }
}

///|
fn statement_status(statement : YangStatement) -> String {
  match statement.child("status") {
    Some(value) => value.arg()
    None => "current"
  }
}

///|
fn resolve_type_ref(
  statement : YangStatement,
  document : YangDocument,
  documents : Array[YangDocument],
  resolving : Array[String],
) -> TypeRef raise @diagnostic.MoonconfError {
  let lexical = statement.arg()
  match BuiltinType::parse(lexical) {
    Some(builtin) => {
      let mut constraints = constraints_from_statement(statement)
      if builtin == Union {
        let members : Array[TypeRef] = []
        for child in statement.children_named("type") {
          members.push(resolve_type_ref(child, document, documents, resolving))
        }
        constraints = { ..constraints, members, }
      }
      validate_constraints(builtin, constraints, statement.location)
      {
        lexical,
        builtin,
        typedef_name: None,
        constraints,
        location: statement.location,
        definition_location: None,
        default_value: None,
      }
    }
    None => {
      let definition = find_definition(
        document,
        lexical,
        "typedef",
        documents,
        statement.location,
      )
      let definition_status = match definition.statement.child("status") {
        Some(value) => value.arg()
        None => "current"
      }
      let definition_module = owner_module(definition.document, documents).name
      if definition_module == owner_module(document, documents).name {
        if (
            definition_status == "deprecated" || definition_status == "obsolete"
          ) &&
          definition_status != statement_status(statement) {
          raise error_at(
            YangSyntaxError,
            "status 不允许引用更旧或不兼容的定义",
            statement.location,
          )
        }
      }
      let owner = owner_module(definition.document, documents)
      let key = owner.name + ":" + definition.statement.arg()
      if contains_string(resolving, key) {
        raise reference_error(
          "typedef 类型引用形成循环",
          statement.location,
          lexical,
          reference_kind=Some("typedef"),
          cycle=Some(declaration_cycle(resolving, key, document, "typedef")),
        )
      }
      resolving.push(key)
      let base_statement = required_child(definition.statement, "type")
      let base = resolve_type_ref(
        base_statement,
        definition.document,
        documents,
        resolving,
      )
      resolving.pop() |> ignore
      let overlay = constraints_from_statement(statement)
      validate_length_overlay(base.constraints, overlay, statement.location)
      if statement.child("length") is Some(length) {
        let parent_ranges = effective_length_ranges(
          base.constraints,
          length.location,
        )
        let parent_min = parent_ranges[0].0
        let parent_max = parent_ranges[parent_ranges.length() - 1].1
        let effective = relative_length_ranges(
          length.arg(),
          parent_min,
          parent_max,
          length.location,
        )
        if effective.length() == 0 ||
          effective[0].0 < parent_min ||
          effective[effective.length() - 1].1 > parent_max {
          raise declaration_number_error(
            "派生 length 不得放宽基础类型",
            length.location,
          )
        }
      }
      if statement.children_named("type").length() > 0 {
        raise error_at(
          YangSyntaxError,
          "typedef 引用不能重新声明 union 成员 type",
          statement.location,
        )
      }
      let constraints = merge_constraints(
        base.constraints,
        overlay,
        statement.location,
      )
      if statement.child("length") is Some(length) {
        let parent = effective_length_ranges(base.constraints, length.location)
        let merged = effective_length_ranges(constraints, length.location)
        if merged[0].0 < parent[0].0 ||
          merged[merged.length() - 1].1 > parent[parent.length() - 1].1 {
          raise declaration_number_error(
            "派生 length 不得放宽基础类型",
            length.location,
          )
        }
      }
      validate_typedef_constraints(base, statement)
      validate_constraints(base.builtin, constraints, statement.location)
      let default_value = definition.statement.child("default")
      if default_value is Some(value) {
        parse_yang_value(
          { ..base, constraints, },
          value.arg(),
          location=Some(value.location),
        )
        |> ignore
      }
      {
        lexical,
        builtin: base.builtin,
        typedef_name: Some(lexical),
        constraints,
        location: statement.location,
        definition_location: Some(definition.statement.location),
        default_value: match definition.statement.child("default") {
          Some(value) => Some(value.arg())
          None => base.default_value
        },
      }
    }
  }
}

///|
fn ensure_new_node(
  nodes : Array[SchemaNode],
  node : SchemaNode,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  for existing in nodes {
    if existing.name == node.name &&
      existing.namespace_uri == node.namespace_uri {
      raise reference_error(
        "同一 schema 层级出现重复数据节点",
        location,
        node.name,
      )
    }
  }
  nodes.push(node)
}

///|
fn list_key_names(
  statement : YangStatement,
  children : Array[SchemaNode],
) -> Array[String] raise @diagnostic.MoonconfError {
  match statement.child("key") {
    None => []
    Some(key_statement) => {
      let keys = split_words(key_statement.arg())
      let unique : Array[String] = []
      for key in keys {
        if contains_string(unique, key) {
          raise reference_error(
            "list key 中重复引用同一 leaf",
            key_statement.location,
            key,
          )
        }
        unique.push(key)
        let mut found = false
        for child in children {
          if child.name == key && child.kind == Leaf {
            found = true
          }
        }
        if !found {
          raise reference_error(
            "list key 必须引用所属 list 的直接 leaf 子节点",
            key_statement.location,
            key,
          )
        }
      }
      keys
    }
  }
}

///|
fn statement_boolean(
  statement : YangStatement,
  keyword : String,
  default : Bool,
) -> Bool raise @diagnostic.MoonconfError {
  match statement.child(keyword) {
    None => default
    Some(value) =>
      match value.arg() {
        "true" => true
        "false" => false
        _ =>
          raise error_at(
            YangSyntaxError,
            keyword + " 必须是 true 或 false",
            value.location,
          )
      }
  }
}

///|
fn validate_node_declaration(
  statement : YangStatement,
) -> Unit raise @diagnostic.MoonconfError {
  let mandatory = statement_boolean(statement, "mandatory", false)
  statement_boolean(statement, "config", true) |> ignore
  if statement.child("presence") is Some(_) && statement.keyword != "container" {
    raise error_at(
      YangSyntaxError,
      "presence 只能用于 container",
      statement.location,
    )
  }
  if statement.children_named("mandatory").length() > 1 ||
    statement.children_named("config").length() > 1 ||
    statement.children_named("status").length() > 1 ||
    statement.children_named("when").length() > 1 ||
    statement.children_named("min-elements").length() > 1 ||
    statement.children_named("max-elements").length() > 1 ||
    statement.children_named("ordered-by").length() > 1 {
    raise error_at(
      YangSyntaxError,
      "节点属性语句重复",
      statement.location,
    )
  }
  match statement.child("status") {
    Some(status) if status.arg() != "current" &&
      status.arg() != "deprecated" &&
      status.arg() != "obsolete" =>
      raise error_at(
        YangSyntaxError,
        "status 必须是 current、deprecated 或 obsolete",
        status.location,
      )
    _ => ()
  }
  match statement.child("ordered-by") {
    Some(order) if statement.keyword != "list" &&
      statement.keyword != "leaf-list" =>
      raise error_at(
        YangSyntaxError,
        "ordered-by 只能用于 list 或 leaf-list",
        order.location,
      )
    Some(order) if order.arg() != "system" && order.arg() != "user" =>
      raise error_at(
        YangSyntaxError,
        "ordered-by 必须是 system 或 user",
        order.location,
      )
    _ => ()
  }
  if mandatory && statement.children_named("default").length() > 0 {
    raise error_at(
      YangSyntaxError,
      "mandatory 节点不能声明 default",
      statement.location,
    )
  }
  if statement.keyword != "leaf-list" &&
    statement.children_named("default").length() > 1 {
    raise error_at(
      YangSyntaxError,
      "leaf/choice 的 default 最多一个",
      statement.location,
    )
  }
  if statement.keyword != "leaf" &&
    statement.keyword != "leaf-list" &&
    statement.children_named("default").length() > 0 &&
    statement.keyword != "choice" {
    raise error_at(
      YangSyntaxError,
      "该节点不能有 default",
      statement.location,
    )
  }
  if statement.keyword != "list" &&
    statement.keyword != "leaf-list" &&
    (
      statement.child("min-elements") is Some(_) ||
      statement.child("max-elements") is Some(_)
    ) {
    raise error_at(
      YangSyntaxError,
      "min/max-elements 只能用于 list 或 leaf-list",
      statement.location,
    )
  }
  let minimum = match statement.child("min-elements") {
    Some(value) => {
      if !digits_only(value.arg(), 0) {
        raise error_at(
          YangSyntaxError,
          "min-elements 必须是非负整数",
          value.location,
        )
      }
      @string.parse_int64(value.arg(), radix=10) catch {
        _ =>
          raise error_at(YangSyntaxError, "min-elements 越界", value.location)
      }
    }
    None => 0L
  }
  let maximum = match statement.child("max-elements") {
    Some(value) if value.arg() != "unbounded" => {
      if !digits_only(value.arg(), 0) {
        raise error_at(
          YangSyntaxError,
          "max-elements 必须是正整数或 unbounded",
          value.location,
        )
      }
      @string.parse_int64(value.arg(), radix=10) catch {
        _ =>
          raise error_at(YangSyntaxError, "max-elements 越界", value.location)
      }
    }
    _ => -1L
  }
  if minimum < 0L || maximum == 0L || (maximum >= 0L && minimum > maximum) {
    raise error_at(
      YangSyntaxError,
      "min/max-elements 的值域或相互关系无效",
      statement.location,
    )
  }
  if minimum >= 1L && statement.children_named("default").length() > 0 {
    raise error_at(
      YangSyntaxError,
      "min-elements >= 1 的 leaf-list 不能有 default",
      statement.location,
    )
  }
  for child in statement.children {
    validate_node_declaration(child)
  }
}

///|
fn parse_int32_strict(
  text : String,
  location : @diagnostic.SourceSpan,
) -> Int32 raise @diagnostic.MoonconfError {
  let value = @string.parse_int64(text, radix=10) catch {
    _ =>
      raise error_at(
        YangSyntaxError,
        "节点元素数量不是有效整数",
        location,
      )
  }
  if value > 2147483647L || value < -2147483648L {
    raise error_at(YangSyntaxError, "节点元素数量超出 Int32", location)
  }
  value.to_int()
}

///|
fn validate_typedef_status(
  type_ref : TypeRef,
  statement : YangStatement,
  document : YangDocument,
  documents : Array[YangDocument],
) -> Unit raise @diagnostic.MoonconfError {
  if type_ref.typedef_name is None {
    return
  }
  let definition = find_definition(
    document,
    type_ref.typedef_name.unwrap(),
    "typedef",
    documents,
    statement.location,
  )
  let definition_status = statement_status(definition.statement)
  let own_status = statement_status(statement)
  if owner_module(definition.document, documents).name ==
    owner_module(document, documents).name &&
    (
      (own_status == "current" && definition_status != "current") ||
      (own_status == "deprecated" && definition_status == "obsolete")
    ) {
    raise error_at(
      YangSyntaxError,
      "status 不允许引用更旧或不兼容的定义",
      statement.location,
    )
  }
}

///|
fn build_node(
  statement : YangStatement,
  document : YangDocument,
  documents : Array[YangDocument],
  references : Array[ResolvedReference],
  origin : Array[String],
  grouping_stack : Array[String],
) -> SchemaNode raise @diagnostic.MoonconfError {
  let namespace_uri = effective_namespace(document, documents)
  validate_node_declaration(statement)
  let kind = match statement.keyword {
    "container" => Container
    "leaf" => Leaf
    "leaf-list" => LeafList
    "list" => List
    "choice" => Choice
    _ =>
      raise error_at(
        YangUnsupportedStatement,
        "该语句不是可展开的 YANG 数据节点",
        statement.location,
      )
  }
  let type_ref = if kind == Leaf || kind == LeafList {
    Some(
      resolve_type_ref(required_child(statement, "type"), document, documents, []),
    )
  } else {
    None
  }
  if kind == Leaf || kind == LeafList {
    validate_typedef_status(type_ref.unwrap(), statement, document, documents)
    match statement.child("default") {
      Some(default_statement) => {
        let actual_type = type_ref.unwrap()
        if actual_type.builtin == Empty {
          raise error_at(
            YangSyntaxError,
            "empty 类型不能有 default 值",
            default_statement.location,
          )
        }
        parse_yang_value(
          actual_type,
          default_statement.arg(),
          location=Some(default_statement.location),
        )
        |> ignore
      }
      None => ()
    }
  }
  let children = if kind == Container || kind == List {
    build_nodes(
      statement.children,
      document,
      documents,
      references,
      origin,
      grouping_stack,
      parent_config=match statement.child("config") {
        Some(config) => config.arg() == "true"
        None => true
      },
    )
  } else {
    []
  }
  let cases : Array[SchemaCase] = []
  if kind == Choice {
    for child in statement.children {
      if child.keyword == "case" {
        for existing in cases {
          if existing.name == child.arg() {
            raise reference_error(
              "choice 中 case 名称重复",
              child.location,
              child.arg(),
            )
          }
        }
        let case_children = build_nodes(
          child.children,
          document,
          documents,
          references,
          origin,
          grouping_stack,
        )
        match statement.child("default") {
          Some(default_case) if default_case.arg() == child.arg() =>
            for child_node in case_children {
              if child_node.mandatory {
                raise error_at(
                  YangSyntaxError,
                  "choice 默认 case 不能包含 mandatory 子节点",
                  child_node.location,
                )
              }
            }
          _ => ()
        }
        cases.push({
          name: child.arg(),
          children: case_children,
          location: child.location,
          mandatory: match child.child("mandatory") {
            Some(value) => value.arg() == "true"
            None => false
          },
          when: child.child("when").map(fn(item) { item.arg() }),
          if_features: child
          .children_named("if-feature")
          .map(fn(item) { item.arg() }),
        })
      }
    }
  }
  let key_names = if kind == List {
    list_key_names(statement, children)
  } else {
    []
  }
  if kind == Choice {
    match statement.child("default") {
      Some(default_case) => {
        let mut found = false
        for case_ in cases {
          if case_.name == default_case.arg() {
            found = true
          }
        }
        if !found {
          raise reference_error(
            "choice default 必须引用已有 case",
            default_case.location,
            default_case.arg(),
          )
        }
      }
      None => ()
    }
  }
  {
    kind,
    name: statement.arg(),
    namespace_uri,
    type_ref,
    key_names,
    children,
    cases,
    config: match statement.child("config") {
      Some(value) => Some(value.arg() == "true")
      None => None
    },
    mandatory: match statement.child("mandatory") {
      Some(value) => value.arg() == "true"
      None => false
    },
    defaults: statement.children_named("default").map(fn(item) { item.arg() }),
    presence: statement.child("presence") is Some(_),
    min_elements: match statement.child("min-elements") {
      Some(value) => parse_int32_strict(value.arg(), value.location)
      None => 0
    },
    max_elements: match statement.child("max-elements") {
      Some(value) if value.arg() != "unbounded" =>
        Some(parse_int32_strict(value.arg(), value.location))
      _ => None
    },
    ordered_by: match statement.child("ordered-by") {
      Some(value) if value.arg() == "user" => User
      _ => System
    },
    status: match statement.child("status") {
      Some(value) => value.arg()
      None => "current"
    },
    when: statement.child("when").map(fn(item) { item.arg() }),
    if_features: statement
    .children_named("if-feature")
    .map(fn(item) { item.arg() }),
    location: statement.location,
    origin,
  }
}

///|
fn expand_uses(
  statement : YangStatement,
  document : YangDocument,
  documents : Array[YangDocument],
  references : Array[ResolvedReference],
  origin : Array[String],
  grouping_stack : Array[String],
) -> Array[SchemaNode] raise @diagnostic.MoonconfError {
  let definition = find_definition(
    document,
    statement.arg(),
    "grouping",
    documents,
    statement.location,
  )
  let owner = owner_module(definition.document, documents)
  let key = owner.name + ":" + definition.statement.arg()
  if contains_string(grouping_stack, key) {
    raise reference_error(
      "grouping/uses 展开形成循环",
      statement.location,
      statement.arg(),
      reference_kind=Some("uses"),
      cycle=Some(declaration_cycle(grouping_stack, key, document, "grouping")),
    )
  }
  let next_origin = with_origin(origin, "uses:" + key)
  references.push({
    kind: Uses,
    target: statement.arg(),
    origin: statement.location,
    definition: definition.statement.location,
    source_chain: next_origin,
  })
  grouping_stack.push(key)
  let result = build_nodes(
    definition.statement.children,
    definition.document,
    documents,
    references,
    next_origin,
    grouping_stack,
  )
  grouping_stack.pop() |> ignore
  result
}

///|
fn build_nodes(
  statements : Array[YangStatement],
  document : YangDocument,
  documents : Array[YangDocument],
  references : Array[ResolvedReference],
  origin : Array[String],
  grouping_stack : Array[String],
  parent_config~ : Bool = true,
) -> Array[SchemaNode] raise @diagnostic.MoonconfError {
  let result : Array[SchemaNode] = []
  for statement in statements {
    if statement.child("config") is Some(config) &&
      config.arg() == "true" &&
      !parent_config {
      raise error_at(
        YangSyntaxError,
        "config=false 的子树不能恢复 config=true",
        config.location,
      )
    }
    match statement.keyword {
      "container" | "leaf" | "leaf-list" | "list" | "choice" => {
        let node = build_node(
          statement, document, documents, references, origin, grouping_stack,
        )
        ensure_new_node(result, node, statement.location)
      }
      "uses" => {
        let expanded = expand_uses(
          statement, document, documents, references, origin, grouping_stack,
        )
        for node in expanded {
          ensure_new_node(result, node, statement.location)
        }
      }
      _ => ()
    }
  }
  result
}

///|
fn collect_declared_references(
  primary : YangDocument,
  documents : Array[YangDocument],
  references : Array[ResolvedReference],
) -> Unit raise @diagnostic.MoonconfError {
  let typedefs : Array[String] = []
  let groupings : Array[String] = []
  for document in include_family(primary, documents) {
    for statement in document.root.children {
      let kind = match statement.keyword {
        "import" => Some(Import)
        "include" => Some(Include)
        "typedef" => Some(Typedef)
        "grouping" => Some(Grouping)
        _ => None
      }
      match kind {
        Some(reference_kind) => {
          if reference_kind == Typedef {
            if contains_string(typedefs, statement.arg()) {
              raise reference_error(
                "可见 typedef 定义重复",
                statement.location,
                statement.arg(),
              )
            }
            typedefs.push(statement.arg())
          }
          if reference_kind == Grouping {
            if contains_string(groupings, statement.arg()) {
              raise reference_error(
                "可见 grouping 定义重复",
                statement.location,
                statement.arg(),
              )
            }
            groupings.push(statement.arg())
          }
          let definition = match reference_kind {
            Import | Include =>
              match find_document(documents, statement.arg()) {
                Some(target) => target.root.location
                None =>
                  raise reference_error(
                    "依赖目标未显式提供",
                    statement.location,
                    statement.arg(),
                  )
              }
            Typedef | Grouping | Uses => statement.location
          }
          references.push({
            kind: reference_kind,
            target: statement.arg(),
            origin: statement.location,
            definition,
            source_chain: [document.name, statement.arg()],
          })
        }
        None => ()
      }
    }
  }
}

///|
fn validate_all_definitions(
  documents : Array[YangDocument],
) -> Unit raise @diagnostic.MoonconfError {
  for document in documents {
    for statement in document.root.children_named("typedef") {
      resolve_type_ref(required_child(statement, "type"), document, documents, [])
      |> ignore
    }
    for statement in document.root.children_named("grouping") {
      build_nodes(statement.children, document, documents, [], [], []) |> ignore
    }
    build_nodes(document.root.children, document, documents, [], [], [])
    |> ignore
  }
}

///|
/// Parse all explicitly supplied documents and publish one fully resolved schema.
pub fn build_schema(
  sources : Array[YangSource],
  limits : @profile.ProcessingLimits,
) -> YangSchema raise @diagnostic.MoonconfError {
  if sources.length() == 0 {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.Diagnostic::make(
        YangSyntaxError,
        "build_schema 至少需要一个主 module 来源",
        location=Some(@diagnostic.SourceSpan::unknown("<schema>")),
      ),
    )
  }
  let parsed : Array[YangDocument] = []
  let names : Array[String] = []
  for source in sources {
    let document = parse_yang(source, limits)
    if contains_string(names, document.name) {
      raise reference_error(
        "sources 中文档名称重复",
        document.root.location,
        document.name,
      )
    }
    names.push(document.name)
    parsed.push(document)
  }
  let active : Array[String] = []
  let validated : Array[String] = []
  for document in parsed {
    validate_dependencies(document, parsed, active, validated)
  }
  if parsed[0].kind != Module {
    raise error_at(
      YangSyntaxError,
      "build_schema 的第一个来源必须是主 module",
      parsed[0].root.location,
    )
  }
  let documents = normalize_namespaces(parsed)
  let primary = documents[0]
  validate_all_definitions(documents)
  let references : Array[ResolvedReference] = []
  collect_declared_references(primary, documents, references)
  let roots : Array[SchemaNode] = []
  for document in include_family(primary, documents) {
    let nodes = build_nodes(
      document.root.children,
      document,
      documents,
      references,
      [],
      [],
    )
    for node in nodes {
      ensure_new_node(roots, node, node.location)
    }
  }
  { documents, primary, roots, references, }
}
