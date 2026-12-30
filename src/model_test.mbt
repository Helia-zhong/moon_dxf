///|
test "documents keep independent collections and distinguish unknown bounds" {
  let doc = @moon_dxf.DxfDocument::new()
  let p = @moon_dxf.Point2D::new(1, 2)
  doc.blocks.push({
    name: "dot",
    base: p,
    entities: [Circle(layer="0", center=p, radius=1)],
  })
  doc.entities.push(
    Insert(
      layer="mark",
      name="dot",
      position=p,
      scale={ x: 1, y: 1, },
      rotation=90,
    ),
  )
  assert_true(doc.entities[0].layer() == "mark")
  assert_true(doc.blocks[0].entities[0].layer() == "0")
  assert_true(doc.header.extmin is None)
  assert_true(@moon_dxf.DxfDocument::new().entities.is_empty())
}
