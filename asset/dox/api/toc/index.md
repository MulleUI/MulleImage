# MulleImage Library Documentation for AI
<!-- Keywords: image, bitmap, svg, file-formats, objective-c, mulle-objc, threadsafe -->

## 1. Introduction & Purpose

MulleImage is an Objective-C library that provides image loading, manipulation, and writing capabilities for various file formats. It defines `UIImage` and its subclasses (`UIBitmapImage`, `UISVGImage`) to handle both bitmap and vector graphics. The library is designed to work independently of OpenGL or any windowing/graphics system, relying on `mulle-gfx` and `MulleObjC` as its foundation. MulleImage supports loading and saving multiple image formats including PNG, JPG, BMP, GIF (including animated GIFs), and SVG. It is convenient and provides automatic format detection, though it prioritizes convenience over raw performance. All image classes are thread-safe.

## 2. Key Concepts & Design Philosophy

- **Class Cluster Pattern**: `UIImage` is an abstract class cluster. Creating a `UIImage` instance returns either a `UIBitmapImage` or `UISVGImage` based on the file format detected. This allows format-agnostic image handling.
- **Format Detection**: The library uses a detector system to automatically identify image formats from file data. Detectors can be added dynamically via `+addImageDataDetector:`.
- **Immutability**: `UIBitmapImage` is designed to be immutable. This enables safe sharing across threads and contexts without copying.
- **Thread Safety**: All image classes conform to `MulleObjCThreadSafe` protocol, ensuring safe concurrent access.
- **Memory Management Flexibility**: Supports multiple memory ownership models: borrowed memory (NULL allocator), owned memory (with allocator), and shared memory (via sharing object).
- **File Data Retention**: UIImage can retain the original file data to avoid re-encoding when writing the same format.
- **CGBitmap Integration**: Uses `struct CGBitmap` from `mulle-gfx` as the core bitmap representation, enabling seamless integration with graphics contexts.
- **stb_image Backend**: Uses stb_image (from `mulle-bitmap` via `mulle-gfx`) for decoding bitmap formats. Uses `stb_image_write.h` (bundled as a file dependency) as a system library include for encoding PNG, BMP, and GIF. The implementation is compiled elsewhere (not inlined in MulleImage sources).

## 3. Core API & Data Structures

### 3.1. `MulleImage.h` - Umbrella Header

- **Purpose**: Top-level import header that includes all public headers.
- **Version Macro**: `MULLE_IMAGE_VERSION` - defined as `#define MULLE_IMAGE_VERSION  ((0UL << 20) | (0 << 8) | 3)` (combined version value).

### 3.2. `UIImage.h` - Base Image Class

#### `enum UIImageDataEncoding`
- **Purpose**: Identifies image file formats using multichar constants.
- **Values**:
  - `UIImageDataEncodingUnknown`: Unknown or unsupported format
  - `UIImageDataEncodingRGBA`: Raw uncompressed RGBA data
  - `UIImageDataEncodingPNG`: PNG format
  - `UIImageDataEncodingJPG`: JPEG format
  - `UIImageDataEncodingBMP`: BMP format
  - `UIImageDataEncodingSVG`: SVG vector format (has `UIImageDataEncodingVector` bit set)

#### Encoding Type Definitions
- `UIImageDataDetector`: Function pointer type `UIImageDataEncoding (*)(struct mulle_data data)` used with `+addImageDataDetector:` to register custom format detectors.

#### Encoding Helper Functions
- `UIImageDataEncodingIsBitmapFormat()`: Returns true for bitmap formats
- `UIImageDataEncodingIsVectorFormat()`: Returns true for vector formats (SVG)
- `UIImageDataEncodingFromCData()`: Detects encoding from raw data

#### `@interface UIImage` (Abstract Class Cluster)
- **Purpose**: Abstract base class for all image types. Automatically returns appropriate subclass.
- **Key Fields**:
  - `_fileData`: Original file data buffer
  - `_fileDataSharingObject`: Object that owns the file data (retained)
  - `_fileDataAllocator`: Allocator for file data (if owned)
  - `_fileEncoding`: Detected file format

**Lifecycle Functions:**
- `+imageWithContentsOfFileUTF8String:`: Load image from file path (convenience)
- `+imageWithFileCData:allocator:`: Create from file data with allocator ownership
- `+imageWithFileCData:sharingObject:`: Create from file data owned by another object
- `-initWithContentsOfFileUTF8String:`: Initialize from file path
- `-initWithFileCData:allocator:`: Initialize with file data (allocator manages lifetime)
- `-initWithFileCData:sharingObject:`: Initialize with file data (sharingObject manages lifetime)

**Core Operations:**
- `+addImageDataDetector:`: Register custom format detector
- `-fileEncoding`: Get the detected file format
- `-isMultiSample`: Check if image has multiple samples (default NO)

**Subclass Protocol:**
- `-size`: Returns CGSize of image (must be implemented by subclasses)

### 3.3. `UIBitmapImage.h` - Bitmap Image Class

#### `@interface UIBitmapImage` (Concrete Subclass)
- **Purpose**: Represents bitmap (raster) images. Immutable and thread-safe.
- **Key Fields**:
  - `_bitmap`: The CGBitmap structure containing pixel data
  - `_lock`: Mutex for thread-safe context mapping
  - `_context_map`: Maps CGContext instances to cached texture images
  - `_imageFlag_index`: Caches texture flags for different rendering contexts

**Lifecycle Functions:**
- `+imageWithBitmap:freeWhenDone:`: Create from CGBitmap (freeWhenDone controls memory ownership)
- `+imageWithBytes:bitmapInfo:allocator:`: Create from raw pixel bytes with format info
- `+newWithFileCData:sharingObject:allocator:`: Factory for loading bitmap from file data
- `-initWithBitmap:freeWhenDone:`: Initialize from CGBitmap
- `-initWithBytes:bitmapInfo:allocator:`: Initialize from raw bytes

**Core Operations:**
- `-bitmap`: Get the underlying CGBitmap struct
- `-bitmapInfo`: Get bitmap format information (size, colorspace, etc.)
- `-bitmapAllocator`: Get the allocator managing bitmap memory
- `-bytes`: Get pointer to raw pixel data
- `-RGBABytes`: Get RGBA pixel data (NULL if not in RGBA format)
- `-RGBACData`: Get RGBA data as mulle_data struct
- `-size`: Returns image dimensions as CGSize
- `-bitmapSize`: Returns dimensions as CGPixelSize

**Transformation Operations:**
- `-flippedBitmapImage`: Create vertically flipped copy (uses default allocator)
- `-flippedBitmapImageWithAllocator:`: Create flipped copy with specific allocator
- `-bitmapImage`: Returns self (identity operation)
- `-bitmapImageForBitmapInfo:allocator:`: Resize and/or reencode to different format
- `-resizedBitmapImage:`: Convenience for resizing (uses default allocator)

**Inspection:**
- `-isFlipped`: Check if image is vertically flipped
- `-isFullyTransparent`: Check if all alpha values are zero
- `-copy`: Returns retained self (immutable)

### 3.4. `UISVGImage.h` - SVG Vector Image Class

#### `@interface UISVGImage` (Concrete Subclass)
- **Purpose**: Represents SVG vector images using nanosvg library.
- **Key Fields**:
  - `_allocator`: Memory allocator for SVG data

**Properties:**
- `@property NSVGImage`: The underlying nanosvg structure pointer

**Lifecycle Functions:**
- `+newWithFileCData:sharingObject:allocator:`: Create from SVG file data
- `-initWithNSVGImage:allocator:`: Initialize with parsed nanosvg structure

**Core Operations:**
- `-size`: Returns vector image dimensions as CGSize

### 3.5. `UIBitmapImage+PNGWriter.h` - PNG Export Category

#### `@interface UIBitmapImage(PNGWriter)`
- **Purpose**: Adds PNG writing capabilities to UIBitmapImage.

**Export Operations:**
- `-PNGCData`: Returns PNG-encoded data as mulle_data (autoreleased)
- `-writeToPNGUTF8String:`: Write PNG file to path, returns success boolean

### 3.6. `UIBitmapImage+BMPWriter.h` - BMP Export Category

#### `@interface UIBitmapImage(BMPWriter)`
- **Purpose**: Adds BMP writing capabilities to UIBitmapImage.

**Export Operations:**
- `-writeToBMPUTF8String:`: Write BMP file to path, returns success boolean

### 3.7. `UIBitmapImage+GIFWriter.h` - GIF Export Category

#### `@interface UIAnimatedGIF`
- **Purpose**: Creates animated GIF files by writing multiple frames sequentially.
- **Key Fields**:
  - `_writer`: Internal GIF writer state

**Properties:**
- `@property bitmapSize`: Dimensions of each frame (CGPixelSize)
- `@property animationRate`: Time between frames (mulle_relativetime_t)
- `@property dithering`: Enable/disable dithering (BOOL, getter=isDithering)

**Lifecycle:**
- `+animatedGIFWithUTF8String:bitmapSize:animationRate:loop:`: Create animated GIF writer
- `-initWithUTF8String:bitmapSize:animationRate:loop:`: Initialize animated GIF writer
- `-close`: Finalize and close the GIF file

**Frame Writing:**
- `-writeBytes:`: Write raw RGBA bytes as next frame
- `-addBitmap:freeWhenDone:`: Add CGBitmap as frame
- `-addBitmapImage:`: Add UIBitmapImage as frame

#### `@interface UIBitmapImage(GIFWriter)`
- **Purpose**: Adds GIF writing to UIBitmapImage.

**Export Operations:**
- `-writeToGIFUTF8String:`: Write static GIF file
- `-writeToAnimatedGIF:`: Add image as frame to UIAnimatedGIF

### 3.8. `nanosvg.h` - Bundled SVG Parser

- **Purpose**: Header-only third-party SVG parser bundled as the `nanosvg` dependency. Parses SVG data into a list of cubic bezier shapes and is used by `UISVGImage`.
- **Data Types**:
  - `NSVGimage`: Parsed image, holds `width`, `height` and a linked list of `shapes`
  - `NSVGshape`: A shape with fill/stroke paint, stroke properties, bounds and a linked list of `paths`
  - `NSVGpath`: Cubic bezier path, holds `pts`, `npts`, `closed`, `bounds` and `next`
  - `NSVGpaint`: Fill or stroke paint, holds a `type` plus a color/gradient union
  - `NSVGgradient`: Gradient definition, holds an array of gradient stops
  - `NSVGgradientStop`: A single gradient stop (`color`, `offset`)
- **Enums**:
  - `enum NSVGpaintType`: `NSVG_PAINT_NONE`, `NSVG_PAINT_COLOR`, `NSVG_PAINT_LINEAR_GRADIENT`, `NSVG_PAINT_RADIAL_GRADIENT`
  - `enum NSVGspreadType`: `NSVG_SPREAD_PAD`, `NSVG_SPREAD_REFLECT`, `NSVG_SPREAD_REPEAT`
  - `enum NSVGlineJoin`: `NSVG_JOIN_MITER`, `NSVG_JOIN_ROUND`, `NSVG_JOIN_BEVEL`
  - `enum NSVGlineCap`: `NSVG_CAP_BUTT`, `NSVG_CAP_ROUND`, `NSVG_CAP_SQUARE`
  - `enum NSVGfillRule`: `NSVG_FILLRULE_NONZERO`, `NSVG_FILLRULE_EVENODD`
  - `enum NSVGflags`: `NSVG_FLAGS_VISIBLE`
- **Functions**:
  - `NSVGimage* nsvgParseFromFile(const char* filename, const char* units, float dpi);`: Parse SVG from a file
  - `NSVGimage* nsvgParse(char* input, const char* units, float dpi);`: Parse SVG from a null terminated string (modifies the string)
  - `NSVGpath* nsvgDuplicatePath(NSVGpath* p);`: Duplicate a path
  - `void nsvgDelete(NSVGimage* image);`: Delete a parsed image

### 3.9. `nanosvgrast.h` - Bundled SVG Rasterizer

- **Purpose**: Header-only nanosvg rasterizer bundled alongside the parser. Rasterizes an `NSVGimage` into an RGBA pixel buffer.
- **Data Types**:
  - `NSVGrasterizer`: Opaque rasterizer context
- **Functions**:
  - `NSVGrasterizer* nsvgCreateRasterizer();`: Allocate a reusable rasterizer context
  - `void nsvgRasterize(NSVGrasterizer* r, NSVGimage* image, float tx, float ty, float scale, unsigned char* dst, int w, int h, int stride);`: Rasterize image into a non-premultiplied RGBA buffer
  - `void nsvgDeleteRasterizer(NSVGrasterizer*);`: Delete rasterizer context

### 3.10. `stb_image_write.h` - Bundled Image Writer

- **Purpose**: Single-header third-party image writing library bundled as file dependency `src/stb_image_write.h` and included as `<stb_image_write.h>`. Used by the export categories for PNG, BMP, TGA, HDR and JPG encoding.
- **Global Options**: `stbi_write_tga_with_rle`, `stbi_write_png_compression_level`, `stbi_write_force_png_filter`
- **Callback Type**: `stbi_write_func` - `typedef void stbi_write_func(void *context, void *data, int size);`

**File Writing Functions:**
- `int stbi_write_png(char const *filename, int w, int h, int comp, const void *data, int stride_in_bytes);`
- `int stbi_write_bmp(char const *filename, int w, int h, int comp, const void *data);`
- `int stbi_write_tga(char const *filename, int w, int h, int comp, const void *data);`
- `int stbi_write_hdr(char const *filename, int w, int h, int comp, const float *data);`
- `int stbi_write_jpg(char const *filename, int x, int y, int comp, const void *data, int quality);`

**Callback Writing Functions:**
- `int stbi_write_png_to_func(stbi_write_func *func, void *context, int w, int h, int comp, const void *data, int stride_in_bytes);`
- `int stbi_write_bmp_to_func(stbi_write_func *func, void *context, int w, int h, int comp, const void *data);`
- `int stbi_write_tga_to_func(stbi_write_func *func, void *context, int w, int h, int comp, const void *data);`
- `int stbi_write_hdr_to_func(stbi_write_func *func, void *context, int w, int h, int comp, const float *data);`
- `int stbi_write_jpg_to_func(stbi_write_func *func, void *context, int x, int y, int comp, const void *data, int quality);`

**Utility:**
- `void stbi_flip_vertically_on_write(int flip_boolean);`

## 4. Performance Characteristics

- **Format Detection**: O(1) - checks file headers, typically under 512 bytes
- **Image Loading**: Depends on format and file size. PNG/JPG decoding is handled by stb_image (single-threaded, optimized C)
- **Image Resizing**: O(width × height) - uses simple bilinear filtering, prioritizes simplicity over speed/quality
- **Format Conversion**: O(width × height) - pixel-by-pixel conversion
- **Thread Safety**: All image classes use mutexes for state protection. Read operations are lock-free after initialization. Context mapping uses per-instance locks to minimize contention.
- **Memory Efficiency**: Images can share memory with other objects via sharing mechanism, avoiding unnecessary copies
- **Caching**: CGContext-specific texture images are cached within UIBitmapImage to avoid recreating textures

**Trade-offs:**
- Convenience over raw performance: Uses stb_image for broad format support rather than specialized optimized decoders
- Generic resizing: Simple bilinear filter is slow and low quality compared to specialized libraries
- Immutability: Enables safe sharing but prevents in-place modifications

## 5. AI Usage Recommendations & Patterns

### Best Practices

1. **Memory Ownership**: Always be explicit about memory ownership when creating images:
   - Use `NULL` allocator for stack-allocated or externally-managed memory
   - Use `&mulle_default_allocator` for heap memory you want UIImage to free
   - Use sharingObject pattern to tie memory lifetime to another object

2. **Format Agnostic Loading**: Create images via `UIImage` factory methods to automatically get the right subclass:
   ```objc
   UIImage *image = [UIImage imageWithContentsOfFileUTF8String:"photo.jpg"];
   // Returns UIBitmapImage for JPG, UISVGImage for SVG
   ```

3. **Thread Safety**: All image classes are thread-safe. You can safely pass them between threads without additional synchronization.

4. **Prefer UIBitmapImage Methods**: When you know you're working with bitmaps, use UIBitmapImage-specific methods for type safety and additional capabilities.

5. **Reuse File Data**: If you load an image and write it back in the same format, the library avoids re-encoding by reusing the original file data.

### Common Pitfalls

1. **Don't Access Internal Fields**: Fields prefixed with `_` are private. Use accessor methods.

2. **Allocator Mismatch**: If `freeWhenDone:YES`, the bitmap must have a non-NULL allocator. Assertion will fail otherwise.

3. **Format Assumptions**: Don't assume loaded images are in a specific format (e.g., RGBA). Use `-RGBABytes` which returns NULL if conversion needed.

4. **Resizing Quality**: The built-in `-resizedBitmapImage:` uses simple bilinear filtering and is slow. For production use, consider specialized resizing libraries.

5. **SVG Size**: SVG images have an inherent size from their viewBox. Rendering at different sizes requires external rasterization.

### Idiomatic Usage

- **Loading Images**: Use `+imageWithContentsOfFileUTF8String:` for simplicity
- **Creating from Memory**: Use `+imageWithBytes:bitmapInfo:allocator:` with explicit allocator
- **Exporting**: Use category methods (`-writeToPNGUTF8String:`, etc.) for file writing
- **Memory Safety**: Prefer the sharingObject pattern when wrapping external memory in images

## 6. Integration Examples

### Example 1: Loading and Displaying Image Information

```objc
- (void) examineImage:(char *) filepath
{
   UIImage            *image;
   CGSize             size;
   UIBitmapImage      *bitmapImage;
   struct CGBitmap    bitmap;
   
   // Load image from file - automatically detects format
   image = [UIImage imageWithContentsOfFileUTF8String:filepath];
   if( ! image)
   {
      fprintf( stderr, "Failed to load image\n");
      return;
   }
   
   // Get image dimensions
   size = [image size];
   printf( "Image size: %.0f x %.0f\n", size.width, size.height);
   
   // Check if it's a bitmap and access pixel data
   if( [image isKindOfClass:[UIBitmapImage class]])
   {
      bitmapImage = (UIBitmapImage *) image;
      bitmap      = [bitmapImage bitmap];
      
      printf( "Bitmap format: %u\n", bitmap.info.colorSpace);
      printf( "Bytes per row: %zu\n", bitmap.info.bytesPerRow);
   }
}
```

### Example 2: Creating Bitmap from Raw Data

```objc
- (UIBitmapImage *) createSolidColorImage:(CGPixelSize) size
                                    color:(uint32_t) rgbaColor
{
   struct CGBitmapInfo   info;
   size_t                dataSize;
   uint32_t              *pixels;
   uint32_t              *p;
   NSUInteger            i;
   NSUInteger            pixelCount;
   UIBitmapImage         *image;
   
   // Create bitmap info for RGBA format
   info       = CGBitmapInfoMakeWHRGBABytes( size.width, size.height);
   pixelCount = size.width * size.height;
   dataSize   = pixelCount * sizeof( uint32_t);
   
   // Allocate pixel buffer
   pixels = mulle_malloc( dataSize);
   
   // Fill with solid color
   p = pixels;
   for( i = 0; i < pixelCount; i++)
      *p++ = rgbaColor;
   
   // Create image - mulle_default_allocator will free pixels
   image = [UIBitmapImage imageWithBytes:pixels
                              bitmapInfo:info
                               allocator:&mulle_default_allocator];
   
   return( image);
}
```

### Example 3: Converting and Saving Images

```objc
- (BOOL) convertImageToPNG:(char *) inputPath
                outputPath:(char *) outputPath
{
   UIImage          *image;
   UIBitmapImage    *bitmapImage;
   BOOL             success;
   
   // Load any supported format
   image = [UIImage imageWithContentsOfFileUTF8String:inputPath];
   if( ! image)
      return( NO);
   
   // Ensure we have a bitmap (SVG would need rasterization)
   if( ! [image isKindOfClass:[UIBitmapImage class]])
   {
      fprintf( stderr, "Image is not a bitmap\n");
      return( NO);
   }
   
   bitmapImage = (UIBitmapImage *) image;
   
   // Write as PNG
   success = [bitmapImage writeToPNGUTF8String:outputPath];
   
   return( success);
}
```

### Example 4: Creating Animated GIF

```objc
- (void) createAnimatedGIF:(char *) outputPath
{
   UIAnimatedGIF      *gif;
   CGPixelSize        size;
   UIBitmapImage      *frame;
   struct CGBitmapInfo   info;
   uint32_t           *pixels;
   NSUInteger         i;
   
   size = CGPixelSizeMake( 100, 100);
   
   // Create animated GIF writer
   gif = [UIAnimatedGIF animatedGIFWithUTF8String:outputPath
                                       bitmapSize:size
                                    animationRate:0.1
                                             loop:YES];
   if( ! gif)
      return;
   
   // Add multiple frames with different colors
   info = CGBitmapInfoMakeWHRGBABytes( size.width, size.height);
   
   for( i = 0; i < 10; i++)
   {
      pixels = mulle_malloc( size.width * size.height * 4);
      memset( pixels, i * 25, size.width * size.height * 4);
      
      frame = [UIBitmapImage imageWithBytes:pixels
                                 bitmapInfo:info
                                  allocator:&mulle_default_allocator];
      
      [gif addBitmapImage:frame];
   }
   
   // Finalize the GIF file
   [gif close];
}
```

### Example 5: Using Shared Memory Pattern

```objc
- (UIBitmapImage *) wrapTextureInImage:(void *) textureData
                                  size:(CGPixelSize) size
                          owningObject:(id) owner
{
   struct CGBitmapInfo   info;
   struct CGBitmap       bitmap;
   UIBitmapImage         *image;
   
   // Create bitmap info
   info = CGBitmapInfoMakeWHRGBABytes( size.width, size.height);
   
   // Create bitmap wrapping external memory
   bitmap = CGBitmapMake( textureData, info, NULL);
   
   // Image will not free memory, but will retain owner
   image = [UIBitmapImage imageWithBitmap:bitmap
                             freeWhenDone:NO];
   
   return( image);
}
```

### Example 6: Flipping and Resizing Images

```objc
- (UIBitmapImage *) prepareImageForDisplay:(UIBitmapImage *) original
{
   UIBitmapImage    *flipped;
   UIBitmapImage    *resized;
   CGPixelSize      targetSize;
   
   // Flip image vertically (common for OpenGL textures)
   flipped = [original flippedBitmapImage];
   
   // Resize to target dimensions
   targetSize = CGPixelSizeMake( 256, 256);
   resized    = [flipped resizedBitmapImage:targetSize];
   
   return( resized);
}
```

## 7. Dependencies

MulleImage has the following direct `mulle-sde` dependencies (from `.mulle/etc/sourcetree/config`):

- **MulleObjC**: Foundation Objective-C runtime and classes (NSObject, protocols, etc.)
- **mulle-gfx**: Graphics primitives library providing `CGBitmap`, `CGBitmapInfo`, `CGSize`, `CGPixelSize`, and related structures. Provides stb_image for bitmap decoding via `mulle-bitmap`.
- **nanosvg**: Third-party SVG parsing library (header-only, bundled, `no-build`, `no-link`)
- **stb_image_write.h**: Single-header image writing library for PNG/BMP/GIF (bundled as file dependency `src/stb_image_write.h`, `no-build`, `no-link`). Included as `<stb_image_write.h>` system header.
- **mulle-objc-list**: Lists mulle-objc runtime information contained in executables (`no-link`, for tooling only)

No external system libraries are directly required. The built-in stb_image_write compressor handles all output formats without external zlib/libpng dependencies.
