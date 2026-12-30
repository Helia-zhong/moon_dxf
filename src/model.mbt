///|
#derive(Eq)
pub(all) struct Point2D {
  x : Double
  y : Double
}

///|
pub fn Point2D::new(x : Double, y : Double) -> Point2D {
  { x, y, }
}

///|
/// Raw INSUNITS code; None means the variable was absent, not unitless (0).
#derive(Eq)
pub(all) struct DxfHeader {
  insunits : Int32?
  extmin : Point2D?
  extmax : Point2D?
}

///|
#derive(Eq)
pub(all) struct DxfLayer {
  name : String
  color_index : Int32
  is_on : Bool
}

///|
/// Bulge belongs to the outgoing edge, including the last-to-first edge.
#derive(Eq)
pub(all) struct Vertex {
  point : Point2D
  bulge : Double
}

///|
/// Angles are in degrees, counterclockwise about +Z.
#derive(Eq)
pub(all) enum DxfEntity {
  Line(layer~ : String, start~ : Point2D, end~ : Point2D)
  Circle(layer~ : String, center~ : Point2D, radius~ : Double)
  Arc(
    layer~ : String,
    center~ : Point2D,
    radius~ : Double,
    start_angle~ : Double,
    end_angle~ : Double,
  )
  LwPolyline(layer~ : String, vertices~ : Array[Vertex], closed~ : Bool)
  Text(
    layer~ : String,
    position~ : Point2D,
    content~ : String,
    height~ : Double,
    rotation~ : Double,
  )
  Insert(
    layer~ : String,
    name~ : String,
    position~ : Point2D,
    scale~ : Point2D,
    rotation~ : Double,
  )
}

///|
pub fn DxfEntity::layer(self : DxfEntity) -> String {
  match self {
    Line(layer~, ..)
    | Circle(layer~, ..)
    | Arc(layer~, ..)
    | LwPolyline(layer~, ..)
    | Text(layer~, ..)
    | Insert(layer~, ..) => layer
  }
}

///|
#derive(Eq)
pub(all) struct DxfBlock {
  name : String
  base : Point2D
  entities : Array[DxfEntity]
}

///|
#derive(Eq)
pub(all) struct DxfDocument {
  header : DxfHeader
  layers : Array[DxfLayer]
  blocks : Array[DxfBlock]
  entities : Array[DxfEntity]
}

///|
pub fn DxfDocument::new() -> DxfDocument {
  {
    header: { insunits: None, extmin: None, extmax: None, },
    layers: [],
    blocks: [],
    entities: [],
  }
}
