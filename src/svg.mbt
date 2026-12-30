///|
fn xml_escape(text : String) -> String {
  let out = StringBuilder()
  for ch in text {
    match ch {
      '&' => out.write_string("&amp;")
      '<' => out.write_string("&lt;")
      '>' => out.write_string("&gt;")
      '"' => out.write_string("&quot;")
      '\'' => out.write_string("&apos;")
      _ =>
        if ch >= ' ' || ch == '\t' || ch == '\n' || ch == '\r' {
          out.write_char(ch)
        }
    }
  }
  out.to_string()
}

///|
fn svg_arc(out : StringBuilder, span : CircularSpan, end : Point2D) -> Unit {
  let large = if span.sweep.abs() > @math.PI { 1 } else { 0 }
  let sweep = if span.sweep > 0 { 1 } else { 0 }
  let r = span.radius
  out.write_string(" A \{r} \{r} 0 \{large} \{sweep} \{end.x} \{end.y}")
}

///|
fn svg_entity(out : StringBuilder, item : PlacedEntity) -> Unit {
  let m = item.transform
  let matrix = "matrix(\{m.a} \{m.b} \{m.c} \{m.d} \{m.tx} \{m.ty})"
  let attrs = "transform=\"\{matrix}\" vector-effect=\"non-scaling-stroke\""
  match item.entity {
    Line(start~, end~, ..) =>
      out.write_string(
        "<line \{attrs} x1=\"\{start.x}\" y1=\"\{start.y}\" x2=\"\{end.x}\" y2=\"\{end.y}\"/>",
      )
    Circle(center~, radius~, ..) =>
      out.write_string(
        "<circle \{attrs} cx=\"\{center.x}\" cy=\"\{center.y}\" r=\"\{radius}\"/>",
      )
    Arc(center~, radius~, start_angle~, end_angle~, ..) => {
      let arc = arc_span(center, radius, start_angle, end_angle)
      let p = arc.at(arc.start)
      out.write_string("<path \{attrs} d=\"M \{p.x} \{p.y}")
      if arc.sweep == @math.PI * 2 {
        let half = { ..arc, sweep: @math.PI, }
        svg_arc(out, half, arc.at(arc.start + @math.PI))
        svg_arc(out, half, p)
      } else {
        svg_arc(out, arc, arc.at(arc.start + arc.sweep))
      }
      out.write_string("\"/>")
    }
    LwPolyline(vertices~, closed~, ..) => {
      if vertices.is_empty() {
        return
      }
      let p = vertices[0].point
      out.write_string("<path \{attrs} d=\"M \{p.x} \{p.y}")
      poly_edges(vertices, closed, (_, b, arc) => {
        match arc {
          Some(span) => svg_arc(out, span, b)
          None => out.write_string(" L \{b.x} \{b.y}")
        }
      })
      if closed {
        out.write_string(" Z")
      }
      out.write_string("\"/>")
    }
    Text(position~, content~, height~, rotation~, ..) => {
      let t = "\{matrix} translate(\{position.x} \{position.y}) rotate(\{rotation}) scale(1 -1)"
      out.write_string(
        "<text transform=\"\{t}\" font-family=\"monospace\" font-size=\"\{height}\" xml:space=\"preserve\" fill=\"currentColor\" stroke=\"none\">\{xml_escape(content)}</text>",
      )
    }
    Insert(..) => ()
  }
  out.write_char('\n')
}

///|
/// Export visible leaves in first-seen layer order. Y reflection maps the
/// top of the world bounds to the top of the SVG viewport.
pub fn DxfDocument::to_svg(self : DxfDocument) -> String raise DxfError {
  let items = self.expand().filter(item => item.visible)
  let view = match measure(items).bounds {
    None => "0 0 1 1"
    Some(box) => {
      let w = box.max.x - box.min.x
      let h = box.max.y - box.min.y
      let span = w.max(h)
      let pad = if span == 0 { 0.5 } else { span * 0.03 }
      "\{box.min.x - pad} \{-box.max.y - pad} \{w + pad * 2} \{h + pad * 2}"
    }
  }
  let layers : Map[String, Array[PlacedEntity]] = Map([])
  for item in items {
    layers.get_or_init(item.layer, () => []).push(item)
  }
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"\{view}\">\n",
  )
  out.write_string(
    "<g transform=\"scale(1 -1)\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.25\" stroke-linejoin=\"round\">\n",
  )
  for name, group in layers {
    out.write_string("<g data-layer=\"\{xml_escape(name)}\">\n")
    for item in group {
      svg_entity(out, item)
    }
    out.write_string("</g>\n")
  }
  out.write_string("</g>\n</svg>\n")
  out.to_string()
}
