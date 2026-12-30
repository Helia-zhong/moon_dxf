///|
/// Quick format probe, not a substitute for parsing the document.
pub fn looks_like_dxf(source : String) -> Bool {
  let lines = source.trim_start(chars="\uFEFF \t\r\n").split("\n")
  while lines.next() is Some(code) {
    guard lines.next() is Some(value) else { return false }
    match code.trim() {
      "999" => continue
      "0" => return value.trim() == "SECTION"
      _ => return false
    }
  }
  false
}
