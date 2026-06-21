//
// Copyright (c) 2020 Nat!, Mulle kybernetiK
//
#import "UIBitmapImage+PNGWriter.h"

#import "import-private.h"

#include <stb_image_write.h>


@implementation UIBitmapImage ( PNGWriter)

- (BOOL) writeToPNGUTF8String:(char *) filename
{
   int                   rval;
   struct CGBitmapInfo   bitmapInfo;
   void                  *bytes;

   if( [self isFlipped])
      return( [[self flippedBitmapImage] writeToPNGUTF8String:filename]);

   bytes = [self bytes];
   if( ! bytes)
      return( NO);

   bitmapInfo = [self bitmapInfo];
   if( bitmapInfo.encoding != CGBitmapEncodingRGBABytes)
      return( NO);

   rval = stbi_write_png( filename,
                          bitmapInfo.size.width,
                          bitmapInfo.size.height,
                          4,
                          bytes,
                          bitmapInfo.size.width * 4);
   return( rval != 0);
}


static void   append_data(void *context, void *data, int size)
{
   mulle_buffer_add_bytes( context, data, size);
}


- (struct mulle_data) PNGCData
{
   int                   rval;
   NSUInteger            lineLength;
   struct mulle_buffer   buffer;
   struct CGBitmapInfo   bitmapInfo;
   void                  *bytes;
   struct mulle_data     data;

   bitmapInfo = [self bitmapInfo];
   bytes      = [self bytes];
   if( ! bytes)
      return( mulle_data_make_invalid());

   lineLength = CGBitmapInfoGetLineLength( bitmapInfo);

   mulle_buffer_init( &buffer,
                     1024 + bitmapInfo.size.width * lineLength,
                     &mulle_stdlib_allocator);
   rval = stbi_write_png_to_func( append_data,
                                  &buffer,
                                  bitmapInfo.size.width,
                                  bitmapInfo.size.height,
                                  4,
                                  bytes,
                                  lineLength);
   if( rval == 0)
   {
      mulle_buffer_done( &buffer);
      return( mulle_data_make_invalid());
   }

   mulle_buffer_size_to_fit( &buffer);
   data = mulle_buffer_extract_data( &buffer);
   mulle_buffer_done( &buffer);

   return( data);
}

@end

