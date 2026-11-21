<!-- keywords: debugging, tracing, stderr, ownership, thread-safety, svg, gif -->
# mulle-image

No trace flag: verify stderr, errno, ownership, writer state, tests.

Use this bundle when you need to debug user code that loads, inspects, or writes images with MulleImage. This repo adds only a small verifier delta: there are no library-specific `MULLE_*TRACE` knobs or debug helper classes, but there are a few concrete stderr, `errno`, ownership, and writer-state signals worth using first.

## Understand first

```bash
mulle-sde howto show debug
mulle-sde code search "Can't figure out data format for image"
mulle-sde code search "mulleIsThreadSafe"
mulle-sde code search "animatedGIFWithUTF8String"
mulle-sde test run test/10-first/noleak.m
mulle-sde test run test/20-uibitmapimage/static.m
mulle-sde test run test/20-uibitmapimage/threadsafe.m
```

## Local references

- `asset/dox/api/toc/index.md`
- `README.md`
- `src/UIImage.h`
- `src/UIImage.m`
- `src/UIBitmapImage.h`
- `src/UIBitmapImage+PNGWriter.m`
- `src/UIBitmapImage+BMPWriter.m`
- `src/UIBitmapImage+GIFWriter.h`
- `src/UIBitmapImage+GIFWriter.m`
- `src/UISVGImage.h`
- `src/UISVGImage.m`
- `test/10-first/noleak.m`
- `test/20-uibitmapimage/static.m`
- `test/20-uibitmapimage/threadsafe.m`

## Main signals

| Symptom | Surface | Local signal |
| --- | --- | --- |
| `UIImage` load returns `nil` | `UIImage` detectors | Unknown data is noisy: `-initWithFileCData:...` prints `Can't figure out data format for image` to `stderr`. Detectors stop at the first match, so a custom detector added with `+addImageDataDetector:` can shadow another format. |
| Crash, leak, or use-after-free around bitmap bytes | `UIBitmapImage` ownership | `allocator:NULL` borrows storage, `allocator:&mulle_default_allocator` transfers ownership, and `freeWhenDone:YES` asserts if the incoming `CGBitmap` has no allocator. |
| Writer returns `NO` or output looks vertically inverted | `UIBitmapImage` writer categories | PNG and BMP auto-flip when `-isFlipped` is true, then require RGBA byte layout. GIF forces frames to the writer's `bitmapSize` and RGBA8 input before writing. |
| Animated GIF file is truncated or missing frames | `UIAnimatedGIF` | The writer is stateful; call `-close`. The bundled backend only accepts RGBA8 input and ignores alpha. |
| SVG parse or size looks wrong | `UISVGImage` | Empty SVG data returns `nil` with `errno = EINVAL`. `-size` logs to `stderr` only in `DEBUG` builds. The parser works on a copied, zero-terminated buffer because nanosvg mutates the input bytes. |
| Race suspicion | public image families | The public image classes are meant to be thread-safe; `test/20-uibitmapimage/threadsafe.m` checks this with `[image mulleIsThreadSafe]`. |

## Local workflow

- Start with return values and stderr. This library does not expose verifier-only categories, inspector objects, or image-specific trace environment variables.
- Reproduce ownership bugs with the repo's two minimal construction patterns: `test/10-first/noleak.m` for owned heap bytes and `test/20-uibitmapimage/static.m` for borrowed storage.
- If a failure begins from generic `UIImage`, identify the actual family first (`UIBitmapImage` vs `UISVGImage`) before debugging writer or bitmap code.
- For SVG-only investigations, rebuild the user program or a focused test with `mulle-sde craft -DDEBUG` or `mulle-sde test craft -DDEBUG` if you need the `UISVGImage -size` stderr trace; there is no richer SVG verifier API.
- When reporting a user-code bug here, include the concrete family, file encoding if known, ownership mode, whether the image was flipped, and whether the failure came from `PNG`, `BMP`, `GIF`, or SVG load.
