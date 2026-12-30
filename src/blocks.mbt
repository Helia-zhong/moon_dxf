///|
fn read_blocks(lexer : Lexer, blocks : Array[DxfBlock]) -> Unit raise DxfError {
  let mut current : DxfBlock? = None
  lexer.records("BLOCKS", record => {
    match record.kind {
      "BLOCK" => {
        guard current is None else {
          raise InvalidDxf(record.line, "missing ENDBLK")
        }
        let name = record.text(2)
        let base = Point2D::new(
          record.number_or(10, 0),
          record.number_or(20, 0),
        )
        current = Some({ name, base, entities: [], })
      }
      "ENDBLK" => {
        guard current is Some(block) else {
          raise InvalidDxf(record.line, "unexpected ENDBLK")
        }
        blocks.push(block)
        current = None
      }
      _ =>
        if current is Some(block) && read_entity(record) is Some(entity) {
          block.entities.push(entity)
        }
    }
  })
  if current is Some(block) {
    raise InvalidDxf(lexer.line, "missing ENDBLK for \{block.name}")
  }
}

///|
/// Column-vector affine transform with rows (a,c,tx) and (b,d,ty).
#derive(Eq)
pub(all) struct Affine2D {
  a : Double
  b : Double
  c : Double
  d : Double
  tx : Double
  ty : Double
}

///|
pub fn Affine2D::apply(self : Affine2D, p : Point2D) -> Point2D {
  {
    x: self.a * p.x + self.c * p.y + self.tx,
    y: self.b * p.x + self.d * p.y + self.ty,
  }
}

///|
/// Apply child first, then self.
pub fn Affine2D::compose(self : Affine2D, child : Affine2D) -> Affine2D {
  let origin = self.apply({ x: child.tx, y: child.ty, })
  {
    a: self.a * child.a + self.c * child.b,
    b: self.b * child.a + self.d * child.b,
    c: self.a * child.c + self.c * child.d,
    d: self.b * child.c + self.d * child.d,
    tx: origin.x,
    ty: origin.y,
  }
}

///|
/// Translate the block base to zero before scaling and rotating.
pub fn Affine2D::placement(
  base : Point2D,
  position : Point2D,
  scale : Point2D,
  rotation : Double,
) -> Affine2D {
  let angle = rotation * @math.PI / 180
  let cos = @math.cos(angle)
  let sin = @math.sin(angle)
  let a = cos * scale.x
  let b = sin * scale.x
  let c = -sin * scale.y
  let d = cos * scale.y
  {
    a,
    b,
    c,
    d,
    tx: position.x - a * base.x - c * base.y,
    ty: position.y - b * base.x - d * base.y,
  }
}

///|
/// Keeping the local entity and world matrix preserves nonuniformly scaled arcs.
pub struct PlacedEntity {
  entity : DxfEntity
  layer : String
  transform : Affine2D
  visible : Bool
}

///|
/// Resolve nested references in drawing order, including layer 0 inheritance.
pub fn DxfDocument::expand(
  self : DxfDocument,
) -> Array[PlacedEntity] raise DxfError {
  let blocks : Map[String, DxfBlock] = Map([])
  for block in self.blocks {
    blocks[block.name.to_upper()] = block
  }
  let off : Map[String, Bool] = Map([])
  for layer in self.layers {
    if !layer.is_on {
      off[layer.name.to_upper()] = true
    }
  }
  let path : Array[String] = []
  let out : Array[PlacedEntity] = []
  let mut visited = 0
  fn walk(
    entities : Array[DxfEntity],
    parent : Affine2D,
    inherited : String,
    enabled : Bool,
  ) -> Unit raise DxfError {
    for entity in entities {
      visited += 1
      if visited > 1000000 {
        raise ExpansionLimit("more than 1000000 entity visits")
      }
      let layer = if entity.layer() == "0" { inherited } else { entity.layer() }
      let visible = enabled && !off.contains(layer.to_upper())
      match entity {
        Insert(name~, position~, scale~, rotation~, ..) => {
          let key = name.to_upper()
          guard blocks.get(key) is Some(block) else { raise MissingBlock(name) }
          if path.contains(key) {
            raise RecursiveBlock(name)
          }
          if path.length() >= 128 {
            raise ExpansionLimit("more than 128 nested blocks")
          }
          let placement = Affine2D::placement(
            block.base,
            position,
            scale,
            rotation,
          )
          path.push(key)
          walk(block.entities, parent.compose(placement), layer, visible)
          ignore(path.pop())
        }
        _ => out.push({ entity, layer, transform: parent, visible, })
      }
    }
  }
  walk(self.entities, { a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0, }, "0", true)
  out
}
