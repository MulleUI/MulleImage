<!-- keywords: debugger, mulle-image, patterns, uiimage, uibitmapimage, uisvgimage, uianimatedgif -->
# patterns


## Confirm the class-cluster result before debugging a writer

```objc
UIImage          *image;
UIBitmapImage    *bitmapImage;

image = [UIImage imageWithContentsOfFileUTF8String:filename];
bitmapImage = MULLE_OBJC_CLASS_CAST_OR_NIL( UIBitmapImage, image);
if( ! bitmapImage)
   return( nil);
```

Debug writer bugs only after you know you have a bitmap image.

## Check encoding and orientation before PNG or BMP export

```objc
if( [bitmapImage isFlipped])
   bitmapImage = [bitmapImage flippedBitmapImage];

if( ! [bitmapImage RGBABytes])
   return( NO);
```

- `src/UIBitmapImage+PNGWriter.m` accepts only `CGBitmapEncodingRGBABytes`.
- `src/UIBitmapImage+BMPWriter.m` also goes through `RGBABytes`.
- A flipped source is not the root cause by itself; the writers already normalize it.

## Follow GIF failures through the coercion step

`writeToAnimatedGIF:` does not write the current bitmap verbatim. It first builds a bitmap matching the writer:

```objc
gifInfo = [gif bitmapInfo];
image   = [self bitmapImageForBitmapInfo:gifInfo
                               allocator:NULL];
rval    = [gif writeBytes:[image RGBABytes]];
```

If a frame changes size or format unexpectedly, debug `gifInfo` and the conversion result, not just the original frame.

## Keep SVG debugging on the SVG side

```objc
UIImage      *image;
UISVGImage   *svgImage;

image = [UIImage imageWithContentsOfFileUTF8String:filename];
svgImage = MULLE_OBJC_CLASS_CAST_OR_NIL( UISVGImage, image);
if( ! svgImage)
   return( nil);

return( [svgImage size]);
```

When this fails, investigate `src/UISVGImage.m`'s copied, zero-terminated parse buffer before looking at bitmap writers.

## Use loader wiring only for startup problems

If the symptom is class/category load order, not image decoding, inspect `src/MulleObjCDeps+MulleImage.h` and `src/MulleObjCDeps+MulleImage.m`. That path is orthogonal to pixel and file-format failures.
