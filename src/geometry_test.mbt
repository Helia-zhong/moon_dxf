///|
test "global and per-layer bounds use the wrapped sweep, not a full circle" {
  let doc = @moon_dxf.DxfDocument::new()
  assert_true(doc.geometry().bounds is None)
  doc.entities.push(
    Line(layer="A", start={ x: -4, y: 0, }, end={ x: -1, y: 4, }),
  )
  doc.entities.push(
    Arc(
      layer="B",
      center={ x: 1, y: 0, },
      radius=2,
      start_angle=300,
      end_angle=60,
    ),
  )
  let g = doc.geometry()
  guard g.bounds is Some(b) else { fail("missing bounds") }
  assert_true(b.min.x == -4 && b.max == { x: 3, y: 4, })
  assert_true(g.by_layer["B"].min.x.is_close(2))
  assert_true(g.by_layer["B"].max.y.is_close(3.0.sqrt()))
  assert_true(g.by_layer["A"].max.x == -1)
  assert_true(g.total_length.is_close(5.0 + 4.0 * @math.PI / 3))
}

///|
test "negative bulge length and extrema include curved edge and straight closure" {
  let doc = @moon_dxf.DxfDocument::new()
  doc.entities.push(
    LwPolyline(layer="P", closed=true, vertices=[
      { point: { x: 0, y: 0, }, bulge: -1, },
      { point: { x: 2, y: 0, }, bulge: 0, },
    ]),
  )
  let g = doc.geometry()
  assert_true(g.total_length.is_close(@math.PI + 2))
  assert_true(g.by_layer["P"].max.y.is_close(1))
  assert_true(doc.open_endpoints().is_empty())
}

///|
test "nonuniformly transformed circle uses ellipse perimeter and rotated extrema" {
  let doc = @moon_dxf.DxfDocument::new()
  doc.blocks.push({
    name: "C",
    base: { x: 0, y: 0, },
    entities: [Circle(layer="0", center={ x: 0, y: 0, }, radius=1)],
  })
  doc.entities.push(
    Insert(
      layer="Ellipse",
      name="C",
      position={ x: 3, y: 4, },
      scale={ x: 2, y: 1, },
      rotation=45,
    ),
  )
  let g = doc.geometry()
  let b = g.by_layer["Ellipse"]
  assert_true(
    (b.max.x - 3).is_close(2.5.sqrt()) && (4.0 - b.min.y).is_close(2.5.sqrt()),
  )
  assert_true((g.total_length - 9.688448220547675).abs() < 1.0e-9)
  assert_true(doc.open_endpoints().is_empty())
}

///|
test "segment intersection includes contacts, overlap and degenerate points" {
  let a = @moon_dxf.Point2D::new(0, 0)
  let b = @moon_dxf.Point2D::new(4, 0)
  let p = @moon_dxf.Point2D::new(2, 0)
  assert_true(
    @moon_dxf.segments_intersect(a, b, { x: 1, y: -1, }, { x: 1, y: 1, }),
  )
  assert_true(@moon_dxf.segments_intersect(a, b, b, { x: 5, y: 2, }))
  assert_true(@moon_dxf.segments_intersect(a, b, p, { x: 6, y: 0, }))
  assert_true(@moon_dxf.segments_intersect(p, p, a, b))
  assert_false(
    @moon_dxf.segments_intersect(a, b, { x: 5, y: 0, }, { x: 9, y: 0, }),
  )
  assert_false(
    @moon_dxf.segments_intersect(a, b, { x: 1, y: 1, }, { x: 2, y: 1, }),
  )
  assert_false(@moon_dxf.segments_intersect(a, a, b, b))
}

///|
test "endpoint matching spans grid boundaries, open polylines and arc joins" {
  let doc = @moon_dxf.DxfDocument::new()
  doc.entities.push(
    Line(layer="A", start={ x: -3, y: 0, }, end={ x: -0.0001, y: 0, }),
  )
  doc.entities.push(
    LwPolyline(layer="B", closed=false, vertices=[
      { point: { x: 0.0001, y: 0, }, bulge: 0, },
      { point: { x: 1, y: 0, }, bulge: 0, },
    ]),
  )
  doc.entities.push(
    Arc(
      layer="B",
      center={ x: 0, y: 0, },
      radius=1,
      start_angle=0,
      end_angle=90,
    ),
  )
  let points = doc.open_endpoints(tolerance=0.001)
  assert_true(
    points.length() == 2 && points[0].x == -3 && points[1].y.is_close(1),
  )
  assert_true(doc.open_endpoints().length() == 4)
}
