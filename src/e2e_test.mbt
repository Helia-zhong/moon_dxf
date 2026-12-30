///|
test "plate.dxf: closed cutting paths, drill bounds, native SVG arcs and label" {
  let doc = @moon_dxf.parse(plate_sample)
  assert_true(doc.header.insunits == Some(4) && doc.layers.length() == 4)
  assert_true(doc.entities.length() == 5 && doc.open_endpoints().is_empty())
  let g = doc.geometry()
  assert_true(
    g.bounds == Some({ min: { x: 0, y: 0, }, max: { x: 120, y: 60, }, }),
  )
  assert_true(
    g.by_layer["DRILL"] == { min: { x: 10, y: 25, }, max: { x: 110, y: 35, }, },
  )
  assert_true(g.total_length.is_close(420.0 + 30.0 * @math.PI))
  let svg = doc.to_svg()
  assert_true(svg.contains("transform=\"scale(1 -1)\""))
  assert_true(svg.contains("PLATE A &amp; B</text>"))
  assert_true(svg.split("<g data-layer=").count() == 4)
  assert_true(
    svg.split("<circle ").count() == 3 &&
    svg.split(" A 5 5 0 0 1 ").count() == 3,
  )
  assert_true(svg.contains(" Z\"/>"))
}

///|
test "assembly.dxf: expand rotated brackets and omit the disabled guide only in SVG" {
  let doc = @moon_dxf.parse(assembly_sample)
  assert_true(doc.blocks.length() == 1 && doc.entities.length() == 4)
  assert_true(doc.expand().length() == 12)
  let g = doc.geometry()
  assert_true(g.by_layer["BRACKET"].max.y.is_close(50))
  assert_true(g.by_layer["BRACKET"].max.x.is_close(90))
  assert_true(g.total_length.is_close(320.0 + 36.0 * @math.PI))
  assert_true(doc.open_endpoints().length() == 4)
  let svg = doc.to_svg()
  assert_true(svg.contains("viewBox=\"-3 -53 106 56\""))
  assert_true(svg.contains("data-layer=\"BRACKET\""))
  assert_false(svg.contains("GUIDE"))
  assert_true(
    svg.split("<line ").count() == 8 && svg.split("<path ").count() == 3,
  )
}

///|
test "SVG escapes names, preserves text direction and handles empty geometry" {
  let doc = @moon_dxf.DxfDocument::new()
  assert_true(doc.to_svg().contains("viewBox=\"0 0 1 1\""))
  doc.entities.push(
    Text(
      layer="a\"&<",
      position={ x: 1, y: 2, },
      height=2,
      rotation=30,
      content="<tag>'&\"",
    ),
  )
  let svg = doc.to_svg()
  assert_true(svg.contains("data-layer=\"a&quot;&amp;&lt;\""))
  assert_true(svg.contains("rotate(30) scale(1 -1)"))
  assert_true(svg.contains("&lt;tag&gt;&apos;&amp;&quot;"))
}

///|
test "SVG distinguishes clockwise bulges and large counterclockwise arcs" {
  let doc = @moon_dxf.DxfDocument::new()
  doc.entities.push(
    Arc(
      layer="A",
      center={ x: 0, y: 0, },
      radius=2,
      start_angle=0,
      end_angle=270,
    ),
  )
  doc.entities.push(
    LwPolyline(layer="A", closed=false, vertices=[
      { point: { x: 0, y: 0, }, bulge: -1, },
      { point: { x: 2, y: 0, }, bulge: 0, },
    ]),
  )
  let svg = doc.to_svg()
  assert_true(svg.contains(" A 2 2 0 1 1 ") && svg.contains(" A 1 1 0 0 0 "))
}

///|
test "README: a 3-4-5 line to SVG" {
  let source = "0\nSECTION\n2\nENTITIES\n0\nLINE\n8\nEdge\n10\n0\n20\n0\n11\n3\n21\n4\n0\nENDSEC\n0\nEOF\n"
  let doc = @moon_dxf.parse(source)
  let g = doc.geometry()
  assert_true(g.total_length == 5)
  assert_true(g.by_layer["Edge"].max == { x: 3, y: 4, })
  assert_true(doc.open_endpoints().length() == 2)
  assert_true(doc.to_svg().contains("data-layer=\"Edge\""))
}
