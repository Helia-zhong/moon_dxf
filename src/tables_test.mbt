///|
test "TABLES respects table boundaries, signed ACI and drawing order" {
  let src = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLTYPE\n0\nLTYPE\n2\nDASHED\n0\nENDTAB\n" +
    "0\nTABLE\n2\nLAYER\n70\n3\n0\nLAYER\n2\n0\n62\n7\n70\n0\n" +
    "0\nLAYER\n62\n-5\n2\nHidden\n6\nDASHED\n0\nLAYER\n2\nNotes\n70\n1\n0\nENDTAB\n" +
    "0\nTABLE\n2\nSTYLE\n0\nLAYER\n2\nNot a layer\n0\nENDTAB\n0\nENDSEC\n0\nEOF"
  let layers = @moon_dxf.parse(src).layers
  assert_true(
    layers ==
    [
      { name: "0", color_index: 7, is_on: true, },
      { name: "Hidden", color_index: 5, is_on: false, },
      { name: "Notes", color_index: 7, is_on: true, },
    ],
  )
}

///|
test "reject unnamed layers and invalid color indexes" {
  for body in ["62\n7", "2\nBad\n62\n-500"] {
    let src = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n0\nLAYER\n" +
      body +
      "\n0\nENDTAB\n0\nENDSEC\n0\nEOF"
    let result = Ok(@moon_dxf.parse(src)) catch { e => Err(e) }
    assert_true(result is Err(_))
  }
}
