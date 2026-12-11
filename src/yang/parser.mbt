///|
priv struct Parser {
  source_name : String
  text : String
  limits : @profile.ProcessingLimits
  mut pos : Int32
  mut line : Int32
  mut column : Int32
}

///|
fn Parser::new(
  source : YangSource,
  limits : @profile.ProcessingLimits,
) -> Parser {
  {
    source_name: source.name,
    text: source.text,
    limits,
    pos: 0,
    line: 1,
    column: 1,
  }
}

///|
fn Parser::peek(self : Parser) -> Int32 {
  if self.pos >= self.text.length() {
    -1
  } else {
    self.text.at(self.pos).to_int()
  }
}

///|
fn Parser::peek_next(self : Parser) -> Int32 {
  if self.pos + 1 >= self.text.length() {
    -1
  } else {
    self.text.at(self.pos + 1).to_int()
  }
}

///|
fn Parser::location(self : Parser) -> @diagnostic.SourceSpan {
  @diagnostic.SourceSpan::at(self.source_name, self.line, self.column)
}

///|
fn Parser::advance(self : Parser) -> Int32 {
  let code = self.peek()
  if code >= 0 {
    self.pos += 1
    if code == 10 {
      self.line += 1
      self.column = 1
    } else {
      self.column += 1
    }
  }
  code
}

///|
fn is_space(code : Int32) -> Bool {
  code == 32 || code == 9 || code == 10 || code == 13
}

///|
fn Parser::skip_space_and_comments(
  self : Parser,
) -> Unit raise @diagnostic.MoonconfError {
  for ;; {
    let code = self.peek()
    if is_space(code) {
      self.advance() |> ignore
    } else if code == 47 && self.peek_next() == 47 {
      self.advance() |> ignore
      self.advance() |> ignore
      for ;; {
        let current = self.peek()
        if current < 0 || current == 10 {
          break
        }
        self.advance() |> ignore
      }
    } else if code == 47 && self.peek_next() == 42 {
      let start = self.location()
      self.advance() |> ignore
      self.advance() |> ignore
      let mut closed = false
      for ;; {
        if self.peek() < 0 {
          break
        }
        if self.peek() == 42 && self.peek_next() == 47 {
          self.advance() |> ignore
          self.advance() |> ignore
          closed = true
          break
        }
        self.advance() |> ignore
      }
      if !closed {
        raise error_at(
          YangSyntaxError,
          "YANG 块注释在 EOF 前未关闭",
          start,
        )
      }
    } else {
      break
    }
  }
}

///|
fn is_bare_stop(code : Int32) -> Bool {
  is_space(code) || code == 123 || code == 125 || code == 59 || code == 43
}

///|
fn Parser::parse_bare(self : Parser) -> String {
  let start = self.pos
  for ;; {
    let code = self.peek()
    if code < 0 || is_bare_stop(code) {
      break
    }
    self.advance() |> ignore
  }
  self.text[start:self.pos].to_owned()
}

///|
fn Parser::parse_quoted(
  self : Parser,
) -> String raise @diagnostic.MoonconfError {
  let start = self.location()
  let quote = self.advance()
  let out = StringBuilder()
  for ;; {
    let code = self.peek()
    if code < 0 {
      raise error_at(
        YangSyntaxError,
        "YANG 字符串在 EOF 前未关闭",
        start,
      )
    }
    if code == quote {
      self.advance() |> ignore
      return out.to_string()
    }
    if code == 92 && quote == 34 {
      self.advance() |> ignore
      let escaped = self.advance()
      match escaped {
        110 => out.write_char('\n')
        114 => out.write_char('\r')
        116 => out.write_char('\t')
        34 => out.write_char('"')
        92 => out.write_char('\\')
        _ =>
          raise error_at(
            YangSyntaxError,
            "YANG 字符串含不支持的转义",
            self.location(),
          )
      }
    } else {
      self.advance() |> ignore
      out.write_char(code.unsafe_to_char())
    }
  }
  out.to_string()
}

///|
fn Parser::parse_argument(
  self : Parser,
) -> String? raise @diagnostic.MoonconfError {
  self.skip_space_and_comments()
  let first = self.peek()
  if first < 0 || first == 123 || first == 59 {
    return None
  }
  let out = StringBuilder()
  for ;; {
    self.skip_space_and_comments()
    let code = self.peek()
    if code == 34 || code == 39 {
      out.write_string(self.parse_quoted())
    } else if code >= 0 && code != 43 && code != 123 && code != 59 {
      out.write_string(self.parse_bare())
    } else {
      raise error_at(
        YangSyntaxError,
        "YANG 语句参数无效",
        self.location(),
      )
    }
    self.skip_space_and_comments()
    if self.peek() == 43 {
      self.advance() |> ignore
    } else {
      break
    }
  }
  Some(out.to_string())
}

///|
fn Parser::parse_statement(
  self : Parser,
  depth : Int32,
  syntax_depth : Int32,
) -> YangStatement raise @diagnostic.MoonconfError {
  let syntax_limit = if self.limits.max_yang_depth > 134_217_599 {
    2_147_483_647
  } else {
    self.limits.max_yang_depth * 16 + 16
  }
  if syntax_depth > syntax_limit {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(
        "yang_syntax_depth",
        syntax_depth,
        syntax_limit,
        location=Some(self.location()),
      ),
    )
  }
  self.skip_space_and_comments()
  let start = self.location()
  let keyword = self.parse_bare()
  if keyword.length() == 0 {
    raise error_at(YangSyntaxError, "YANG 语句缺少关键字", start)
  }
  let statement_depth = if keyword == "container" { depth + 1 } else { depth }
  if statement_depth > self.limits.max_yang_depth {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(
        "yang_depth",
        statement_depth,
        self.limits.max_yang_depth,
        location=Some(start),
      ),
    )
  }
  let argument = self.parse_argument()
  self.skip_space_and_comments()
  let terminator = self.peek()
  if terminator == 59 {
    self.advance() |> ignore
    return { keyword, argument, children: [], location: start, }
  }
  if terminator != 123 {
    raise error_at(
      YangSyntaxError,
      "YANG 语句必须以分号或语句体结束",
      start,
    )
  }
  self.advance() |> ignore
  let children : Array[YangStatement] = []
  for ;; {
    self.skip_space_and_comments()
    if self.peek() < 0 {
      raise @diagnostic.MoonconfError::from_diagnostic(
        @diagnostic.Diagnostic::make(
          YangSyntaxError,
          "YANG 语句体在 EOF 前未关闭",
          location=Some(start),
          context=[{ name: "reason", value: "eof_in_statement_body", }],
        ),
      )
    }
    if self.peek() == 125 {
      self.advance() |> ignore
      break
    }
    children.push(self.parse_statement(statement_depth, syntax_depth + 1))
  }
  { keyword, argument, children, location: start, }
}

///|
fn supported_keyword(keyword : String) -> Bool {
  match keyword {
    "module"
    | "submodule"
    | "namespace"
    | "container"
    | "leaf"
    | "leaf-list"
    | "list"
    | "choice"
    | "case"
    | "typedef"
    | "grouping"
    | "uses"
    | "import"
    | "include"
    | "revision"
    | "yang-version"
    | "prefix"
    | "belongs-to"
    | "type"
    | "key"
    | "description"
    | "reference"
    | "organization"
    | "contact"
    | "config"
    | "status"
    | "mandatory"
    | "default"
    | "units"
    | "presence"
    | "min-elements"
    | "max-elements"
    | "ordered-by"
    | "range"
    | "length"
    | "pattern"
    | "modifier"
    | "error-message"
    | "error-app-tag"
    | "must"
    | "when"
    | "fraction-digits"
    | "enum"
    | "value"
    | "bit"
    | "identity"
    | "position"
    | "path"
    | "base"
    | "revision-date"
    | "require-instance" => true
    _ => false
  }
}

///|
fn validate_statement(
  statement : YangStatement,
) -> Unit raise @diagnostic.MoonconfError {
  if !supported_keyword(statement.keyword) {
    raise error_at(
      YangUnsupportedStatement,
      "语句 " + statement.keyword + " 不在 moonconf P0 范围内",
      statement.location,
    )
  }
  for child in statement.children {
    validate_statement(child)
  }
}

///|
fn required_child(
  root : YangStatement,
  keyword : String,
) -> YangStatement raise @diagnostic.MoonconfError {
  match root.child(keyword) {
    Some(statement) => statement
    None =>
      raise error_at(
        YangSyntaxError,
        "YANG 文档缺少 " + keyword,
        root.location,
      )
  }
}

///|
/// Parse exactly one explicitly versioned YANG 1.1 module or submodule.
pub fn parse_yang(
  source : YangSource,
  limits : @profile.ProcessingLimits,
) -> YangDocument raise @diagnostic.MoonconfError {
  if source.text.length() > limits.max_text_chars {
    raise @diagnostic.MoonconfError::from_diagnostic(
      @diagnostic.input_limit_diagnostic(
        "text_chars",
        source.text.length(),
        limits.max_text_chars,
        location=Some(@diagnostic.SourceSpan::unknown(source.name)),
      ),
    )
  }
  let parser = Parser::new(source, limits)
  let root = parser.parse_statement(0, 1)
  parser.skip_space_and_comments()
  if parser.peek() >= 0 {
    raise error_at(
      YangSyntaxError,
      "一个输入只能包含一个 module/submodule",
      parser.location(),
    )
  }
  validate_statement(root)
  let kind = match root.keyword {
    "module" => Module
    "submodule" => Submodule
    _ =>
      raise error_at(
        YangSyntaxError,
        "YANG 根语句必须是 module/submodule",
        root.location,
      )
  }
  let name = root.arg()
  if name.length() == 0 {
    raise error_at(YangSyntaxError, "YANG 文档名不能为空", root.location)
  }
  let version = required_child(root, "yang-version")
  if version.arg() != "1.1" {
    raise error_at(
      YangUnsupportedStatement,
      "只支持 YANG 1.1",
      version.location,
    )
  }
  match kind {
    Module => {
      let namespace_uri = required_child(root, "namespace").arg()
      let prefix = required_child(root, "prefix").arg()
      { kind, name, namespace_uri, prefix, belongs_to: None, root, }
    }
    Submodule => {
      let belongs = required_child(root, "belongs-to")
      let prefix = required_child(belongs, "prefix").arg()
      {
        kind,
        name,
        namespace_uri: "",
        prefix,
        belongs_to: Some(belongs.arg()),
        root,
      }
    }
  }
}
