<!-- keywords: debugger, mulle-image, quirks, uiimage, uibitmapimage, uisvgimage, uianimatedgif, pitfalls -->
# quirks

## `UIImage`

- `UIImage` is a class cluster here. The concrete bug usually lives in `UIBitmapImage` or `UISVGImage`, not in the handle you started with (`src/UIImage.h`, `src/UIImage.m`).
- `UIImageDataEncodingFromCData` stops at the first detector that claims the bytes. Custom detectors can shadow another format if they are too loose (`src/UIImage.m`).
- Unknown data is noisy, not silent: init prints `Can't figure out data format for image` to `stderr` and returns `nil` (`src/UIImage.m`).

## `UIBitmapImage`

- Immutability is part of the design: `-copy`, `-bitmapImage`, and same-size `-resizedBitmapImage:` can hand back `self` (`src/UIBitmapImage.h`, `src/UIBitmapImage.m`). Do not debug by assuming every transform created a fresh object.
- `allocator:NULL` is borrowed storage and must outlive the image (`test/20-uibitmapimage/static.m`).
- `allocator:&mulle_default_allocator` transfers ownership to the image (`test/10-first/noleak.m`).
- `+imageWithBitmap:freeWhenDone:YES` asserts if the incoming bitmap has no allocator (`src/UIBitmapImage.h`, `src/UIBitmapImage.m`).
- `-RGBABytes` returns `NULL` and `-RGBACData` returns empty unless the bitmap is already `CGBitmapEncodingRGBABytes` (`src/UIBitmapImage.m`).
- Thread safety is an explicit contract; `test/20-uibitmapimage/threadsafe.m` expects `YES`.

## Bitmap writers and `UIAnimatedGIF`

- PNG and BMP writers reject non-RGBA input instead of auto-converting it (`src/UIBitmapImage+PNGWriter.m`, `src/UIBitmapImage+BMPWriter.m`).
- PNG and BMP writers do auto-flip a flipped bitmap first, so manual pre-flipping can hide the original issue or double-invert output.
- `UIAnimatedGIF` is stateful. `-close` writes the EOF marker and clears the writer state; if you skip it, failures surface late and output may be truncated (`src/UIBitmapImage+GIFWriter.m`).
- GIF input is always forced to the writer's `bitmapSize` and RGBA8 layout before writing (`src/UIBitmapImage+GIFWriter.m`).
- The bundled GIF backend only supports RGBA8 input and ignores alpha, so visual mismatches can be format limits instead of conversion bugs (`src/UIBitmapImage+GIFWriter.h`, `src/UIBitmapImage+GIFWriter.m`).

## `UISVGImage`

- Empty SVG data returns `nil` with `errno = EINVAL` before parsing even starts (`src/UISVGImage.m`).
- The loader copies and zero-terminates the source bytes because nanosvg parsing is destructive (`src/UISVGImage.h`, `src/UISVGImage.m`).
- The public surface is intentionally small: `-size` and the readonly `NSVGImage` handle. Internal helpers like `-bounds` are implementation detail, not a supported debug API (`src/UISVGImage.h`, `src/UISVGImage.m`).

## `MulleObjCDeps`

- Keep `src/MulleObjCDeps+MulleImage.h` public. Downstream libraries use it so their loader can pull in this library's dependencies (`src/MulleObjCDeps+MulleImage.h`, `src/MulleObjCDeps+MulleImage.m`).
