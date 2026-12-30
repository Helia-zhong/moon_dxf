# moon_dxf

用纯 MoonBit 读取 ASCII DXF 工程图、计算二维几何量并输出 SVG。仅使用标准库，无第三方依赖。

Parse ASCII DXF drawings, measure 2D geometry and export SVG in pure MoonBit. No third-party dependencies.

## 快速开始 / Quick start

```sh
moon version
moon check
moon test
```

在使用方的 `moon.pkg` 导入本包。Import the package in your consumer's `moon.pkg`:

```moonbit
import {
  "Helia-zhong/moon_dxf",
}
```

下面是一条长度为 5 的直线。`parse` 接收解码后的文本，`to_svg` 返回完整的 SVG 字符串，文件读写由调用方负责。
The example uses a 3-4-5 line. Pass decoded text to `parse`; the caller handles file I/O.

```moonbit
test "README: a 3-4-5 line to SVG" {
  let source = "0\nSECTION\n2\nENTITIES\n0\nLINE\n8\nEdge\n10\n0\n20\n0\n11\n3\n21\n4\n0\nENDSEC\n0\nEOF\n"
  let doc = @moon_dxf.parse(source)
  let g = doc.geometry()
  assert_true(g.total_length == 5)
  assert_true(g.by_layer["Edge"].max == { x: 3, y: 4 })
  assert_true(doc.open_endpoints().length() == 2)
  assert_true(doc.to_svg().contains("data-layer=\"Edge\""))
}
```

## 接口 / API

| 入口 / Entry | 行为 / Behavior |
| --- | --- |
| `looks_like_dxf`, `Lexer::new`, `Lexer::from_lines` | 快速识别文件头；`next()` 逐对读取带行号的组码。Probe the header or stream typed pairs with line numbers. |
| `parse` | 读取 HEADER、TABLES/LAYER、BLOCKS、ENTITIES；保留 `LINE`, `CIRCLE`, `ARC`, `TEXT`, `LWPOLYLINE`, `INSERT`。Unknown records are skipped. |
| `doc.expand()` | 按绘制顺序展开块。`PlacedEntity` 保留局部图元、有效图层、可见性和世界矩阵。Use `item.transform.apply(p)` for world coordinates. |
| `doc.geometry()` | 全局 `bounds`、分层 `by_layer` 和 `total_length` 包括关闭图层。All layers are measured; empty drawings have no bounds. |
| `polyline_points(vertices, closed=true)` | 每段圆弧按最多 5° 离散，闭合时重复首点。Sample signed bulges, repeating the first point on closure. |
| `segments_intersect(a, b, c, d)` | 包含重叠、相切和退化线段，默认容差 `1e-9`。Inclusive segment intersection. |
| `doc.open_endpoints(tolerance=1.0e-7)` | 跨图层匹配直线、圆弧和开放多段线的端点。Only endpoint-to-endpoint joins count, not T-junctions on an edge interior. |
| `doc.to_svg()` | 仅导出可见图元，按图层分组，自动生成带 3% 边距的 `viewBox`。Uses native SVG arcs, flips Y and keeps text upright. |

## 样本与验证 / Fixtures and tests

| ASCII DXF | 图纸 / Drawing | 核验值 / Expected |
| --- | --- | --- |
| [plate.dxf](samples/plate.dxf) | 120 × 60 mm 安装板，两个孔和一个长圆槽 / slotted mounting plate | 长度 `420 + 30π` mm，0 个开放端点 |
| [assembly.dxf](samples/assembly.dxf) | 直轨、两个支架和关闭的辅助线 / rail with two bracket inserts | 展开 12 个图元，含辅助线总长 `320 + 36π`，SVG 输出 2 层 |

`moon test` 使用工具链内置的 `:embed` 从两份 DXF 生成测试输入，无需另装文件系统库。
The test suite embeds both DXF files directly and checks parsing, measurements and SVG output.

验证环境 / Verified: `moon 0.1.20261218`, `moonc 1.0.0-rc3`. `moon check --deny-warn` 通过；`moon test` **29 passed, 0 failed**.
本版本使用 `moon.mod` 和 `src/moon.pkg` 构建；同时保留要求的 JSON 元数据，工具链会提示忽略旧格式。
The two legacy manifest notices are expected. Modern manifests control the build.

## 范围与精度 / Scope and precision

- 仅处理 XY 平面的文本 DXF，要求 `ENDSEC` 和 `EOF`。不支持二进制 DXF、任意三维挤出方向或阵列插入。Planar ASCII input only; no binary, arbitrary 3D extrusion or array inserts.
- 坐标与长度保持原图单位，`insunits` 保留原始编号，不自动换算。Angles are counterclockwise in degrees. A missing header value is `None`.
- 圆弧与凸度按真实弧长计算；非等比缩放的椭圆弧用 Simpson 数值积分。TEXT 使用估算字框，长度计为零。Circular lengths are analytic; ellipse lengths and text extents are approximate.
- `InvalidDxf(line, message)` 给出从 1 开始的行号。展开时检查缺失块、循环引用、128 层嵌套和 100 万次图元访问上限。Expansion reports missing blocks, cycles and size limits.

## 许可 / License

[MIT](LICENSE)
