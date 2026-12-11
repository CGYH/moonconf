// RFC 7950 9.4.5: XSD regular expressions and whole-string matching.

///|
priv enum RegexAtom {
  Char(Int32)
  Dot
  Class(Bool, Array[RegexRange], Array[RegexRange])
  Group(RegexExpr)
}

///|
priv struct RegexRange {
  lower : Int32
  upper : Int32
  class_code : String
}

///|
priv struct RegexPiece {
  atom : RegexAtom
  minimum : Int32
  maximum : Int32
}

///|
priv struct RegexExpr {
  branches : Array[Array[RegexPiece]]
}

///|
priv struct RegexParser {
  chars : Array[Int32]
  mut pos : Int32
  location : @diagnostic.SourceSpan
}

///|
fn codepoints(text : String) -> Array[Int32] {
  let result : Array[Int32] = []
  for ch in text {
    result.push(ch.to_int())
  }
  result
}

///|
fn regex_fail(
  message : String,
  location : @diagnostic.SourceSpan,
) -> @diagnostic.MoonconfError {
  @diagnostic.MoonconfError::from_diagnostic(
    @diagnostic.Diagnostic::make(
      YangSyntaxError,
      message,
      location=Some(location),
    ),
  )
}

///|
fn RegexParser::next(self : RegexParser) -> Int32 {
  if self.pos >= self.chars.length() {
    -1
  } else {
    let ch = self.chars[self.pos]
    self.pos += 1
    ch
  }
}

///|
fn RegexParser::peek(self : RegexParser) -> Int32 {
  if self.pos >= self.chars.length() {
    -1
  } else {
    self.chars[self.pos]
  }
}

///|
fn decimal_quantity(
  parser : RegexParser,
) -> Int32 raise @diagnostic.MoonconfError {
  let mut result = 0
  let start = parser.pos
  while parser.peek() >= 48 && parser.peek() <= 57 {
    if result > 100000 {
      raise regex_fail("XSD pattern 量词过大", parser.location)
    }
    result = result * 10 + parser.next() - 48
  }
  if parser.pos == start {
    raise regex_fail("XSD pattern 量词缺少整数", parser.location)
  }
  result
}

///|
fn class_char(
  parser : RegexParser,
) -> (Int32, String) raise @diagnostic.MoonconfError {
  let ch = parser.next()
  if ch != 92 {
    return (ch, "")
  }
  match parser.next() {
    110 => (10, "")
    114 => (13, "")
    116 => (9, "")
    92
    | 124
    | 46
    | 63
    | 42
    | 43
    | 40
    | 41
    | 123
    | 125
    | 45
    | 91
    | 93
    | 94 as escaped => (escaped, "")
    115 | 83 | 105 | 73 | 99 | 67 | 100 | 68 | 119 | 87 as escaped =>
      (0, escaped.unsafe_to_char().to_string())
    112 | 80 as escaped => {
      if parser.next() != 123 {
        raise regex_fail("XSD 类别转义缺少 {", parser.location)
      }
      let name = StringBuilder()
      while parser.peek() >= 0 && parser.peek() != 125 {
        name.write_char(parser.next().unsafe_to_char())
      }
      if parser.next() != 125 {
        raise regex_fail("XSD 类别转义未关闭", parser.location)
      }
      if name.to_string().length() == 0 {
        raise regex_fail("XSD 类别转义为空", parser.location)
      }
      (0, (if escaped == 80 { "P" } else { "p" }) + name.to_string())
    }
    _ => raise regex_fail("XSD pattern 转义无效", parser.location)
  }
}

///|
fn ascii_word(ch : Int32) -> Bool {
  (ch >= 48 && ch <= 57) ||
  (ch >= 65 && ch <= 90) ||
  (ch >= 97 && ch <= 122) ||
  ch == 95
}

///|
fn is_xml_letter(ch : Int32) -> Bool {
  (ch >= 65 && ch <= 90) ||
  (ch >= 97 && ch <= 122) ||
  (ch >= 192 && ch <= 214) ||
  (ch >= 216 && ch <= 246) ||
  (ch >= 248 && ch <= 255) ||
  (ch >= 256 && ch <= 305) ||
  (ch >= 308 && ch <= 318) ||
  (ch >= 321 && ch <= 328) ||
  (ch >= 330 && ch <= 382) ||
  (ch >= 384 && ch <= 451) ||
  (ch >= 461 && ch <= 496) ||
  (ch >= 500 && ch <= 501) ||
  (ch >= 506 && ch <= 535) ||
  (ch >= 592 && ch <= 680) ||
  (ch >= 699 && ch <= 705) ||
  ch == 902 ||
  (ch >= 904 && ch <= 906) ||
  ch == 908 ||
  (ch >= 910 && ch <= 929) ||
  (ch >= 931 && ch <= 974) ||
  (ch >= 976 && ch <= 982) ||
  ch == 986 ||
  ch == 988 ||
  ch == 990 ||
  ch == 992 ||
  (ch >= 994 && ch <= 1011) ||
  (ch >= 1025 && ch <= 1036) ||
  (ch >= 1038 && ch <= 1103) ||
  (ch >= 1105 && ch <= 1116) ||
  (ch >= 1118 && ch <= 1153) ||
  (ch >= 1168 && ch <= 1220) ||
  (ch >= 1223 && ch <= 1224) ||
  (ch >= 1227 && ch <= 1228) ||
  (ch >= 1232 && ch <= 1259) ||
  (ch >= 1262 && ch <= 1269) ||
  (ch >= 1272 && ch <= 1273) ||
  (ch >= 1329 && ch <= 1366) ||
  ch == 1369 ||
  (ch >= 1377 && ch <= 1414) ||
  (ch >= 1488 && ch <= 1514) ||
  (ch >= 1520 && ch <= 1522) ||
  (ch >= 1569 && ch <= 1610) ||
  (ch >= 1649 && ch <= 1719) ||
  (ch >= 1722 && ch <= 1726) ||
  (ch >= 1728 && ch <= 1742) ||
  (ch >= 1744 && ch <= 1747) ||
  ch == 1749 ||
  (ch >= 1765 && ch <= 1766) ||
  (ch >= 2309 && ch <= 2361) ||
  ch == 2365 ||
  (ch >= 2392 && ch <= 2401) ||
  (ch >= 2437 && ch <= 2444) ||
  (ch >= 2447 && ch <= 2448) ||
  (ch >= 2451 && ch <= 2472) ||
  (ch >= 2474 && ch <= 2480) ||
  ch == 2482 ||
  (ch >= 2486 && ch <= 2489) ||
  (ch >= 2524 && ch <= 2525) ||
  (ch >= 2527 && ch <= 2529) ||
  (ch >= 2544 && ch <= 2545) ||
  (ch >= 2565 && ch <= 2570) ||
  (ch >= 2575 && ch <= 2576) ||
  (ch >= 2579 && ch <= 2600) ||
  (ch >= 2602 && ch <= 2608) ||
  (ch >= 2610 && ch <= 2611) ||
  (ch >= 2613 && ch <= 2614) ||
  (ch >= 2616 && ch <= 2617) ||
  (ch >= 2649 && ch <= 2652) ||
  ch == 2654 ||
  (ch >= 2674 && ch <= 2676) ||
  (ch >= 2693 && ch <= 2699) ||
  ch == 2701 ||
  (ch >= 2703 && ch <= 2705) ||
  (ch >= 2707 && ch <= 2728) ||
  (ch >= 2730 && ch <= 2736) ||
  (ch >= 2738 && ch <= 2739) ||
  (ch >= 2741 && ch <= 2745) ||
  ch == 2749 ||
  ch == 2784 ||
  (ch >= 2821 && ch <= 2828) ||
  (ch >= 2831 && ch <= 2832) ||
  (ch >= 2835 && ch <= 2856) ||
  (ch >= 2858 && ch <= 2864) ||
  (ch >= 2866 && ch <= 2867) ||
  (ch >= 2870 && ch <= 2873) ||
  ch == 2877 ||
  (ch >= 2908 && ch <= 2909) ||
  (ch >= 2911 && ch <= 2913) ||
  (ch >= 2949 && ch <= 2954) ||
  (ch >= 2958 && ch <= 2960) ||
  (ch >= 2962 && ch <= 2965) ||
  (ch >= 2969 && ch <= 2970) ||
  ch == 2972 ||
  (ch >= 2974 && ch <= 2975) ||
  (ch >= 2979 && ch <= 2980) ||
  (ch >= 2984 && ch <= 2986) ||
  (ch >= 2990 && ch <= 2997) ||
  (ch >= 2999 && ch <= 3001) ||
  (ch >= 3077 && ch <= 3084) ||
  (ch >= 3086 && ch <= 3088) ||
  (ch >= 3090 && ch <= 3112) ||
  (ch >= 3114 && ch <= 3123) ||
  (ch >= 3125 && ch <= 3129) ||
  (ch >= 3168 && ch <= 3169) ||
  (ch >= 3205 && ch <= 3212) ||
  (ch >= 3214 && ch <= 3216) ||
  (ch >= 3218 && ch <= 3240) ||
  (ch >= 3242 && ch <= 3251) ||
  (ch >= 3253 && ch <= 3257) ||
  ch == 3294 ||
  (ch >= 3296 && ch <= 3297) ||
  (ch >= 3333 && ch <= 3340) ||
  (ch >= 3342 && ch <= 3344) ||
  (ch >= 3346 && ch <= 3368) ||
  (ch >= 3370 && ch <= 3385) ||
  (ch >= 3424 && ch <= 3425) ||
  (ch >= 3585 && ch <= 3630) ||
  ch == 3632 ||
  (ch >= 3634 && ch <= 3635) ||
  (ch >= 3648 && ch <= 3653) ||
  (ch >= 3713 && ch <= 3714) ||
  ch == 3716 ||
  (ch >= 3719 && ch <= 3720) ||
  ch == 3722 ||
  ch == 3725 ||
  (ch >= 3732 && ch <= 3735) ||
  (ch >= 3737 && ch <= 3743) ||
  (ch >= 3745 && ch <= 3747) ||
  ch == 3749 ||
  ch == 3751 ||
  (ch >= 3754 && ch <= 3755) ||
  (ch >= 3757 && ch <= 3758) ||
  ch == 3760 ||
  (ch >= 3762 && ch <= 3763) ||
  ch == 3773 ||
  (ch >= 3776 && ch <= 3780) ||
  (ch >= 3904 && ch <= 3911) ||
  (ch >= 3913 && ch <= 3945) ||
  (ch >= 4256 && ch <= 4293) ||
  (ch >= 4304 && ch <= 4342) ||
  ch == 4352 ||
  (ch >= 4354 && ch <= 4355) ||
  (ch >= 4357 && ch <= 4359) ||
  ch == 4361 ||
  ch == 4363 ||
  (ch >= 4366 && ch <= 4370) ||
  ch == 4412 ||
  ch == 4414 ||
  ch == 4416 ||
  ch == 4428 ||
  ch == 4430 ||
  ch == 4432 ||
  (ch >= 4436 && ch <= 4437) ||
  (ch >= 4441 && ch <= 4447) ||
  (ch >= 4449 && ch <= 4450) ||
  ch == 4451 ||
  ch == 4453 ||
  ch == 4455 ||
  ch == 4457 ||
  (ch >= 4461 && ch <= 4462) ||
  (ch >= 4466 && ch <= 4467) ||
  ch == 4469 ||
  ch == 4510 ||
  ch == 4520 ||
  ch == 4523 ||
  (ch >= 4526 && ch <= 4527) ||
  (ch >= 4535 && ch <= 4536) ||
  ch == 4538 ||
  (ch >= 4540 && ch <= 4546) ||
  ch == 4587 ||
  ch == 4592 ||
  ch == 4601 ||
  (ch >= 7680 && ch <= 7835) ||
  (ch >= 7840 && ch <= 7929) ||
  (ch >= 7936 && ch <= 7957) ||
  (ch >= 7960 && ch <= 7965) ||
  (ch >= 7968 && ch <= 8005) ||
  (ch >= 8008 && ch <= 8013) ||
  (ch >= 8016 && ch <= 8023) ||
  ch == 8025 ||
  ch == 8027 ||
  ch == 8029 ||
  ch == 8031 ||
  (ch >= 8040 && ch <= 8061) ||
  (ch >= 8112 && ch <= 8116) ||
  (ch >= 8118 && ch <= 8124) ||
  ch == 8126 ||
  (ch >= 8130 && ch <= 8132) ||
  (ch >= 8134 && ch <= 8140) ||
  (ch >= 8144 && ch <= 8147) ||
  (ch >= 8150 && ch <= 8155) ||
  (ch >= 8160 && ch <= 8172) ||
  (ch >= 8178 && ch <= 8180) ||
  (ch >= 8182 && ch <= 8188) ||
  ch == 8486 ||
  (ch >= 8490 && ch <= 8491) ||
  ch == 8494 ||
  (ch >= 8576 && ch <= 8578) ||
  (ch >= 12353 && ch <= 12436) ||
  (ch >= 12449 && ch <= 12538) ||
  (ch >= 12549 && ch <= 12588) ||
  (ch >= 44032 && ch <= 55203) ||
  (ch >= 19968 && ch <= 40869) ||
  (ch >= 12295 && ch <= 12321) ||
  (ch >= 12330 && ch <= 12335)
}

///|
fn is_name_start(ch : Int32) -> Bool {
  is_xml_letter(ch) || ch == 95 || ch == 58
}

///|
fn is_name_char(ch : Int32) -> Bool {
  is_name_start(ch) ||
  (ch >= 48 && ch <= 57) ||
  ch == 45 ||
  ch == 46 ||
  ch == 183
}

///|
fn known_xml_property(name : String) -> Bool {
  match name {
    "Nd"
    | "N"
    | "Nl"
    | "No"
    | "L"
    | "Lu"
    | "Ll"
    | "Lo"
    | "Lt"
    | "Lm"
    | "P"
    | "Pc"
    | "Pd"
    | "Ps"
    | "Pe"
    | "Pi"
    | "Pf"
    | "Po"
    | "Z"
    | "Zs"
    | "Zl"
    | "Zp"
    | "S"
    | "Sm"
    | "Sc"
    | "Sk"
    | "So"
    | "M"
    | "Mn"
    | "Mc"
    | "Me"
    | "C"
    | "Cc"
    | "Cf"
    | "Co"
    | "Cn"
    | "IsBasicLatin"
    | "IsLatin-1Supplement" => true
    _ => false
  }
}

///|
fn class_contains(
  code : String,
  ch : Int32,
) -> Bool raise @diagnostic.MoonconfError {
  if code.length() == 0 {
    return false
  }
  if code.has_prefix("p") || code.has_prefix("P") {
    let name = code[1:].to_owned()
    let found = match name {
      "Nd" => (ch >= 48 && ch <= 57) || (ch >= 1632 && ch <= 1641)
      "N" | "Nl" | "No" => (ch >= 48 && ch <= 57) || (ch >= 1632 && ch <= 1641)
      "L" | "Lu" | "Ll" | "Lo" | "Lt" | "Lm" => is_xml_letter(ch)
      "P" | "Pc" | "Pd" | "Ps" | "Pe" | "Pi" | "Pf" | "Po" =>
        (ch >= 33 && ch <= 47) ||
        (ch >= 58 && ch <= 64) ||
        (ch >= 91 && ch <= 96) ||
        (ch >= 123 && ch <= 126)
      "Z" | "Zs" | "Zl" | "Zp" => ch == 32 || ch == 9 || ch == 10 || ch == 13
      "S" | "Sm" | "Sc" | "Sk" | "So" =>
        (ch >= 36 && ch <= 36) ||
        ch == 43 ||
        ch == 60 ||
        ch == 61 ||
        ch == 62 ||
        ch == 94 ||
        ch == 96 ||
        ch == 124 ||
        ch == 126
      "M" | "Mn" | "Mc" | "Me" => ch >= 768 && ch <= 879
      "C" | "Cc" | "Cf" | "Co" | "Cn" =>
        (ch >= 0 && ch <= 31) || (ch >= 127 && ch <= 159)
      _ => false
    }
    if !known_xml_property(name) {
      raise regex_fail(
        "未识别的 XSD 字符类别: " + name,
        @diagnostic.SourceSpan::unknown("<xsd-pattern>"),
      )
    }
    return if code.has_prefix("P") { !found } else { found }
  }
  match code {
    "s" => ch == 32 || ch == 9 || ch == 10 || ch == 13
    "S" => !(ch == 32 || ch == 9 || ch == 10 || ch == 13)
    "d" => (ch >= 48 && ch <= 57) || (ch >= 1632 && ch <= 1641)
    "D" => !((ch >= 48 && ch <= 57) || (ch >= 1632 && ch <= 1641))
    "i" => is_name_start(ch)
    "I" => !is_name_start(ch)
    "c" => is_name_char(ch)
    "C" => !is_name_char(ch)
    "w" => ch > 127 || ascii_word(ch)
    "W" => !(ch > 127 || ascii_word(ch))
    _ => false
  }
}

///|
fn ranges_contain(
  ranges : Array[RegexRange],
  ch : Int32,
) -> Bool raise @diagnostic.MoonconfError {
  for range in ranges {
    if (
        range.class_code.length() == 0 && ch >= range.lower && ch <= range.upper
      ) ||
      class_contains(range.class_code, ch) {
      return true
    }
  }
  false
}

///|
fn parse_class(
  parser : RegexParser,
) -> RegexAtom raise @diagnostic.MoonconfError {
  let negated = if parser.peek() == 94 {
    parser.next() |> ignore
    true
  } else {
    false
  }
  let ranges : Array[RegexRange] = []
  while parser.peek() >= 0 && parser.peek() != 93 {
    let (lower, class_code) = class_char(parser)
    if class_code.length() > 0 {
      ranges.push({ lower: 0, upper: 0, class_code, })
    } else if parser.peek() == 45 &&
      parser.pos + 1 < parser.chars.length() &&
      parser.chars[parser.pos + 1] != 93 {
      parser.next() |> ignore
      let (upper, upper_class) = class_char(parser)
      if upper_class.length() > 0 {
        raise regex_fail(
          "字符类范围终点不能是转义类别",
          parser.location,
        )
      }
      if lower > upper {
        raise regex_fail("字符类范围下界大于上界", parser.location)
      }
      ranges.push({ lower, upper, class_code: "", })
    } else {
      ranges.push({ lower, upper: lower, class_code: "", })
    }
  }
  if parser.next() != 93 || ranges.length() == 0 {
    raise regex_fail("XSD 字符类无效或未关闭", parser.location)
  }
  let subtracted : Array[RegexRange] = []
  if parser.peek() == 45 &&
    parser.pos + 1 < parser.chars.length() &&
    parser.chars[parser.pos + 1] == 91 {
    parser.next() |> ignore
    match parse_class(parser) {
      Class(_, inner, _) =>
        for range in inner {
          subtracted.push(range)
        }
      _ =>
        raise regex_fail(
          "XSD 字符类相减目标必须是字符类",
          parser.location,
        )
    }
  }
  Class(negated, ranges, subtracted)
}

///|
fn parse_atom(
  parser : RegexParser,
) -> RegexAtom raise @diagnostic.MoonconfError {
  match parser.next() {
    46 => Dot
    40 => {
      let expression = parse_regex_expr(parser)
      if parser.next() != 41 {
        raise regex_fail("XSD 分组未关闭", parser.location)
      }
      Group(expression)
    }
    91 => parse_class(parser)
    92 => {
      parser.pos -= 1
      let (code, class_code) = class_char(parser)
      if class_code.length() > 0 {
        Class(false, [{ lower: 0, upper: 0, class_code, }], [])
      } else {
        Char(code)
      }
    }
    41 | 124 | 42 | 43 | 63 | -1 =>
      raise regex_fail("XSD pattern 原子无效", parser.location)
    ch => Char(ch)
  }
}

///|
fn parse_piece(
  parser : RegexParser,
) -> RegexPiece raise @diagnostic.MoonconfError {
  let atom = parse_atom(parser)
  let mut minimum = 1
  let mut maximum = 1
  match parser.peek() {
    42 => {
      parser.next() |> ignore
      minimum = 0
      maximum = -1
    }
    43 => {
      parser.next() |> ignore
      minimum = 1
      maximum = -1
    }
    63 => {
      parser.next() |> ignore
      minimum = 0
      maximum = 1
    }
    123 => {
      parser.next() |> ignore
      minimum = decimal_quantity(parser)
      maximum = minimum
      if parser.peek() == 44 {
        parser.next() |> ignore
        maximum = if parser.peek() == 125 {
          -1
        } else {
          decimal_quantity(parser)
        }
      }
      if parser.next() != 125 || (maximum >= 0 && maximum < minimum) {
        raise regex_fail("XSD pattern 量词范围无效", parser.location)
      }
    }
    _ => ()
  }
  { atom, minimum, maximum, }
}

///|
fn parse_regex_expr(
  parser : RegexParser,
) -> RegexExpr raise @diagnostic.MoonconfError {
  let branches : Array[Array[RegexPiece]] = []
  let branch : Array[RegexPiece] = []
  while parser.peek() >= 0 && parser.peek() != 124 && parser.peek() != 41 {
    branch.push(parse_piece(parser))
  }
  branches.push(branch)
  while parser.peek() == 124 {
    parser.next() |> ignore
    branches.push(parse_regex_expr(parser).branches[0])
  }
  { branches, }
}

///|
fn append_position(result : Array[Int32], pos : Int32) -> Unit {
  for existing in result {
    if existing == pos {
      return
    }
  }
  result.push(pos)
}

///|
fn match_expr(
  parser : RegexParser,
  expression : RegexExpr,
  chars : Array[Int32],
  pos : Int32,
  budget : Array[Int32],
) -> Array[Int32] raise @diagnostic.MoonconfError {
  let result : Array[Int32] = []
  for branch in expression.branches {
    for end in match_branch(parser, branch, 0, chars, pos, budget) {
      append_position(result, end)
    }
  }
  result
}

///|
fn match_branch(
  parser : RegexParser,
  pieces : Array[RegexPiece],
  index : Int32,
  chars : Array[Int32],
  pos : Int32,
  budget : Array[Int32],
) -> Array[Int32] raise @diagnostic.MoonconfError {
  budget[0] -= 1
  if budget[0] < 0 {
    raise regex_fail("XSD pattern 求值超过处理上限", parser.location)
  }
  if index >= pieces.length() {
    return [pos]
  }
  let piece = pieces[index]
  let limit = if piece.maximum < 0 {
    chars.length() - pos + 1
  } else {
    piece.maximum
  }
  let levels : Array[Array[Int32]] = [[pos]]
  for _ in 0..<limit {
    let next : Array[Int32] = []
    for current in levels[levels.length() - 1] {
      match piece.atom {
        Char(_) | Dot | Class(_) =>
          if current < chars.length() {
            let matches = match piece.atom {
              Char(ch) => ch == chars[current]
              Dot => chars[current] != 10 && chars[current] != 13
              Class(negated, ranges, subtracted) => {
                let found = ranges_contain(ranges, chars[current]) &&
                  !ranges_contain(subtracted, chars[current])
                if negated {
                  !found
                } else {
                  found
                }
              }
              Group(_) => false
            }
            if matches {
              append_position(next, current + 1)
            }
          }
        Group(expression) =>
          for end in match_expr(parser, expression, chars, current, budget) {
            append_position(next, end)
          }
      }
    }
    if next.length() == 0 || next == levels[levels.length() - 1] {
      break
    }
    levels.push(next)
  }
  let result : Array[Int32] = []
  let mut repetition = levels.length() - 1
  while repetition >= piece.minimum && repetition >= 0 {
    for current in levels[repetition] {
      for end in match_branch(parser, pieces, index + 1, chars, current, budget) {
        append_position(result, end)
      }
    }
    repetition -= 1
  }
  result
}

///|
fn validate_xsd_pattern(
  text : String,
  location : @diagnostic.SourceSpan,
) -> Unit raise @diagnostic.MoonconfError {
  let parser = { chars: codepoints(text), pos: 0, location, }
  parse_regex_expr(parser) |> ignore
  if parser.pos != parser.chars.length() {
    raise regex_fail("XSD pattern 含多余右括号", location)
  }
}

///|
fn xsd_pattern_matches(
  text : String,
  value : String,
  location : @diagnostic.SourceSpan,
) -> Bool raise @diagnostic.MoonconfError {
  let parser = { chars: codepoints(text), pos: 0, location, }
  let expression = parse_regex_expr(parser)
  if parser.pos != parser.chars.length() {
    raise regex_fail("XSD pattern 含多余右括号", location)
  }
  for end in match_expr(parser, expression, codepoints(value), 0, [200000]) {
    if end == codepoints(value).length() {
      return true
    }
  }
  false
}
