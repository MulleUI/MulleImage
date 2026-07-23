<!-- keywords: mulle-image, patterns, uiimage, uibitmapimage, uisvgimage, uianimatedgif, bitmap, writer, ownership -->
# patterns

## Load through the class cluster first

Use `UIImage` when the input is an encoded file or byte blob and branch on the returned family afterward.

```objc
UIImage          *image;
UIBitmapImage    *bitmapImage;

image = [UIImage imageWithContentsOfFileUTF8String:filename];
if( ! image)
   return( nil);

bitmapImage = MULLE_OBJC_CLASS_CAST_OR_NIL( UIBitmapImage, image);
if( ! bitmapImage)
   return( nil);
```

This is the repo's normal shape in `demo.moved.to.mulleuigraphicsimage/src/main-mulle-cgbitmap-c-string.m`.

## Wrap bytes with an explicit ownership decision

The tests show the two common cases:

- `test/20-uibitmapimage/static.m`: `allocator:NULL` for borrowed bytes that the image must **not** free.
- `test/10-first/noleak.m`: `allocator:&mulle_default_allocator` for heap bytes the image should release.

```objc
struct CGBitmapInfo   info;
UIBitmapImage         *image;

info  = CGBitmapInfoMakeWHRGBABytes( 8, 8);
image = [UIBitmapImage imageWithBytes:bytes
                           bitmapInfo:info
                            allocator:&mulle_default_allocator];
```

Use `+imageWithBitmap:freeWhenDone:` when you already have a `struct CGBitmap`.

## Tie bitmap lifetime to another object with `sharingObject:`

Avoid copying when the pixel data belongs to a buffer you already manage:

```objc
UIBitmapImage  *image;
struct CGBitmapInfo  info;
struct CGBitmap      bitmap;

info   = CGBitmapInfoMakeWHRGBABytes( w, h);
bitmap = CGBitmapMake( pixels, info, NULL);
image  = [UIBitmapImage imageWithBitmap:bitmap
                           freeWhenDone:NO];
```

When `freeWhenDone:NO`, the image retains the original pixel source (if wrapped via `sharingObject:` at the UIImage level). This is the memory-efficient path documented in `src/UIBitmapImage.h` for borrowed-storage cases.

## Treat bitmap mutation as replacement, not in-place editing

`UIBitmapImage` is intended to be immutable. Use the transform helpers to produce a new bitmap image.

```objc
UIBitmapImage   *flipped;
UIBitmapImage   *resized;

flipped = [image flippedBitmapImage];
resized = [flipped resizedBitmapImage:CGPixelSizeMake( 256, 256)];
```

For format or geometry coercion, prefer `-bitmapImageForBitmapInfo:allocator:`. That is also what GIF writing uses internally.

## Write files from bitmap images only

Comparison: unlike UIKit, the write APIs here are bitmap categories, not generic `UIImage` methods.

```objc
if( ! [bitmapImage writeToPNGUTF8String:pngPath])
   return( NO);

if( ! [bitmapImage writeToBMPUTF8String:bmpPath])
   return( NO);
```

When you start from a generic `UIImage`, check/cast first. `UISVGImage` does not have these writer methods.

## Build animated GIFs with a writer object

Create one `UIAnimatedGIF`, feed frames, then close it.

```objc
UIAnimatedGIF   *gif;

gif = [UIAnimatedGIF animatedGIFWithUTF8String:filename
                                    bitmapSize:[frame bitmapSize]
                                 animationRate:0.1
                                          loop:YES];
if( ! gif)
   return( NO);

if( ! [gif addBitmapImage:frame])
   return( NO);

return( [gif close]);
```

`-writeToAnimatedGIF:` will resize/reencode each frame to the writer's `bitmapSize` and RGBA byte format before writing.

## Inspect the detected encoding programmatically

When you need to know the format before deciding how to handle the image:

```objc
UIImage                *image;
UIImageDataEncoding    encoding;

image = [UIImage imageWithContentsOfFileUTF8String:filename];
if( ! image)
   return( nil);

encoding = [image fileEncoding];
if( UIImageDataEncodingIsBitmapFormat( encoding))
   /* safe to cast to UIBitmapImage and write */
else if( UIImageDataEncodingIsVectorFormat( encoding))
   /* UISVGImage, cannot write with bitmap writers */
```

Use `UIImageDataEncodingFromCData( data)` before construction when you only have raw bytes and want to check detectability first.

## Keep SVG as SVG until you really need pixels

Use `UISVGImage` for vector input and query vector metadata there.

```objc
UIImage      *image;
UISVGImage   *svgImage;

image = [UIImage imageWithContentsOfFileUTF8String:filename];
svgImage = MULLE_OBJC_CLASS_CAST_OR_NIL( UISVGImage, image);
if( ! svgImage)
   return( nil);

return( svgImage);
```

The public header gives you `-size` and the readonly `NSVGImage` handle. This repo does not expose a parallel SVG writer API.
