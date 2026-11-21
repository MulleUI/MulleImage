<!-- keywords: mulle-image, uiimage, uibitmapimage, uisvgimage, uianimatedgif, bitmap, svg, png, bmp, gif -->
# mulle-image

UIImage entry point, immutable bitmaps, SVG vectors, and four writers.

Use this bundle when you touch the repository's public image APIs. The local coding surface is split between the `UIImage` class-cluster entry point, immutable `UIBitmapImage` bitmap work, `UISVGImage` vector loading, and bitmap-only writer APIs (`PNG`, `BMP`, `GIF`, `UIAnimatedGIF`).

## Understand first

```bash
mulle-sde howto show --keyword styleguide --keyword objc
mulle-sde api cat UIImage
mulle-sde api cat UIBitmapImage
mulle-sde api cat UIBitmapImage PNGWriter
mulle-sde api cat UIBitmapImage GIFWriter
mulle-sde api cat UISVGImage
mulle-sde api cat UIAnimatedGIF
mulle-sde code search "imageWithContentsOfFileUTF8String"
mulle-sde code search "imageWithBytes"
mulle-sde code search "UIAnimatedGIF"
mulle-sde code search "UISVGImage"
mulle-sde code search "UIImageDataEncodingFromCData"
```

## Local references

- `asset/dox/api/toc/index.md`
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
| Detect format from raw bytes | `UIImageDataEncodingFromCData` | O(1) — reads the first few header bytes only; returns `UIImageDataEncodingUnknown` (0) for unrecognised data. |
| Register a custom format detector | `+[UIImage addImageDataDetector:]` | Detectors run in registration order; be narrow enough not to steal another format. |
| Wrap or transform pixels | `UIBitmapImage` | Treat it as immutable; flipping, resizing, and reencoding all produce another image. |
| Write bitmap files | `UIBitmapImage(PNGWriter/BMPWriter/GIFWriter)` | Writers live on `UIBitmapImage`, not on generic `UIImage`. |
| Stream an animation | `UIAnimatedGIF` | Frames are coerced to the writer's size and RGBA byte layout; close explicitly. |
| Keep SVG as vector | `UISVGImage` | Public API here is load + inspect, not SVG export. |

## Local workflow

- Include `<MulleImage/MulleImage.h>` for normal use. The umbrella export already pulls in `UIImage`, `UIBitmapImage`, `UISVGImage`, and the bitmap writer categories.
- Start with `UIImage` when the source is an encoded file or `struct mulle_data`. The demo in `demo.moved.to.mulleuigraphicsimage/src/main-mulle-cgbitmap-c-string.m` loads this way, then casts only after checking it got a bitmap.
- Build pixels with `struct CGBitmapInfo` first, then pick an explicit ownership mode when creating `UIBitmapImage`: borrowed bytes with `allocator:NULL`, owned heap bytes with `allocator:&mulle_default_allocator`, a `struct CGBitmap` plus `freeWhenDone:`, or the `sharingObject:` pattern to tie bitmap lifetime to another object.
- Use `UIImageDataEncodingFromCData` or `-fileEncoding` when you need to inspect the detected format before deciding what to do with the image.
- If you touch exported dependency wiring, keep `src/MulleObjCDeps+MulleImage.h` public. It exists so dependent libraries can declare MulleObjC loader dependencies correctly.
