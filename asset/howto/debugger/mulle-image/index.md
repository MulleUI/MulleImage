<!-- keywords: debugger, mulle-image, uiimage, uibitmapimage, uisvgimage, uianimatedgif, png, bmp, gif, svg -->
# mulle-image

Bad format, ownership bug, or corrupt writer? Split by image family.

Use this bundle when a failing test, crash, or wrong file output touches MulleImage's public image families. The local debug split is `UIImage` format detection/class-cluster dispatch, `UIBitmapImage` ownership and encoding, bitmap writers (`PNG`, `BMP`, `GIF`, `UIAnimatedGIF`), `UISVGImage` parsing, and `MulleObjCDeps` loader wiring.

## Understand first

```bash
mulle-sde code search "Can't figure out data format for image"
mulle-sde code search "imageWithBytes"
mulle-sde code search "writeToAnimatedGIF"
mulle-sde code search "nsvgParse"
mulle-sde code search "MulleObjCDeps( MulleImage)"
mulle-sde test run test/10-first/noleak.m
mulle-sde test run test/20-uibitmapimage/threadsafe.m
```

## Local references

- `asset/dox/api/toc/index.md`
- `README.md`
- `src/MulleImage.h`
- `src/MulleObjCDeps+MulleImage.h`
- `src/MulleObjCDeps+MulleImage.m`
- `src/UIImage.h`
- `src/UIImage.m`
- `src/UIBitmapImage.h`
- `src/UIBitmapImage.m`
- `src/UIBitmapImage+PNGWriter.m`
- `src/UIBitmapImage+BMPWriter.m`
- `src/UIBitmapImage+GIFWriter.h`
- `src/UIBitmapImage+GIFWriter.m`
- `src/UISVGImage.h`
- `src/UISVGImage.m`
- `demo.moved.to.mulleuigraphicsimage/src/main-mulle-cgbitmap-c-string.m`
- `test/10-first/noleak.m`
- `test/20-uibitmapimage/static.m`
- `test/20-uibitmapimage/threadsafe.m`

## Main surfaces

| Symptom | Surface | Local rule |
| --- | --- | --- |
| Load returns `nil` before any image work | `UIImage` | `UIImageDataEncodingFromCData` walks detectors in registration order and prints `Can't figure out data format for image` for unknown data. |
| Crash, leak, or ownership mismatch around pixels | `UIBitmapImage` | Construction mode matters: `allocator:NULL` borrows, `allocator:&mulle_default_allocator` owns, `freeWhenDone:YES` asserts that the incoming bitmap already has an allocator. |
| PNG/BMP export fails or output is upside down | `UIBitmapImage` writers | PNG/BMP silently re-flip first, then require RGBA byte encoding. |
| GIF frame size or format looks wrong | `UIAnimatedGIF` + `UIBitmapImage(GIFWriter)` | GIF writing always coerces each frame through `bitmapImageForBitmapInfo:allocator:` to the writer's size and `RGBABytes` layout. |
| SVG load fails or size looks odd | `UISVGImage` | SVG parsing copies and zero-terminates the bytes before calling nanosvg; debug the parse path before chasing bitmap code. |
| Startup/load-order issue in a dependent library | `MulleObjCDeps` | The dependency category is intentionally public so downstream loaders can pick up `objc-deps.inc`. |

## Local workflow

- Start from the closest existing test: `test/10-first/noleak.m` for owned bytes, `test/20-uibitmapimage/static.m` for borrowed bytes, `test/20-uibitmapimage/threadsafe.m` for the thread-safe contract.
- If the failure starts from a generic `UIImage`, confirm which family you actually got. The demo in `demo.moved.to.mulleuigraphicsimage/src/main-mulle-cgbitmap-c-string.m` shows the normal pattern: load through `UIImage`, then cast to `UIBitmapImage` only after checking.
- For bitmap failures, inspect allocator ownership, `bitmapInfo.encoding`, and `isFlipped` before changing writer code. Most write failures are encoding/orientation mismatches, not file I/O bugs.
- For SVG failures, stop at `UISVGImage` first. A bad parse never reaches the bitmap-only writer categories.
- For loader/startup issues, inspect `src/MulleObjCDeps+MulleImage.h` and `src/MulleObjCDeps+MulleImage.m` before touching unrelated image code.

## Verify and report

- Re-run the narrowest failing test with `mulle-sde test run ...` before widening the search.
- When you report a bug here, include the concrete family (`UIImage`, `UIBitmapImage`, `UISVGImage`, `UIAnimatedGIF`), the encoding if known, the ownership mode (`NULL` allocator vs real allocator vs `freeWhenDone:`), and the exact stderr text if detection or parsing failed.
