///|
fn orientation(a : Point2D, b : Point2D, p : Point2D) -> Double {
  (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
}

///|
fn near_segment(a : Point2D, b : Point2D, p : Point2D, eps : Double) -> Bool {
  let dx = b.x - a.x
  let dy = b.y - a.y
  if a == b {
    return a.distance(p) <= eps
  }
  let t = (((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy))
    .max(0)
    .min(1)
  p.distance({ x: a.x + t * dx, y: a.y + t * dy, }) <= eps
}

///|
/// Inclusive: endpoint touches, collinear overlap and point segments count.
pub fn segments_intersect(
  a : Point2D,
  b : Point2D,
  c : Point2D,
  d : Point2D,
  tolerance~ : Double = 1.0e-9,
) -> Bool {
  let eps = tolerance.abs()
  if near_segment(a, b, c, eps) ||
    near_segment(a, b, d, eps) ||
    near_segment(c, d, a, eps) ||
    near_segment(c, d, b, eps) {
    return true
  }
  (orientation(a, b, c) > 0) != (orientation(a, b, d) > 0) &&
  (orientation(c, d, a) > 0) != (orientation(c, d, b) > 0)
}

///|
/// Find unmatched path endpoints across all effective layers. Search adjacent
/// grid cells as well, since two close points can straddle a cell boundary.
pub fn DxfDocument::open_endpoints(
  self : DxfDocument,
  tolerance~ : Double = 1.0e-7,
) -> Array[Point2D] raise DxfError {
  let points : Array[Point2D] = []
  for item in self.expand() {
    let m = item.transform
    match item.entity {
      Line(start~, end~, ..) => {
        points.push(m.apply(start))
        points.push(m.apply(end))
      }
      Arc(center~, radius~, start_angle~, end_angle~, ..) => {
        let span = arc_span(center, radius, start_angle, end_angle)
        if span.sweep < @math.PI * 2 {
          points.push(m.apply(span.at(span.start)))
          points.push(m.apply(span.at(span.start + span.sweep)))
        }
      }
      LwPolyline(vertices~, closed=false, ..) if vertices.length() >= 2 => {
        points.push(m.apply(vertices[0].point))
        points.push(m.apply(vertices[vertices.length() - 1].point))
      }
      _ => ()
    }
  }
  let eps = tolerance.abs()
  let cell = if eps == 0 { 1.0 } else { eps }
  let grid : Map[(Int64, Int64), Array[Int32]] = Map([])
  fn key(p : Point2D) -> (Int64, Int64) {
    ((p.x / cell).floor().to_int64(), (p.y / cell).floor().to_int64())
  }
  for i, p in points {
    grid.get_or_init(key(p), () => []).push(i)
  }
  fn unmatched(i : Int32, p : Point2D) -> Bool {
    let (x, y) = key(p)
    for dx in [-1L, 0L, 1L] {
      for dy in [-1L, 0L, 1L] {
        if grid.get((x + dx, y + dy)) is Some(indices) {
          for j in indices {
            if i != j && p.distance(points[j]) <= eps {
              return false
            }
          }
        }
      }
    }
    true
  }
  let open : Array[Point2D] = []
  for i, p in points {
    if unmatched(i, p) {
      open.push(p)
    }
  }
  open
}
