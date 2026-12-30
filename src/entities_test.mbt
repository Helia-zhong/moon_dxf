///|
fn entities(
  body : String,
) -> Array[@moon_dxf.DxfEntity] raise @moon_dxf.DxfError {
  @moon_dxf.parse("0\nSECTION\n2\nENTITIES\n" + body + "\n0\nENDSEC\n0\nEOF").entities
}

///|
test "parse line, circle and wrapped arc across an unsupported entity" {
  let es = entities(
    "0\nLINE\n8\nEdge\n10\n-1\n11\n3\n21\n4\n20\n0\n30\n100\n" +
    "0\nSPLINE\n8\nIgnore\n10\n999\n0\nCIRCLE\n20\n6\n40\n2.5\n10\n5\n" +
    "0\nARC\n10\n0\n20\n1\n40\n3\n8\nCurve\n51\n15\n50\n350",
  )
  assert_true(
    es ==
    [
      Line(layer="Edge", start={ x: -1, y: 0, }, end={ x: 3, y: 4, }),
      Circle(layer="0", center={ x: 5, y: 6, }, radius=2.5),
      Arc(
        layer="Curve",
        center={ x: 0, y: 1, },
        radius=3,
        start_angle=350,
        end_angle=15,
      ),
    ],
  )
}

///|
test "preserve leading TEXT spaces, position, height and rotation" {
  let es = entities(
    "0\nTEXT\n10\n5\n20\n-2\n1\n  A&B\n8\nNotes\n40\n2.5\n50\n30",
  )
  assert_true(
    es ==
    [
      Text(
        layer="Notes",
        position={ x: 5, y: -2, },
        content="  A&B",
        height=2.5,
        rotation=30,
      ),
    ],
  )
}

///|
test "malformed supported entities are not silently discarded" {
  for
    body in [
      "0\nLINE\n10\n5\n20\n1", "0\nCIRCLE\n10\n1\n20\n2\n40\n-1", "0\nARC\n10\n0\n20\n1\n40\n1\n50\n0",
      "0\nTEXT\n10\n0\n20\n0",
    ] {
    let result = Ok(entities(body)) catch { e => Err(e) }
    assert_true(result is Err(_))
  }
}
