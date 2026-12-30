///|
test "probe recognizes an ASCII section after a comment, not binary DXF" {
  assert_true(
    @moon_dxf.looks_like_dxf("\uFEFF999\r\nCAD\r\n  0\r\nSECTION\r\n"),
  )
  assert_false(@moon_dxf.looks_like_dxf("AutoCAD Binary DXF\r\n"))
  assert_false(@moon_dxf.looks_like_dxf("0\n"))
}
