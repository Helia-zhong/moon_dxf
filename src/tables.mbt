///|
fn read_layers(lexer : Lexer, layers : Array[DxfLayer]) -> Unit raise DxfError {
  let mut in_layers = false
  lexer.records("TABLES", record => {
    match record.kind {
      "TABLE" => in_layers = record.get(2) is Some(Str("LAYER"))
      "ENDTAB" => in_layers = false
      "LAYER" if in_layers => {
        let name = record.text(2)
        guard !name.trim().is_empty() else {
          raise InvalidDxf(record.line, "empty layer name")
        }
        let color = match record.get(62) {
          Some(Integer(index)) => index
          _ => 7
        }
        guard color >= -255 && color <= 255 else {
          raise InvalidDxf(record.line, "invalid layer color index \{color}")
        }
        layers.push({ name, color_index: color.abs(), is_on: color >= 0, })
      }
      _ => ()
    }
  })
}
