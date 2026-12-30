///|
test "HEADER reads units and 2D extents by group, not order" {
  let source = "999\nCAD\n0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1027\n" +
    "9\n$INSUNITS\n70\n4\n9\n$EXTMIN\n20\n-2.5\n10\n-30\n30\n9\n" +
    "9\n$EXTMAX\n10\n100\n999\nignored\n20\n80\n0\nENDSEC\n0\nEOF\n"
  let h = @moon_dxf.parse(source).header
  assert_true(h.insunits == Some(4))
  assert_true(h.extmin == Some({ x: -30, y: -2.5, }))
  assert_true(h.extmax == Some({ x: 100, y: 80, }))
}

///|
test "unknown sections do not leak header variables" {
  let doc = @moon_dxf.parse(
    "0\nSECTION\n2\nCUSTOM\n9\n$INSUNITS\n70\n9\n0\nENDSEC\n0\nEOF",
  )
  assert_true(doc.header.insunits is None)
}

///|
test "missing coordinate cannot be borrowed from the next variable" {
  let prefix = "0\nSECTION\n2\nHEADER\n"
  for
    tail in [
      "9\n$EXTMIN\n10\n1\n9\n$EXTMAX\n20\n7\n0\nENDSEC\n0\nEOF", "0\nEOF", "0\nENDSEC",
    ] {
    let result = Ok(@moon_dxf.parse(prefix + tail)) catch { e => Err(e) }
    assert_true(result is Err(_))
  }
}
