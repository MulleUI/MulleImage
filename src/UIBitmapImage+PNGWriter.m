//
//  UIBitmapImage+PNGWriter.m
//  MulleImage
//
//  Copyright (c) 2021 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#import "UIBitmapImage+PNGWriter.h"

#import "import-private.h"

#include <stb_image_write.h>


@implementation UIBitmapImage ( PNGWriter)

- (BOOL) writeToPNGUTF8String:(char *) filename
{
   int                   rval;
   struct CGBitmapInfo   bitmapInfo;
   UIBitmapImage         *image;
   void                  *bytes;

   bitmapInfo = [self bitmapInfo];
   bitmapInfo = CGBitmapInfoMakeWH( bitmapInfo.size.width,
                                    bitmapInfo.size.height,
                                    0,
                                    CGBitmapEncodingRGBABytes);

   // convert channel order, premultiplied alpha and flip to stb's canonical
   // straight-alpha RGBA
   image = [self bitmapImageForBitmapInfo:bitmapInfo
                                allocator:NULL];
   bytes = [image bytes];
   if( ! bytes)
      return( NO);

   bitmapInfo = [image bitmapInfo];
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
   UIBitmapImage         *image;
   void                  *bytes;
   struct mulle_data     data;

   bitmapInfo = [self bitmapInfo];
   bitmapInfo = CGBitmapInfoMakeWH( bitmapInfo.size.width,
                                    bitmapInfo.size.height,
                                    0,
                                    CGBitmapEncodingRGBABytes);
   image      = [self bitmapImageForBitmapInfo:bitmapInfo
                                     allocator:NULL];
   bitmapInfo = [image bitmapInfo];
   bytes      = [image bytes];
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

