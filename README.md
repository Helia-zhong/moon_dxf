# moon_dxf

纯 MoonBit 的 ASCII DXF 工程图解析与二维几何库，仅使用标准库。

An ASCII DXF and 2D geometry library in pure MoonBit, using only the standard library.

## 快速开始 / Quick start

```sh
moon check
moon test
```

`@moon_dxf.looks_like_dxf(source)` 快速识别文本图纸的 `SECTION` 文件头，
不检查整份文档。This probe recognizes a text DXF section header without validating the full document.

## 许可 / License

[MIT](LICENSE)
