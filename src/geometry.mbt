///|
#derive(Eq)
pub(all) struct AABB {
  min : Point2D
  max : Point2D
}

///|
pub struct Geometry {
  bounds : AABB?
  by_layer : Map[String, AABB]
  total_length : Double
}

///|
fn include_point(box : AABB?, p : Point2D) -> AABB {
  match box {
    None => { min: p, max: p, }
    Some(b) =>
      {
        min: { x: b.min.x.min(p.x), y: b.min.y.min(p.y), },
        max: { x: b.max.x.max(p.x), y: b.max.y.max(p.y), },
      }
  }
}

///|
pub fn Point2D::distance(self : Point2D, other : Point2D) -> Double {
  @math.hypot(self.x - other.x, self.y - other.y)
}

///|
fn wrap(angle : Double) -> Double {
  let turn = @math.PI * 2
  angle - (angle / turn).floor() * turn
}

///|
fn arc_span(
  center : Point2D,
  radius : Double,
  start : Double,
  end : Double,
) -> CircularSpan {
  let angle = start * @math.PI / 180
  let sweep = wrap((end - start) * @math.PI / 180)
  {
    center,
    radius,
    start: angle,
    sweep: if sweep == 0 {
      @math.PI * 2
    } else {
      sweep
    },
  }
}

///|
/// Each world coordinate has form k + u cos(t) + v sin(t).
/// Its stationary angles are atan2(v,u) and that angle plus pi.
fn CircularSpan::extrema(
  self : CircularSpan,
  m : Affine2D,
  add : (Point2D) -> Unit,
) -> Unit {
  add(self.at(self.start))
  add(self.at(self.start + self.sweep))
  for angle in [@math.atan2(m.c, m.a), @math.atan2(m.d, m.b)] {
    for t in [angle, angle + @math.PI] {
      let delta = if self.sweep < 0 { self.start - t } else { t - self.start }
      if wrap(delta) <= self.sweep.abs() {
        add(self.at(t))
      }
    }
  }
}

///|
/// Circular lengths are exact. For affine ellipses integrate the speed
/// with composite Simpson quadrature, independent of display tessellation.
fn CircularSpan::length(self : CircularSpan, m : Affine2D) -> Double {
  let sx = @math.hypot(m.a, m.b)
  let sy = @math.hypot(m.c, m.d)
  if (sx - sy).abs() <= sx * 1.0e-13 &&
    (m.a * m.c + m.b * m.d).abs() <= sx * sy * 1.0e-13 {
    return self.radius * sx * self.sweep.abs()
  }
  let step = self.sweep / 512
  let mut sum = 0.0
  for i in 0..<=512 {
    let t = self.start + step * i.to_double()
    let s = @math.sin(t)
    let c = @math.cos(t)
    let weight = if i == 0 || i == 512 {
      1.0
    } else if i % 2 == 0 {
      2.0
    } else {
      4.0
    }
    sum += weight * @math.hypot(m.c * c - m.a * s, m.d * c - m.b * s)
  }
  self.radius * step.abs() * sum / 3
}

///|
fn measure(items : Array[PlacedEntity]) -> Geometry {
  let mut bounds : AABB? = None
  let by_layer : Map[String, AABB] = Map([])
  let mut total_length = 0.0
  for item in items {
    let m = item.transform
    let mut box = by_layer.get(item.layer)
    fn add(point : Point2D) -> Unit {
      let p = m.apply(point)
      box = Some(include_point(box, p))
      bounds = Some(include_point(bounds, p))
    }
    fn curve(span : CircularSpan) -> Unit {
      span.extrema(m, add)
      total_length += span.length(m)
    }
    fn segment(a : Point2D, b : Point2D) -> Unit {
      add(a)
      add(b)
      total_length += m.apply(a).distance(m.apply(b))
    }
    match item.entity {
      Line(start~, end~, ..) => segment(start, end)
      Circle(center~, radius~, ..) => curve(arc_span(center, radius, 0, 360))
      Arc(center~, radius~, start_angle~, end_angle~, ..) =>
        curve(arc_span(center, radius, start_angle, end_angle))
      LwPolyline(vertices~, closed~, ..) => {
        if vertices.length() == 1 {
          add(vertices[0].point)
        }
        poly_edges(vertices, closed, (a, b, arc) => {
          match arc {
            Some(span) => {
              add(a)
              add(b)
              curve(span)
            }
            None => segment(a, b)
          }
        })
      }
      Text(position~, content~, height~, rotation~, ..) => {
        let text = Affine2D::placement(
          { x: 0, y: 0, },
          position,
          { x: 1, y: 1, },
          rotation,
        )
        let width = content.char_length().to_double() * height * 0.6
        for x in [0.0, width] {
          for y in [height * -0.25, height] {
            add(text.apply({ x, y, }))
          }
        }
      }
      Insert(..) => () // expand() returns leaf entities only.
    }
    if box is Some(b) {
      by_layer[item.layer] = b
    }
  }
  { bounds, by_layer, total_length, }
}

///|
/// Measure all layers, including switched-off ones. TEXT contributes only estimated bounds.
pub fn DxfDocument::geometry(self : DxfDocument) -> Geometry raise DxfError {
  measure(self.expand())
}
