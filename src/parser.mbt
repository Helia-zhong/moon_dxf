///|
/// A HEADER variable (code 9) or a single DXF record (code 0).
priv struct Record {
  kind : String
  line : Int32
  fields : Array[GroupCodePair]
}

///|
fn Record::get(self : Record, code : Int32) -> GroupValue? {
  for field in self.fields {
    if field.code == code {
      return Some(field.value)
    }
  }
  None
}

///|
fn Record::text(self : Record, code : Int32) -> String raise DxfError {
  guard self.get(code) is Some(Str(s)) else {
    raise InvalidDxf(self.line, "\{self.kind}: missing string group \{code}")
  }
  s
}

///|
fn Record::integer(self : Record, code : Int32) -> Int32 raise DxfError {
  guard self.get(code) is Some(Integer(n)) else {
    raise InvalidDxf(self.line, "\{self.kind}: missing integer group \{code}")
  }
  n
}

///|
fn Record::number(self : Record, code : Int32) -> Double raise DxfError {
  guard self.get(code) is Some(Real(n)) else {
    raise InvalidDxf(self.line, "\{self.kind}: missing numeric group \{code}")
  }
  n
}

///|
fn Record::point(self : Record, code : Int32) -> Point2D raise DxfError {
  Point2D::new(self.number(code), self.number(code + 10))
}

///|
fn Lexer::required(
  self : Lexer,
  expected : String,
) -> GroupCodePair raise DxfError {
  while self.next() is Some(pair) {
    if pair.code != 999 {
      return pair
    }
  }
  raise InvalidDxf(
    self.line + 1,
    "unexpected end of input; expected \{expected}",
  )
}

///|
/// Only buffer one record. Unknown sections still consume their ENDSEC.
fn Lexer::records(
  self : Lexer,
  section : String,
  visit : (Record) -> Unit raise DxfError,
) -> Unit raise DxfError {
  let marker = if section == "HEADER" { 9 } else { 0 }
  let mut current : Record? = None
  while true {
    let pair = self.required("ENDSEC")
    if pair.code == marker || pair.code == 0 {
      guard pair.value is Str(s) else {
        raise InvalidDxf(pair.line, "expected record name")
      }
      let kind = s.trim().to_owned()
      if current is Some(record) {
        visit(record)
      }
      if pair.code == 0 {
        if kind == "ENDSEC" {
          return
        }
        if kind == "EOF" || kind == "SECTION" || marker == 9 {
          raise InvalidDxf(
            pair.line,
            "\{section}: expected ENDSEC before \{kind}",
          )
        }
      }
      current = Some({ kind, line: pair.line, fields: [], })
    } else if current is Some(record) {
      record.fields.push(pair)
    }
  }
}

///|
/// Parse a complete ASCII DXF file. Unrecognized sections are ignored.
pub fn parse(source : String) -> DxfDocument raise DxfError {
  let lexer = Lexer::new(source)
  let doc = DxfDocument::new()
  let mut header = doc.header
  while true {
    let pair = lexer.required("SECTION or EOF")
    guard pair is { code: 0, value: Str(tag), .. } else {
      raise InvalidDxf(pair.line, "expected group 0 SECTION or EOF")
    }
    if tag.trim() == "EOF" {
      break
    }
    guard tag.trim() == "SECTION" else {
      raise InvalidDxf(pair.line, "expected SECTION")
    }
    let name = lexer.required("section name")
    guard name is { code: 2, value: Str(section), .. } else {
      raise InvalidDxf(name.line, "expected section name in group 2")
    }
    match section.trim() {
      "HEADER" => header = read_header(lexer, header)
      "TABLES" => read_layers(lexer, doc.layers)
      "BLOCKS" => read_blocks(lexer, doc.blocks)
      "ENTITIES" =>
        lexer.records("ENTITIES", record => {
          if read_entity(record) is Some(entity) {
            doc.entities.push(entity)
          }
        })
      _ => lexer.records(section, _ => ())
    }
  }
  { ..doc, header, }
}
