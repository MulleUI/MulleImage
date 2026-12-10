# MulleImage Library Documentation for AI
<!-- Keywords: image, bitmap, svg, png, gif, threadsafe, mulle-objc -->

## 1. Introduction & Purpose

MulleImage is the image library of [MulleUI](https://github.com/MulleUI), a
collection of UIKit-shaped Objective-C libraries for mulle-objc. It defines
`UIImage`, the class-cluster entry point for images, plus the concrete
`UIBitmapImage` (pixels) and `UISVGImage` (vector) subclasses.

It solves the "load a file, inspect it, maybe convert and write it again"
problem without pulling in a windowing system or OpenGL:

- Loads encoded image data from a file path or from a `struct mulle_data`.
- Detects PNG, JPG, BMP and SVG from the data itself (no filename suffix).
- Decodes bitmaps into `struct CGBitmap` from `mulle-gfx`.
- Parses SVG with the bundled `nanosvg` sources.
- Writes bitmaps as PNG, BMP or GIF, including animated GIF streams.
- Is explicitly thread-safe (`MulleObjCThreadSafe`) for the image classes.

`UIImage` is the normal entry point. `UIBitmapImage` is the class that can
transform pixels and write files; `UISVGImage` is read-only vector data.

## 2. Key Concepts & Design Philosophy

- **Class cluster.** `UIImage` is declared as
  `< MulleObjCThreadSafe, MulleObjCClassCluster >`. Its factory methods detect
  the encoding and return a `UIBitmapImage` for BMP/JPG/PNG or a `UISVGImage`
  for SVG. Unknown data prints an error to `stderr` and returns `nil`; there is
  no silent fallback.
- **Encoding as a 3-character code.** `UIImageDataEncoding` values are
  multichar constants (`'PNG'`, `'JPG'`, `'BMP'`). Vector encodings additionally
  have `UIImageDataEncodingVector` (`0x80`) set, so a single bit distinguishes
  raster from vector formats.
- **Pluggable detection.** Detectors are registered once in `+load` (PNG, SVG,
  JPG, BMP) and can be extended with `+addImageDataDetector:`. Detectors run in
  registration order until one returns a non-unknown encoding.
- **Immutability.** `UIBitmapImage` is immutable by contract: `-copy` and
  `-bitmapImage` return `self`, while flipping, resizing and re-encoding return
  new image objects. This makes sharing across threads and graphics contexts
  safe.
- **Explicit memory ownership.** Every pixel pointer comes with one of three
  ownership modes: borrowed (`allocator:NULL`), owned (freed through the given
  `struct mulle_allocator`), or shared (tied to a retained `sharingObject` at
  the `UIImage` level).
- **Original file data is retained.** `UIImage` keeps the encoded file data
  (`_fileData`) and allocator so subclasses can keep using the source buffer;
  `-fileEncoding` reports what was detected.
- **`CGBitmap` is the pixel currency.** Bitmap storage, size, encoding,
  channel order and line layout all come from `struct CGBitmap` /
  `struct CGBitmapInfo` in `mulle-gfx`. `CGPixelSize` is used for pixel
  dimensions, `CGSize` for the generic `-size` accessor.
- **Writers are bitmap-only categories.** PNG, BMP and GIF writing are
  categories on `UIBitmapImage`, not methods on `UIImage`, so an SVG image
  cannot be written without rasterizing it elsewhere first.

## 3. Core API & Data Structures

All declarations below are copied from the public headers. `mulle-gfx` types
(`struct CGBitmap`, `struct CGBitmapInfo`, `CGSize`, `CGPixelSize`,
`mulle_relativetime_t`) are referenced but not defined by this project.

### 3.1. `MulleImage.h` — Umbrella Header

```c
#define MULLE_IMAGE_VERSION  ((0UL << 20) | (1 << 8) | 0)
```

`MulleImage.h` is the header to include (`<MulleImage/MulleImage.h>`). Through
the generated `_MulleImage-export.h` it pulls in `MulleObjCDeps+MulleImage.h`,
`UIBitmapImage.h`, all three writer categories, `UIImage.h` and `UISVGImage.h`.

### 3.2. `UIImage.h` — Base Class Cluster

#### `UIImageDataEncoding`

```c
#define UIImageDataEncodingVector  0x80

typedef NS_ENUM( NSUInteger, UIImageDataEncoding)
{
   UIImageDataEncodingUnknown = 0,
   UIImageDataEncodingRGBA    = ui_bitmap_encoding3( 'R', 'G', 'B'),    // unwrapped and uncompressed
   UIImageDataEncodingPNG     = ui_bitmap_encoding3( 'P', 'N', 'G'),
   UIImageDataEncodingJPG     = ui_bitmap_encoding3( 'J', 'P', 'G'),
   UIImageDataEncodingBMP     = ui_bitmap_encoding3( 'B', 'M', 'P'),

   UIImageDataEncodingSVG     = ui_vector_encoding3( 'S', 'V', 'G')
};
```

- `UIImageDataEncodingRGBA` is raw, uncompressed pixel data; no built-in
  detector or class mapping exists for it, so it is useful as a label rather
  than as a loadable file format.
- The helper macros `ui_bitmap_encoding3( a, b, c)` and
  `ui_vector_encoding3( a, b, c)` build the codes; `mulle_multichar_constant2/3/4`
  are their building blocks.

#### Encoding predicates and detector type

```c
static inline int   UIImageDataEncodingIsBitmapFormat( UIImageDataEncoding encoding);
static inline int   UIImageDataEncodingIsVectorFormat( UIImageDataEncoding encoding);

typedef UIImageDataEncoding   UIImageDataDetector( struct mulle_data data);
```

- `UIImageDataEncodingIsBitmapFormat` is true when the vector bit is clear.
- `UIImageDataEncodingIsVectorFormat` is true when the vector bit is set.
- `UIImageDataDetector` is the function type accepted by
  `+addImageDataDetector:`; it receives the raw file bytes and returns an
  encoding or `UIImageDataEncodingUnknown`.

#### Detection entry point

```c
UIImageDataEncoding   UIImageDataEncodingFromCData( struct mulle_data data);
```

Runs the registered detectors and returns the first match, or
`UIImageDataEncodingUnknown`. This is a header sniff, not a decode: PNG is
matched by its 8-byte signature, BMP by `"BM"`, JPG by the `FF D8` ... `FF D9`
markers, and SVG by `<svg` or by `<svg` inside the first 512 bytes of an
`<?xml ...` document.

#### `@interface UIImage`

```objc
@interface UIImage : NSObject < MulleObjCThreadSafe, MulleObjCClassCluster>
{
   id                       _fileDataSharingObject;
   struct mulle_data        _fileData;
   struct mulle_allocator   *_fileDataAllocator;
   UIImageDataEncoding      _fileEncoding;
}
```

- **Purpose:** abstract, format-agnostic image handle and class-cluster entry
  point.
- **Key fields:** `_fileData` is the retained encoded source, `_fileEncoding`
  its detected format, `_fileDataSharingObject` the retained owner of that
  data, and `_fileDataAllocator` the allocator used to free it. Treat all
  underscore-prefixed fields as private.

**Factory methods (preferred in mulle-objc):**

```objc
+ (instancetype) imageWithContentsOfFileUTF8String:(char *) s;
+ (instancetype) imageWithFileCData:(struct mulle_data) data
                          allocator:(struct mulle_allocator *) allocator;
+ (instancetype) imageWithFileCData:(struct mulle_data) data
                      sharingObject:(id) sharingObject;
```

- `+imageWithContentsOfFileUTF8String:` reads the whole file (including pipes)
  and returns an autoreleased image, or `nil` on failure/unknown format.
- `+imageWithFileCData:allocator:` takes ownership of the bytes; a `NULL`
  allocator means the bytes are not freed.
- `+imageWithFileCData:sharingObject:` keeps the bytes alive by retaining
  `sharingObject`; pass `nil` if you manage the lifetime yourself.

**Initializers (declared for subclass/advanced use):**

```objc
- (instancetype) initWithContentsOfFileUTF8String:(char *) s;
- (instancetype) initWithFileCData:(struct mulle_data) data
                         allocator:(struct mulle_allocator *) allocator;
- (instancetype) initWithFileCData:(struct mulle_data) data
                     sharingObject:(id) sharingObject;
```

These are declared, but in mulle-objc code prefer the factory methods above
instead of pairing `+alloc` with `-init`.

**Detector registration and inspection:**

```objc
+ (void) addImageDataDetector:(UIImageDataDetector) detector;
- (UIImageDataEncoding) fileEncoding;
- (BOOL) isMultiSample;  // default NO
```

- `+addImageDataDetector:` appends a detector for all future loads; `nil` is
  ignored.
- `-fileEncoding` returns the detected encoding; `-isMultiSample` defaults to
  `NO` and is meant to be overridden by multi-sample subclasses.

**Subclass obligation:**

```objc
@interface UIImage( Subclasses)

- (CGSize) size;

@end
```

Every concrete cluster member must implement `-size`.

### 3.3. `UIBitmapImage.h` — Raster Images

```objc
#define UIBitmapImageNumberOfContextMappings  4

@interface UIBitmapImage : UIImage < MulleObjCThreadSafe, NSCopying>
{
   struct CGBitmap            _bitmap;
   mulle_thread_mutex_t       _lock;
   int                        _n_imageFlag_index;
   int                        _imageFlag_index[ UIBitmapImageNumberOfContextMappings];
   struct mulle__pointermap   _context_map[ UIBitmapImageNumberOfContextMappings];
}
```

- **Purpose:** immutable bitmap image holding one `struct CGBitmap`.
- **Key fields:** `_bitmap` is the actual pixel storage and metadata; `_lock`,
  `_imageFlag_index` and `_context_map` are private caches for per-context
  texture representations. Do not touch them.

**Creation from an existing bitmap or raw bytes:**

```objc
+ (instancetype) imageWithBitmap:(struct CGBitmap) bitmap
                    freeWhenDone:(BOOL) flag;

+ (instancetype) imageWithBytes:(void *) bytes
                     bitmapInfo:(struct CGBitmapInfo) bitmapInfo
                      allocator:(struct mulle_allocator *) allocator;

+ (instancetype) newWithFileCData:(struct mulle_data) data
                    sharingObject:(id) sharingObject
                        allocator:(struct mulle_allocator *) allocator;

- (instancetype) initWithBitmap:(struct CGBitmap) bitmap
                   freeWhenDone:(BOOL) flag;

- (instancetype) initWithBytes:(void *) bytes
                    bitmapInfo:(struct CGBitmapInfo) bitmapInfo
                     allocator:(struct mulle_allocator *) allocator;
```

- `freeWhenDone:YES` requires `bitmap.allocator` to be non-`NULL`; the
  initializer asserts otherwise. `NO` clears the allocator so the image never
  frees the pixels.
- `allocator:NULL` in the bytes methods means borrowed storage; otherwise the
  image frees the bytes with that allocator on dealloc.
- `+newWithFileCData:sharingObject:allocator:` is the subclass hook used by the
  `UIImage` cluster to decode encoded data (it runs the stb_image decode); it
  is not normally called directly.

**Pixel access:**

```objc
- (struct CGBitmap) bitmap;
- (struct CGBitmapInfo) bitmapInfo;
- (struct mulle_allocator *)  bitmapAllocator;
- (void *) bytes;

- (void *) RGBABytes;
- (struct mulle_data) RGBACData;
```

- `-bitmap` returns the `CGBitmap` by value.
- `-bytes` is the raw pixel buffer; its layout is described by `-bitmapInfo`.
- `-RGBABytes` returns `NULL` unless the bitmap is already in
  `CGBitmapEncodingRGBABytes`; it does not convert.
- `-RGBACData` returns a borrowed `struct mulle_data` view (empty when not
  RGBA). Length is zero if no RGBA format is available.

**Geometry and state:**

```objc
- (CGPixelSize) bitmapSize;
- (BOOL) isFlipped;
- (BOOL) isFullyTransparent;  // if all bytes alpha is 0 it is fully transparent
```

- `-bitmapSize` is the pixel size; `-size` (inherited) returns the same
  dimensions as a `CGSize`.
- `-isFlipped` reports the vertical orientation encoded in the bitmap flags.
- `-isFullyTransparent` scans every pixel's alpha (byte or float) and returns
  `NO` for images without an alpha channel.

**Transformations (all return new images, never mutate `self`):**

```objc
- (UIBitmapImage *) flippedBitmapImageWithAllocator:(struct mulle_allocator *) allocator;
- (UIBitmapImage *) flippedBitmapImage;
- (UIBitmapImage *) bitmapImage; // will return self
- (UIBitmapImage *) bitmapImageForBitmapInfo:(struct CGBitmapInfo) convertedBitmapInfo
                                   allocator:(struct mulle_allocator *) allocator;
- (UIBitmapImage *) resizedBitmapImage:(CGPixelSize) size;
```

- `-flippedBitmapImage` vertically flips into a new buffer using the instance
  allocator; the `WithAllocator:` variant takes an explicit allocator.
- `-bitmapImage` returns `self` (identity).
- `-bitmapImageForBitmapInfo:allocator:` converts encoding and/or rescales to
  the requested `CGBitmapInfo`. It returns `self` when no conversion is needed.
  This is the general "re-encode at a new size" workhorse; resizing is generic
  and low quality.
- `-resizedBitmapImage:` is the convenience wrapper that keeps the current
  encoding and changes only the pixel size.

### 3.4. `UISVGImage.h` — SVG Vector Images

```objc
struct NSVGimage;

@interface UISVGImage : UIImage <MulleObjCThreadSafe>
{
   struct mulle_allocator   *_allocator;
}

@property( readonly) struct NSVGimage   *NSVGImage;
```

- **Purpose:** parsed SVG document; read-only vector image.
- `_allocator` tracks how the parsed `NSVGimage` must be destroyed; private.
- `NSVGImage` is the readonly parsed nanosvg tree. When the image was created
  from file data it owns the tree and deletes it in `-dealloc`; do not free it
  yourself.

**Creation:**

```objc
+ (instancetype) newWithFileCData:(struct mulle_data) data
                    sharingObject:(id) sharingObject
                        allocator:(struct mulle_allocator *) allocator;

- (instancetype) initWithNSVGImage:(struct NSVGimage *) image
                         allocator:(struct mulle_allocator *) allocator;
```

- `+newWithFileCData:sharingObject:allocator:` copies and zero-terminates the
  source (the parser is destructive), then calls `nsvgParse`. An empty or
  `NULL` buffer returns `nil` with `errno = EINVAL`.
- `-initWithNSVGImage:allocator:` adopts an already parsed tree. A `NULL`
  allocator means the tree is not deleted on dealloc.

**Inspection:**

```objc
- (CGSize) size;
```

Returns `NSVGimage->width` / `height` as a `CGSize`. Beyond this, use the
`NSVGImage` handle (shape list, bounds, paints) exposed by the nanosvg
structures.

### 3.5. `UIBitmapImage+PNGWriter.h` — PNG Export

```objc
@interface UIBitmapImage( PNGWriter)

- (struct mulle_data) PNGCData; // autoreleases
- (BOOL) writeToPNGUTF8String:(char *) filename;

@end
```

- `-writeToPNGUTF8String:` converts to straight-alpha RGBA bytes if needed and
  writes a PNG. Returns `NO` on failure.
- `-PNGCData` encodes to memory and returns a newly allocated `struct
  mulle_data` (stdlib allocator); the caller owns the buffer. On error it
  returns `mulle_data_make_invalid()`.
- Both methods return `NO`/invalid data for a bitmap that cannot produce RGBA
  bytes.

### 3.6. `UIBitmapImage+BMPWriter.h` — BMP Export

```objc
@interface UIBitmapImage( BMPWriter)

- (BOOL) writeToBMPUTF8String:(char *) filename;

@end
```

Converts to RGBA if needed and writes a 32-bit BMP. An empty or `NULL` filename
returns `NO` without touching the filesystem.

### 3.7. `UIBitmapImage+GIFWriter.h` — GIF Export and Animation

```c
struct UIGIFWriter
{
    FILE      *f;
    uint8_t   *oldImage;
    BOOL      firstFrame;
};
```

This is the public but internal writer state; treat it as opaque.

#### `@interface UIAnimatedGIF`

```objc
@interface UIAnimatedGIF : NSObject
{
   struct UIGIFWriter   _writer;
}

@property( assign) CGPixelSize    bitmapSize;
@property( assign) mulle_relativetime_t       animationRate;
@property( assign, getter=isDithering) BOOL   dithering;

+ (instancetype) animatedGIFWithUTF8String:(char *) filename
                                bitmapSize:(CGPixelSize) bitmapSize
                             animationRate:(mulle_relativetime_t) animationRate
                                      loop:(BOOL) loop;

- (instancetype) initWithUTF8String:(char *) filename
                         bitmapSize:(CGPixelSize) bitmapSize
                      animationRate:(mulle_relativetime_t) animationRate
                               loop:(BOOL) loop;
- (BOOL) writeBytes:(void *) bytes;
- (BOOL) close;

- (BOOL) addBitmap:(struct CGBitmap) bitmap
      freeWhenDone:(BOOL) flag;
- (BOOL) addBitmapImage:(UIBitmapImage *) image;
```

- **Purpose:** an open, stateful GIF encoder. Create it, append frames, then
  close it so the GIF trailer is written.
- The logical screen size and loop flag are written by the initializer, so
  `bitmapSize` must match the size passed there and should not be changed
  afterwards.
- `animationRate` is a relative time in seconds, converted to hundredths of a
  second when each frame is written (e.g. `0.1` is a 100 ms delay). It is read
  per frame and may be adjusted between frames.
- `loop:YES` requests infinite looping; `NO` plays once.
- `dithering` defaults to `NO`; enable it before writing frames to use
  Floyd-Steinberg dithering (it is also consulted per frame).
- `-writeBytes:` accepts one frame of RGBA8 bytes, assumed to be
  `bitmapSize.width * bitmapSize.height * 4` bytes.
- `-addBitmapImage:` appends a `UIBitmapImage`; `-addBitmap:freeWhenDone:`
  wraps a `CGBitmap` first. Frames are converted/scaled to the writer's
  `bitmapSize` and RGBA layout as needed.
- `-close` finalizes the file and returns `NO` on write failure. It is also
  called from `-finalize`, but calling it explicitly lets you observe errors.
- `UIAnimatedGIF` is **not** declared thread-safe; serialize access yourself.

#### GIF category on `UIBitmapImage`

```objc
@interface UIBitmapImage( GIFWriter)

- (BOOL) writeToGIFUTF8String:(char *) filename;
- (BOOL) writeToAnimatedGIF:(UIAnimatedGIF *) gif;

@end
```

- `-writeToGIFUTF8String:` writes a single-frame GIF at the image's
  `bitmapSize` and closes the writer.
- `-writeToAnimatedGIF:` appends `self` as one frame of an existing writer and
  returns its result.

### 3.8. `MulleObjCDeps+MulleImage.h` — Loader Dependency Bridge

```objc
#ifdef __MULLE_OBJC__

@interface MulleObjCDeps( MulleImage)

+ (struct _mulle_objc_dependency *) dependencies;

@end

#endif
```

Exists so that libraries depending on MulleImage can declare its class
dependencies in their own `MulleObjcLoader`. Not needed by image consumers.

## 4. Performance Characteristics

- **Encoding detection:** effectively O(1). Each detector reads a small header;
  the SVG detector examines at most 512 bytes, the JPG detector scans backward
  for the end marker. The detector list is protected by one mutex, so
  concurrent loads contend only during detection.
- **File loading:** O(file size) for the read, plus O(pixels) for bitmap
  decoding (stb_image) or O(SVG complexity) for parsing.
- **Pixel access:** `-bitmap`, `-bitmapInfo`, `-bytes`, `-bitmapSize`,
  `-RGBABytes` and `-fileEncoding` are O(1); they return values or borrowed
  pointers.
- **`-RGBACData`:** O(1); a borrowed view, no copy.
- **Flipping:** O(pixels); one `memcpy` per line.
- **Format conversion / resizing:** O(pixels) and allocation of a new buffer.
  Resizing is a generic, low-quality scaler, so expect it to be slow compared
  to dedicated image libraries.
- **`-isFullyTransparent`:** O(pixels), full scan; it is not cached.
- **PNG writing:** O(pixels) conversion plus stb_image_write compression.
  PNG output is not size-optimized and can be noticeably larger than a
  dedicated encoder's.
- **GIF writing:** O(pixels) per frame for palette selection (and dithering if
  enabled), plus delta encoding; each frame is first coerced to RGBA at the
  writer's size.
- **Thread safety:** `UIImage`, `UIBitmapImage` and `UISVGImage` conform to
  `MulleObjCThreadSafe` and are immutable after construction, so they can be
  shared freely. `UIBitmapImage`'s only mutable state is a per-instance mutex
  around its context caches. `UIAnimatedGIF` is stateful and not thread-safe.
- **Memory trade-off:** decoding keeps both the original encoded file data
  (until the `UIImage` dies) and the decoded pixel buffer, so a loaded bitmap
  costs roughly `encoded size + decoded size`.

## 5. AI Usage Recommendations & Patterns

### Best practices

- Include only `<MulleImage/MulleImage.h>`; it re-exports the classes and all
  writer categories.
- Start from `UIImage` when the input is a file or encoded blob, then branch on
  `-fileEncoding` or `isKindOfClass:` before using bitmap-only APIs.
- Always decide ownership explicitly when wrapping bytes:
  - borrowed memory: `allocator:NULL`, and keep the buffer alive longer than
    the image;
  - owned heap memory: `allocator:&mulle_default_allocator` (or your own);
  - object-owned memory: `+imageWithFileCData:sharingObject:` at the `UIImage`
    level.
- Use `-bitmapImageForBitmapInfo:allocator:` when you need a specific channel
  order, alpha convention or size; do not assume `-RGBABytes` is non-`NULL`.
- Use `UIAnimatedGIF` for GIFs with more than one frame, and call `-close`
  explicitly.
- Prefer factory methods over manual `+alloc`/`-init`, and never call
  `-release` outside `-dealloc` (mulle-objc convention).

### Common pitfalls

- Passing stack or temporary bytes with a non-`NULL` allocator makes the image
  free memory it does not own.
- `+imageWithBitmap:freeWhenDone:YES` asserts when `bitmap.allocator` is
  `NULL`.
- `-RGBABytes` returns `NULL` and `-RGBACData` is empty for non-RGBA bitmaps;
  convert first.
- PNG, BMP and GIF writers are `UIBitmapImage` categories. A `UISVGImage` has
  no writer; rasterize it with a graphics library first.
- `UIImage` factories return `nil` for unreadable or unrecognized data; always
  check.
- `-isFullyTransparent` costs a full pixel scan on every call.
- Reusing `-flippedBitmapImage` on an already flipped image flips it back; the
  operation is not idempotent.
- Do not free or delete `UISVGImage.NSVGImage`; the image owns it.
- Do not rely on file extensions for format decisions; detection is by content.

### Idiomatic usage

```objc
image = [UIImage imageWithContentsOfFileUTF8String:path];
if( ! image)
   return( nil);

if( ! [image isKindOfClass:[UIBitmapImage class]])
   return( nil);

bitmap = (UIBitmapImage *) image;
[bitmap writeToPNGUTF8String:output];
```

This mirrors `README.md` and the tests: class-cluster load, cast check, then a
bitmap-specific operation.

## 6. Integration Examples

### Example 1: Load a file, inspect its encoding and state

```objc
#import <MulleImage/MulleImage.h>

int   main( void)
{
   UIBitmapImage        *bitmapImage;
   UIImageDataEncoding  encoding;
   UIImage              *image;
   CGSize               size;

   image = [UIImage imageWithContentsOfFileUTF8String:"parrot.png"];
   if( ! image)
      return( 1);

   encoding = [image fileEncoding];
   size     = [image size];

   fprintf( stderr, "%s image, %g x %g\n",
                    UIImageDataEncodingIsVectorFormat( encoding) ? "vector" : "bitmap",
                    size.width,
                    size.height);

   if( ! [image isKindOfClass:[UIBitmapImage class]])
      return( 0);

   bitmapImage = (UIBitmapImage *) image;
   fprintf( stderr, "flipped=%d fullyTransparent=%d\n",
                    (int) [bitmapImage isFlipped],
                    (int) [bitmapImage isFullyTransparent]);
   return( 0);
}
```

### Example 2: Create a bitmap from owned bytes and write it as PNG

```objc
#import <MulleImage/MulleImage.h>

int   main( void)
{
   unsigned char         *bytes;
   NSUInteger            i;
   UIBitmapImage         *image;
   struct CGBitmapInfo   info;
   NSUInteger            length;
   BOOL                  rval;

   info   = CGBitmapInfoMakeWHRGBABytes( 64, 64);
   length = 64 * 64 * 4;
   bytes  = mulle_malloc( length);

   for( i = 0; i < length; i++)
      bytes[ i] = (unsigned char) (i & 0xFF);

   // ownership passes to the image, which frees the bytes on dealloc
   image = [UIBitmapImage imageWithBytes:bytes
                              bitmapInfo:info
                               allocator:&mulle_default_allocator];
   if( ! image)
      return( 1);

   rval = [image writeToPNGUTF8String:"noise.png"];
   return( rval ? 0 : 1);
}
```

### Example 3: Write an animated GIF

```objc
#import <MulleImage/MulleImage.h>

#include <string.h>

int   main( void)
{
   unsigned char         *bytes;
   UIBitmapImage         *frame;
   UIAnimatedGIF         *gif;
   struct CGBitmapInfo   info;
   NSUInteger            length;

   info   = CGBitmapInfoMakeWHRGBABytes( 32, 32);
   length = 32 * 32 * 4;
   bytes  = mulle_malloc( length);
   memset( bytes, 0x80, length);

   frame = [UIBitmapImage imageWithBytes:bytes
                              bitmapInfo:info
                               allocator:&mulle_default_allocator];
   if( ! frame)
      return( 1);

   gif = [UIAnimatedGIF animatedGIFWithUTF8String:"anim.gif"
                                        bitmapSize:[frame bitmapSize]
                                     animationRate:0.1
                                              loop:YES];
   if( ! gif)
      return( 1);

   if( ! [gif addBitmapImage:frame])
      return( 1);
   if( ! [gif addBitmapImage:frame])
      return( 1);

   // writes the GIF trailer and flushes the file
   return( [gif close] ? 0 : 1);
}
```

### Example 4: Load an SVG and query its size

```objc
#import <MulleImage/MulleImage.h>

int   main( void)
{
   UIImage      *image;
   CGSize       size;
   UISVGImage   *svgImage;

   image = [UIImage imageWithContentsOfFileUTF8String:"logo.svg"];
   if( ! image)
      return( 1);

   if( ! [image isKindOfClass:[UISVGImage class]])
      return( 1);

   svgImage = (UISVGImage *) image;
   size     = [svgImage size];
   fprintf( stderr, "svg %g x %g\n", size.width, size.height);
   return( 0);
}
```

## 7. Dependencies

Direct `mulle-sde` dependencies from `.mulle/etc/sourcetree/config`:

- `MulleObjC` — Objective-C runtime, root classes, protocols
  (`MulleObjCThreadSafe`, `MulleObjCClassCluster`, `NSObject`).
- `mulle-gfx` — `struct CGBitmap`, `struct CGBitmapInfo`, `CGSize`,
  `CGPixelSize`, bitmap conversion helpers, and the stb_image decode path.
- `nanosvg` — source-only SVG parser (`no-build`, `no-link`, `no-header`);
  compiled directly into this library via `NANOSVG_IMPLEMENTATION`.
- `stb_image_write.h` — file dependency providing the PNG encoder used by
  `UIBitmapImage(PNGWriter)`.
- `mulle-objc-tools` — runtime inspection tooling (`no-link`); not needed to
  use the API.
