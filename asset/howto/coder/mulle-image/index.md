<!-- keywords: mulle-image, uiimage, uibitmapimage, uisvgimage, uianimatedgif, bitmap, svg, png, bmp, gif -->
# mulle-image

Use this bundle when you touch the repository's public image APIs. The local coding surface is split between the `UIImage` class-cluster entry point, immutable `UIBitmapImage` bitmap work, `UISVGImage` vector loading, and bitmap-only writer APIs (`PNG`, `BMP`, `GIF`, `UIAnimatedGIF`).

## Understand first

```bash
mulle-sde howto show --keyword styleguide --keyword objc
mulle-sde code search "imageWithContentsOfFileUTF8String"
mulle-sde code search "imageWithBytes"
mulle-sde code search "UIAnimatedGIF"
mulle-sde code search "UISVGImage"
```

## Local references

- `asset/dox/TOC.md`
- `src/MulleImage.h`
- `src/MulleObjCDeps+MulleImage.h`
- `src/UIImage.h`
- `src/UIBitmapImage.h`
- `src/UIBitmapImage+PNGWriter.h`
- `src/UIBitmapImage+BMPWriter.h`
- `src/UIBitmapImage+GIFWriter.h`
- `src/UISVGImage.h`
- `demo.moved.to.mulleuigraphicsimage/src/main-mulle-cgbitmap-c-string.m`
- `test/10-first/noleak.m`
- `test/20-uibitmapimage/static.m`
- `test/20-uibitmapimage/threadsafe.m`

## Main surfaces

| Scenario | API | Local rule |
| --- | --- | --- |
| Load encoded image data or files | `UIImage` | It detects `BMP`, `JPG`, `PNG`, and `SVG`, then returns `UIBitmapImage` or `UISVGImage`. |
| Wrap or transform pixels | `UIBitmapImage` | Treat it as immutable; flipping, resizing, and reencoding all produce another image. |
| Write bitmap files | `UIBitmapImage(PNGWriter/BMPWriter/GIFWriter)` | Writers live on `UIBitmapImage`, not on generic `UIImage`. |
| Stream an animation | `UIAnimatedGIF` | Frames are coerced to the writer's size and RGBA byte layout; close explicitly. |
| Keep SVG as vector | `UISVGImage` | Public API here is load + inspect, not SVG export. |

## Local workflow

- Include `<MulleImage/MulleImage.h>` for normal use. The umbrella export already pulls in `UIImage`, `UIBitmapImage`, `UISVGImage`, and the bitmap writer categories.
- Start with `UIImage` when the source is an encoded file or `struct mulle_data`. The demo in `demo.moved.to.mulleuigraphicsimage/src/main-mulle-cgbitmap-c-string.m` loads this way, then casts only after checking it got a bitmap.
- Build pixels with `struct CGBitmapInfo` first, then pick an explicit ownership mode when creating `UIBitmapImage`: borrowed bytes with `allocator:NULL`, owned heap bytes with `allocator:&mulle_default_allocator`, or a `struct CGBitmap` plus `freeWhenDone:`.
- If you touch exported dependency wiring, keep `src/MulleObjCDeps+MulleImage.h` public. It exists so dependent libraries can declare MulleObjC loader dependencies correctly.
