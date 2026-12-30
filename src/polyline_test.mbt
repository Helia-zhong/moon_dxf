///|
test "closed flag is a bit, and final bulge connects back to the first point" {
  let es = entities(
    "0\nLWPOLYLINE\n8\nPath\n90\n3\n70\n129\n10\n0\n20\n0\n10\n1\n20\n2\n10\n2\n20\n0\n42\n1",
  )
  guard es[0] is LwPolyline(vertices~, closed~, layer~) else {
    fail("wrong entity")
  }
  assert_true(closed && layer == "Path" && vertices[2].bulge == 1)
  let points = @moon_dxf.polyline_points(vertices, closed~)
  assert_true(points.length() == 39 && points[0] == points[38])
  assert_true(points[20].x.is_close(1) && points[20].y.is_close(1))
}

///|
test "signed semicircles, major arcs and exact open endpoints" {
  for bulge in [1.0, -1.0, 2.0, -2.0] {
    let pts = @moon_dxf.polyline_points(
      [
        { point: { x: 0, y: 0, }, bulge, },
        { point: { x: 2, y: 0, }, bulge: 1, },
      ],
      closed=false,
    )
    assert_true(
      pts[0] == { x: 0, y: 0, } && pts.last() == Some({ x: 2, y: 0, }),
    )
    assert_true(pts[1].y * bulge < 0)
    if bulge.abs() == 1 {
      assert_true(pts[18].y.is_close(-bulge))
    } else {
      assert_true(pts.length() > 37)
    }
  }
}

///|
test "invalid counts and incomplete vertices fail at the polyline" {
  for body in ["90\n2\n10\n0\n20\n1", "10\n1\n10\n2\n20\n3", "20\n1\n10\n2"] {
    let result = Ok(entities("0\nLWPOLYLINE\n" + body)) catch { e => Err(e) }
    assert_true(result is Err(_))
  }
}
