///|
fn read_polyline(record : Record, layer : String) -> DxfEntity raise DxfError {
  let vertices : Array[Vertex] = []
  let mut x : Double? = None
  let mut y : Double? = None
  let mut bulge = 0.0
  fn finish_vertex() -> Unit raise DxfError {
    if x is Some(px) {
      guard y is Some(py) else {
        raise InvalidDxf(record.line, "LWPOLYLINE: missing vertex Y")
      }
      vertices.push({ point: Point2D::new(px, py), bulge, })
    }
  }
  for field in record.fields {
    match (field.code, field.value) {
      (10, Real(n)) => {
        finish_vertex()
        x = Some(n)
        y = None
        bulge = 0
      }
      (20, Real(n)) => {
        guard x is Some(_) && y is None else {
          raise InvalidDxf(field.line, "LWPOLYLINE: unexpected vertex Y")
        }
        y = Some(n)
      }
      (42, Real(n)) => {
        guard x is Some(_) else {
          raise InvalidDxf(field.line, "LWPOLYLINE: bulge before first vertex")
        }
        bulge = n
      }
      _ => ()
    }
  }
  finish_vertex()
  if vertices.is_empty() ||
    (record.get(90) is Some(Integer(n)) && n != vertices.length()) {
    raise InvalidDxf(record.line, "LWPOLYLINE: invalid vertex count")
  }
  let closed = record.get(70) is Some(Integer(flags)) && (flags & 1) != 0
  LwPolyline(layer~, vertices~, closed~)
}

///|
/// Signed sweep in radians; negative bulges traverse clockwise.
priv struct CircularSpan {
  center : Point2D
  radius : Double
  start : Double
  sweep : Double
}

///|
fn CircularSpan::at(self : CircularSpan, angle : Double) -> Point2D {
  {
    x: self.center.x + self.radius * @math.cos(angle),
    y: self.center.y + self.radius * @math.sin(angle),
  }
}

///|
/// Offset from the chord midpoint along its left normal is c / (2 tan(sweep/2)).
fn bulge_span(a : Point2D, b : Point2D, bulge : Double) -> CircularSpan? {
  if bulge == 0 || a == b {
    return None
  }
  let k = (1.0 / bulge - bulge) / 4
  let center : Point2D = {
    x: (a.x + b.x) / 2 - (b.y - a.y) * k,
    y: (a.y + b.y) / 2 + (b.x - a.x) * k,
  }
  Some({
    center,
    radius: @math.hypot(a.x - center.x, a.y - center.y),
    start: @math.atan2(a.y - center.y, a.x - center.x),
    sweep: 4 * @math.atan(bulge),
  })
}

///|
/// Visit the closing edge once, with the last vertex's outgoing bulge.
fn poly_edges(
  vertices : Array[Vertex],
  closed : Bool,
  visit : (Point2D, Point2D, CircularSpan?) -> Unit,
) -> Unit {
  let n = vertices.length()
  if n < 2 {
    return
  }
  let edges = if closed { n } else { n - 1 }
  for i in 0..<edges {
    let a = vertices[i]
    let b = vertices[(i + 1) % n].point
    visit(a.point, b, bulge_span(a.point, b, a.bulge))
  }
}

///|
/// Sample only interior points so the caller can preserve exact DXF endpoints.
fn CircularSpan::interior(self : CircularSpan, out : Array[Point2D]) -> Unit {
  let count = (self.sweep.abs() * 36 / @math.PI).ceil().to_int()
  for i in 1..<count {
    out.push(
      self.at(self.start + self.sweep * i.to_double() / count.to_double()),
    )
  }
}

///|
/// At most five degrees per chord. Closed output repeats its first point.
pub fn polyline_points(
  vertices : Array[Vertex],
  closed~ : Bool,
) -> Array[Point2D] {
  if vertices.is_empty() {
    return []
  }
  let points = [vertices[0].point]
  poly_edges(vertices, closed, (_, b, arc) => {
    if arc is Some(span) {
      span.interior(points)
    }
    points.push(b)
  })
  points
}
