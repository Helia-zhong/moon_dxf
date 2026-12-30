///|
test "block base, nonuniform scale, rotation, translation and effective layers" {
  let doc = @moon_dxf.parse(
    "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nPart\n10\n1\n20\n2\n" +
    "0\nLINE\n10\n1\n20\n2\n11\n3\n21\n3\n0\nCIRCLE\n8\nHoles\n10\n1\n20\n2\n40\n1\n0\nENDBLK\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n0\nINSERT\n8\nAssembly\n2\nPART\n10\n10\n20\n20\n41\n2\n42\n3\n50\n90\n0\nENDSEC\n0\nEOF",
  )
  let es = doc.expand()
  assert_true(
    es.length() == 2 && es[0].layer == "Assembly" && es[1].layer == "Holes",
  )
  guard es[0].entity is Line(start~, end~, ..) else { fail("expected line") }
  let a = es[0].transform.apply(start)
  let b = es[0].transform.apply(end)
  assert_true(a.x.is_close(10) && a.y.is_close(20))
  assert_true(b.x.is_close(7) && b.y.is_close(24))
}

///|
test "nested instances compose in parent order and allow siblings" {
  let doc = @moon_dxf.parse(
    "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nA\n" +
    "0\nINSERT\n2\nB\n10\n1\n20\n0\n0\nINSERT\n2\nB\n10\n2\n20\n0\n0\nENDBLK\n" +
    "0\nBLOCK\n2\nB\n0\nTEXT\n1\nTag\n10\n0\n20\n0\n0\nENDBLK\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n0\nINSERT\n2\nA\n8\nOff\n10\n5\n20\n0\n41\n-2\n0\nENDSEC\n0\nEOF",
  )
  doc.layers.push({ name: "Off", color_index: 1, is_on: false, })
  let es = doc.expand()
  assert_true(es.length() == 2 && !es[1].visible)
  assert_true(es[0].transform.tx == 3 && es[1].transform.tx == 1)
}

///|
test "unresolved and recursive block references report distinct errors" {
  let doc = @moon_dxf.DxfDocument::new()
  let ref_entity = entities("0\nINSERT\n2\nA\n10\n0\n20\n0")[0]
  doc.entities.push(ref_entity)
  let missing = Ok(doc.expand()) catch { e => Err(e) }
  assert_true(missing is Err(@moon_dxf.MissingBlock("A")))
  doc.blocks.push({ name: "A", base: { x: 0, y: 0, }, entities: [ref_entity], })
  let cycle = Ok(doc.expand()) catch { e => Err(e) }
  assert_true(cycle is Err(@moon_dxf.RecursiveBlock("A")))
}
