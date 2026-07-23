<!-- keywords: mulle-image, quirks, uiimage, uibitmapimage, uisvgimage, uianimatedgif, pitfalls, invariants -->
# quirks

## `UIImage`

- `UIImage` is a class cluster in this repo, not the concrete thing you usually keep coding against. Expect `UIBitmapImage` for `BMP`/`JPG`/`PNG` and `UISVGImage` for `SVG` (`src/UIImage.h`, `src/UIImage.m`).
- Unknown encoded data does not quietly fall back. Detection failure prints an error to `stderr` and returns `nil` (`src/UIImage.m`).
- Format detection (`UIImageDataEncodingFromCData`) is O(1) — it reads only the first few header bytes, typically under 512. It is not a full decode.
- Added detectors run in registration order. If you register a custom detector, make it specific enough that it does not steal another format by accident.
- `UIImage` retains the original file data (`_fileData`). Writing the same format back (e.g. PNG-to-PNG) can short-circuit re-encoding and return the original bytes. The library only re-encodes when the output format differs from `-fileEncoding`.

## `UIBitmapImage`

- Treat `UIBitmapImage` as immutable. `-copy` returns `self`, and `-bitmapImage` returns `self` (`src/UIBitmapImage.h`, `src/UIBitmapImage.m`).
- `allocator:NULL` means borrowed storage. `test/20-uibitmapimage/static.m` is the shape for stack/static bytes; the wrapped memory must outlive the image.
- `allocator:&mulle_default_allocator` means the image owns and frees the bytes. That is the no-leak test shape in `test/10-first/noleak.m`.
- `+imageWithBitmap:freeWhenDone:YES` requires the incoming bitmap to already carry an allocator; the initializer asserts otherwise (`src/UIBitmapImage.h`, `src/UIBitmapImage.m`).
- `-RGBABytes` can return `NULL`, and `-RGBACData` can be empty. Do not assume every bitmap is already RGBA bytes.
- `-isFullyTransparent` checks every pixel's alpha byte; it is a full scan, not a stored flag.
- `-isMultiSample` on `UIImage` always defaults to `NO`; override in subclasses that represent layered or multi-frame content.
- Built-in resize/reencode is intentionally generic, slow, and low quality on resize. Use it as a convenience path, not as a high-quality scaler (`src/UIBitmapImage.h`).
- Thread-safety is an explicit contract here, not an accident. `test/20-uibitmapimage/threadsafe.m` expects `[image mulleIsThreadSafe]` to print `YES`.

## Bitmap writers and `UIAnimatedGIF`

- All bitmap encoding/decoding uses the stb_image library family (stb_image for decode via mulle-bitmap, stb_image_write for encode bundled in `src/stb_image_write.h`). PNG output from stb_image_write is not size-optimised; it can be 20–50 % larger than a dedicated encoder would produce.
- PNG and BMP writing are bitmap-only and expect RGBA byte input. If the bitmap is in another encoding, the direct writer call can fail (`src/UIBitmapImage+PNGWriter.m`, `src/UIBitmapImage+BMPWriter.m`).
- PNG and BMP writers silently normalize flipped bitmaps by creating a flipped copy first. Do not add a second manual flip unless you really want to invert the image twice.
- GIF writing is more forgiving about source format because `-writeToAnimatedGIF:` first converts/scales to the writer's bitmap info (`src/UIBitmapImage+GIFWriter.m`).
- `UIAnimatedGIF` is a real open writer, not just a convenience function. Call `-close` when you are done so the EOF marker is written and file errors surface at the right time.
- The embedded GIF backend only supports RGBA8 input and ignores alpha; it is convenience-oriented and can produce large files (`src/UIBitmapImage+GIFWriter.h`, `src/UIBitmapImage+GIFWriter.m`).

## `UISVGImage`

- SVG parsing is destructive in the nanosvg backend, so the implementation copies and zero-terminates incoming SVG text before parsing (`src/UISVGImage.m`). Preserve that behavior if you touch loading.
- The public surface is small on purpose: `-size` plus the readonly `NSVGImage` handle (`src/UISVGImage.h`). Internal helpers like `-bounds` exist in the implementation but are not public API.
- There is no public SVG writer companion in this repo. If you have a generic `UIImage`, do not assume the bitmap writer categories are available after an SVG load.
