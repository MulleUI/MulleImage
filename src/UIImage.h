//
//  UIImage.h
//  MulleImage
//
//  Copyright (c) 2019 Nat! - Mulle kybernetiK.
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
#import "import.h"

#include <stdint.h>

//
// TODO: split into UIImage + UIOSImage which ties MulleCG into it. That
//       way UIImage can be used to read/write files without the need for
//       a CGContext
//
#define UIImageDataEncodingVector  0x80

#define mulle_multichar_constant2( a, b)  \
   (((uint32_t) (a) << 8) | (uint32_t) (b))

#define mulle_multichar_constant3( a, b, c)                          \
     mulle_multichar_constant2( mulle_multichar_constant2( a, b), c)

#define mulle_multichar_constant4( a, b, c, d)                    \
    mulle_multichar_constant2( mulle_multichar_constant2( a, b),  \
                               mulle_multichar_constant2( c, d))

#define ui_bitmap_encoding3( a, b, c)   \
    mulle_multichar_constant3( a, b, c)

#define ui_vector_encoding3( a, b, c)   \
    mulle_multichar_constant3( a, b, (c) | UIImageDataEncodingVector)


typedef NS_ENUM( NSUInteger, UIImageDataEncoding)
{
   UIImageDataEncodingUnknown = 0,
   UIImageDataEncodingRGBA    = ui_bitmap_encoding3( 'R', 'G', 'B'),    // unwrapped and uncompressed
   UIImageDataEncodingPNG     = ui_bitmap_encoding3( 'P', 'N', 'G'),
   UIImageDataEncodingJPG     = ui_bitmap_encoding3( 'J', 'P', 'G'),
   UIImageDataEncodingBMP     = ui_bitmap_encoding3( 'B', 'M', 'P'),

   UIImageDataEncodingSVG     = ui_vector_encoding3( 'S', 'V', 'G')
};


static inline int   UIImageDataEncodingIsBitmapFormat( UIImageDataEncoding encoding)
{
   return( ! (encoding & UIImageDataEncodingVector));
}


static inline int   UIImageDataEncodingIsVectorFormat( UIImageDataEncoding encoding)
{
   return( encoding & UIImageDataEncodingVector);
}


typedef UIImageDataEncoding   UIImageDataDetector( struct mulle_data data);

//
// An UIImage is an image loaded from a file or intended to be written into
// a file. It can retain the file data read or set, so in the event
// that UIImage returns fileData it will not compress again.
//
// If you want to load decoded bitmap data, use UIBitmapImage
// directly (see BitmapBytes method) and create an UIImage with it.
//
// UIImage is actually a classcluster. You get either a UIBitmapImage
// or a UISVGImage back (currently). Classcluster subclasses do not gain
// MulleObjCThreadSafe functionality, so you need to mark each subclass with
// it (not making them threadsafe is not an option :P)
//
@interface UIImage : NSObject < MulleObjCThreadSafe, MulleObjCClassCluster>
{
   id                       _fileDataSharingObject;
   struct mulle_data        _fileData;
   struct mulle_allocator   *_fileDataAllocator;
   UIImageDataEncoding      _fileEncoding;

   // MEMO: maybe remember fileUTF8String ?
}

+ (instancetype) imageWithContentsOfFileUTF8String:(char *) s;
+ (instancetype) imageWithFileCData:(struct mulle_data) data
                          allocator:(struct mulle_allocator *) allocator;
+ (instancetype) imageWithFileCData:(struct mulle_data) data
                      sharingObject:(id) sharingObject;

- (instancetype) initWithContentsOfFileUTF8String:(char *) s;

// if allocator is NULL, data will not be freed
// otherwise allocator will be used to free. Use &mulle_allocator_stdlib
// for malloced data
- (instancetype) initWithFileCData:(struct mulle_data) data
                         allocator:(struct mulle_allocator *) allocator;

// data belongs to sharingObject, which will be retained
- (instancetype) initWithFileCData:(struct mulle_data) data
                     sharingObject:(id) sharingObject;



+ (void) addImageDataDetector:(UIImageDataDetector) detector;

- (UIImageDataEncoding) fileEncoding;
- (BOOL) isMultiSample;  // default NO

@end


@interface UIImage( Subclasses)

- (CGSize) size;

@end 


UIImageDataEncoding   UIImageDataEncodingFromCData( struct mulle_data data);
