///|
fn Record::number_or(self : Record, code : Int32, fallback : Double) -> Double {
  match self.get(code) {
    Some(Real(n)) => n
    _ => fallback
  }
}

///|
/// Both ENTITIES and BLOCKS use the same record layout.
fn read_entity(record : Record) -> DxfEntity? raise DxfError {
  let layer = match record.get(8) {
    Some(Str(s)) => s
    _ => "0"
  }
  match record.kind {
    "INSERT" => {
      let scale = Point2D::new(record.number_or(41, 1), record.number_or(42, 1))
      guard scale.x != 0 && scale.y != 0 else {
        raise InvalidDxf(record.line, "INSERT: zero scale")
      }
      Some(
        Insert(
          layer~,
          name=record.text(2),
          position=record.point(10),
          scale~,
          rotation=record.number_or(50, 0),
        ),
      )
    }
    "LWPOLYLINE" => Some(read_polyline(record, layer))
    "LINE" => Some(Line(layer~, start=record.point(10), end=record.point(11)))
    "CIRCLE" | "ARC" => {
      let center = record.point(10)
      let radius = record.number(40)
      guard radius > 0 else {
        raise InvalidDxf(record.line, "\{record.kind}: radius must be positive")
      }
      if record.kind == "CIRCLE" {
        Some(Circle(layer~, center~, radius~))
      } else {
        Some(
          Arc(
            layer~,
            center~,
            radius~,
            start_angle=record.number(50),
            end_angle=record.number(51),
          ),
        )
      }
    }
    "TEXT" => {
      let height = record.number_or(40, 1)
      guard height > 0 else {
        raise InvalidDxf(record.line, "TEXT: height must be positive")
      }
      Some(
        Text(
          layer~,
          position=record.point(10),
          content=record.text(1),
          height~,
          rotation=record.number_or(50, 0),
        ),
      )
    }
    _ => None
  }
}
