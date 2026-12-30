///|
fn read_header(lexer : Lexer, initial : DxfHeader) -> DxfHeader raise DxfError {
  let mut insunits = initial.insunits
  let mut extmin = initial.extmin
  let mut extmax = initial.extmax
  lexer.records("HEADER", record => {
    match record.kind {
      "$INSUNITS" => insunits = Some(record.integer(70))
      "$EXTMIN" => extmin = Some(record.point(10))
      "$EXTMAX" => extmax = Some(record.point(10))
      _ => ()
    }
  })
  { insunits, extmin, extmax, }
}
