///|
pub(all) suberror DxfError {
  InvalidDxf(Int32, String)
  MissingBlock(String)
  RecursiveBlock(String)
  ExpansionLimit(String)
}

///|
#derive(Eq)
pub(all) enum GroupValue {
  Integer(Int32)
  Long(Int64)
  Real(Double)
  Str(String)
}

///|
/// `line` is the one-based line of the group code, not its value.
#derive(Eq)
pub(all) struct GroupCodePair {
  code : Int32
  value : GroupValue
  line : Int32
}

///|
struct Lexer {
  lines : Iter[StringView]
  mut line : Int32
}

///|
/// Consume physical lines on demand; no array of lines or tokens is built.
pub fn Lexer::from_lines(lines : Iter[StringView]) -> Lexer {
  { lines, line: 0, }
}

///|
pub fn Lexer::new(source : String) -> Lexer {
  let text = match source.strip_suffix("\n") {
    Some(s) => s
    None => source[:]
  }
  Lexer::from_lines(text.trim_start(chars="\uFEFF").split("\n"))
}

///|
fn decode_value(
  code : Int32,
  raw : StringView,
  line : Int32,
) -> GroupValue raise DxfError {
  let s = raw.trim()
  match code {
    10..<=59 | 110..<=149 | 210..<=239 | 460..<=469 | 1010..<=1059 => {
      let n = @string.parse_double(s) catch {
        _ => raise InvalidDxf(line, "group \{code}: expected real, got '\{s}'")
      }
      guard n.is_finite() else {
        raise InvalidDxf(line, "group \{code}: non-finite number")
      }
      Real(n)
    }
    160..<=169 =>
      Long(
        @string.parse_int64(s, radix=10) catch {
          _ =>
            raise InvalidDxf(
              line,
              "group \{code}: expected 64-bit integer, got '\{s}'",
            )
        },
      )
    60..<=79
    | 90..<=99
    | 170..<=179
    | 270..<=299
    | 370..<=389
    | 400..<=409
    | 420..<=429
    | 440..<=459
    | 1060..<=1071 =>
      Integer(
        @string.parse_int(s, radix=10) catch {
          _ =>
            raise InvalidDxf(
              line,
              "group \{code}: expected integer, got '\{s}'",
            )
        },
      )
    _ => Str(raw.trim_end(chars=" \t\r").to_owned())
  }
}

///|
pub fn Lexer::next(self : Lexer) -> GroupCodePair? raise DxfError {
  while self.lines.next() is Some(raw) {
    self.line += 1
    let s = raw.trim()
    if s.is_empty() {
      continue
    }
    let line = self.line
    let code = @string.parse_int(s, radix=10) catch {
      _ => raise InvalidDxf(line, "invalid group code '\{s}'")
    }
    guard code >= 0 && code <= 1071 else {
      raise InvalidDxf(line, "group code out of range: \{code}")
    }
    guard self.lines.next() is Some(value) else {
      raise InvalidDxf(line + 1, "missing value for group \{code}")
    }
    self.line += 1
    return Some({ code, value: decode_value(code, value, self.line), line, })
  }
  None
}
