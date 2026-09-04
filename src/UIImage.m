//
//  UIImage.m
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
#define _XOPEN_SOURCE 700

#import "UIImage.h"

#import "UISVGImage.h"
#import "UIBitmapImage.h"

#import "import-private.h"

#include <unistd.h>  // for ssize_t
#include <fcntl.h>  // for ssize_t
#include <sys/stat.h>
#include <sys/types.h>


static UIImageDataEncoding  png_detector( struct mulle_data data)
{
   // https://en.wikipedia.org/wiki/Portable_Network_Graphics
   static uint8_t   png_header[] = { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0xA };

   if( data.length > sizeof( png_header) &&
      ! memcmp( data.bytes, png_header, sizeof( png_header)))
   {
      return( UIImageDataEncodingPNG);
   }
   return( UIImageDataEncodingUnknown);
}


static UIImageDataEncoding   svg_detector( struct mulle_data data)
{
   struct mulle_data    header;
   void                 *found;

   if( data.length >= 40)
   {
      if( ! strncmp( data.bytes, "<svg", 4))
         return( UIImageDataEncodingSVG);

      if( ! strncmp( data.bytes, "<?xml", 5))
      {
         header = mulle_data_subdata( data,
                                      mulle_range_make( 0, data.length > 512 ? 512 : data.length));
         found  = mulle_data_search_data( header, mulle_data_make( "<svg", 4));
         if( found)
            return( UIImageDataEncodingSVG);
      }
   }
   return( UIImageDataEncodingUnknown);
}

static UIImageDataEncoding   jpg_detector( struct mulle_data data)
{
   uint8_t          *start;
   uint8_t          *end;
   uint8_t          *sentinel;

   start = data.bytes;
   end   = &start[ data.length];

   if( data.length < 100)
      return( UIImageDataEncodingUnknown);
   if( start[ 0] != 0xFF || start[ 1] != 0xD8)
      return( UIImageDataEncodingUnknown);

   // also check end
   sentinel = start + 2;
   // some (?) JPGs have a bit of garbage behind the end marker
   // like a linefeed, doesnt seem to faze most JPG readers
   while( end > sentinel)
   {
      if( end[ -1] == 0xD9)
      {
         if( end[ -2] == 0xFF)
            return( UIImageDataEncodingJPG);
         break;
      }
      --end;
   }
   return( UIImageDataEncodingUnknown);
}

static UIImageDataEncoding   bmp_detector( struct mulle_data data)
{
   uint8_t   *start;

   start = data.bytes;

   if( data.length >= 32)
   {
      if( start[ 0] == 'B' && start[ 1] == 'M')
         return( UIImageDataEncodingBMP);
   }
   return( UIImageDataEncodingUnknown);
}


#pragma clang diagnostic ignored "-Wprotocol"


@implementation UIImage

struct decoder_entry
{
   UIImageDataDetector   *detector;  // function pointer, so wrap in struct for oneriness
};


static struct
{
   mulle_thread_mutex_t       _lock;
   struct mulle__structarray  _detectors;
   struct mulle__pointermap   _encodingMap;
} ClassStatic;


+ (void) load
{
   struct mulle_allocator  *allocator;
   struct decoder_entry    entry;

   mulle_thread_mutex_init( &ClassStatic._lock);

   allocator = MulleObjCClassGetAllocator( self);

   _mulle__structarray_init( &ClassStatic._detectors,
                             sizeof( struct decoder_entry),
                             alignof( struct decoder_entry),
                             16,
                             allocator);
   _mulle__pointermap_init( &ClassStatic._encodingMap,
                            16,
                            allocator);

   entry.detector = png_detector;
   _mulle__structarray_add( &ClassStatic._detectors, &entry, allocator);
   entry.detector = svg_detector;
   _mulle__structarray_add( &ClassStatic._detectors, &entry, allocator);
   entry.detector = jpg_detector;
   _mulle__structarray_add( &ClassStatic._detectors, &entry, allocator);
   entry.detector = bmp_detector;
   _mulle__structarray_add( &ClassStatic._detectors, &entry, allocator);
}


+ (void) unload
{
   struct mulle_allocator  *allocator;

   allocator = MulleObjCClassGetAllocator( self);

   _mulle__structarray_done( &ClassStatic._detectors, allocator);
   _mulle__pointermap_done( &ClassStatic._encodingMap, allocator);

   mulle_thread_mutex_done( &ClassStatic._lock);
}


+ (void) addImageDataDetector:(UIImageDataDetector) detector
{
   struct decoder_entry     entry;
   struct mulle_allocator   *allocator;

   if( ! detector)
      return;

   allocator = MulleObjCInstanceGetAllocator( self);
   entry.detector = detector;

   mulle_thread_mutex_do( ClassStatic._lock)
   {
      _mulle__structarray_add( &ClassStatic._detectors, &entry, allocator);
   }
}


UIImageDataEncoding   UIImageDataEncodingFromCData( struct mulle_data data)
{
   struct decoder_entry  *entry;
   UIImageDataEncoding   encoding;

   mulle_thread_mutex_do( ClassStatic._lock)
   {
      encoding = UIImageDataEncodingUnknown;
      mulle__structarray_for( &ClassStatic._detectors, entry)
      {
         encoding = (*entry->detector)( data);
         if( encoding != UIImageDataEncodingUnknown)
            break;
      }
   }
   return( encoding);
}



+ (void) registerClass:(Class) cls
        forDataEncoding:(UIImageDataEncoding) encoding
{
   struct mulle_allocator   *allocator;

   allocator = MulleObjCInstanceGetAllocator( self);
   mulle_thread_mutex_do( ClassStatic._lock)
   {
      mulle__pointermap_set( &ClassStatic._encodingMap,
                             (void *) encoding,
                             cls,
                             allocator);
   }
}


+ (Class) classForDataEncoding:(UIImageDataEncoding) encoding
{
   Class    cls;

   mulle_thread_mutex_do( ClassStatic._lock)
   {
      cls = mulle__pointermap_get( &ClassStatic._encodingMap, (void *) encoding);
   }
   if( cls)
      return( cls);

   switch( encoding)
   {
   case UIImageDataEncodingBMP :
   case UIImageDataEncodingJPG :
   case UIImageDataEncodingPNG : return( [UIBitmapImage class]);
   case UIImageDataEncodingSVG : return( [UISVGImage class]);
   default                     : return( nil);
   }
}


+ (instancetype) imageWithFileCData:(struct mulle_data) data
                          allocator:(struct mulle_allocator *) allocator
{
   UIImage *obj;

   obj = [self alloc];
   obj = [obj initWithFileCData:data
                      allocator:allocator];
   obj = [obj autorelease];
   return(obj);
}


+ (instancetype) imageWithFileCData:(struct mulle_data) data
                      sharingObject:(id) sharingObject
{
   UIImage *obj;

   obj = [self alloc];
   obj = [obj initWithFileCData:data
                  sharingObject:sharingObject];
   obj = [obj autorelease];
   return(obj);
}


+ (instancetype) imageWithContentsOfFileUTF8String:(char *) s
{
   UIImage *obj;

   obj = [self alloc];
   obj = [obj initWithContentsOfFileUTF8String:s];
   obj = [obj autorelease];
   return(obj);
}


- (instancetype) initWithFileCData:(struct mulle_data) data
                     sharingObject:(id) sharingObject
                         allocator:(struct mulle_allocator *) allocator
{
   // currently hardcoded: future plugin architecture for subclasses
   // don't have NSNotificationCenter here yet
   UIImageDataEncoding   encoding;
   Class                 cls;

   encoding = UIImageDataEncodingFromCData( data);
   if( encoding == UIImageDataEncodingUnknown)
   {
      mulle_fprintf( stderr, "Can't figure out data format for image\n");
      [self release];
      return( nil);
   }

   cls = [[self class] classForDataEncoding:encoding];
   // TODO: rename to UIVectorImage
   return( [cls newWithFileCData:data
                   sharingObject:sharingObject
                       allocator:allocator]);
}


- (instancetype) initWithFileCData:(struct mulle_data) data
                         allocator:(struct mulle_allocator *) allocator
{
   return( [self initWithFileCData:data
                     sharingObject:nil
                         allocator:allocator]);
}


- (instancetype) initWithFileCData:(struct mulle_data) data
                     sharingObject:(id) sharingObject
{
   return( [self initWithFileCData:data
                     sharingObject:sharingObject
                         allocator:NULL]);
}



// MEMO: progressive image loading
//
- (struct mulle_data) _dataContentsOfPipeDescriptor:(int) fd
{
   struct mulle_allocator   *allocator;
   char                     *buf;
   ssize_t                  actual_len;
   struct mulle_data        data;

   allocator = MulleObjCInstanceGetAllocator( self);
   mulle_buffer_do_allocator( buffer, allocator)
   {
      for(;;)
      {
         buf        = mulle_buffer_guarantee( buffer, 0x1000);
         actual_len = read( fd, buf, 0x1000);
         if( actual_len == 0)
         {
            data = mulle_buffer_extract_data( buffer);
            // EOF
            break;
         }
         if( actual_len == -1)
         {
            // some error happened
            data = mulle_data_make_empty();
            break;
         }
         mulle_buffer_advance( buffer, actual_len);
      }
   }

   return( data);
}


- (instancetype) initWithContentsOfFileUTF8String:(char *) filename
{
   FILE                     *fp;
   ssize_t                  actual_length;
   struct mulle_data        data;
   struct mulle_allocator   *allocator;

   // TODO: need to use system encoding here
   fp = fopen( filename, "r");
   if( ! fp)
   {
//      [self release];  // classcluster, not needed
      return( nil);
   }

   allocator = MulleObjCInstanceGetAllocator( self);
   // a pipe can't seek
   if( fseek( fp, 0, SEEK_END) != -1)
   {
      data.length   = ftell( fp);
      fseek( fp, 0, SEEK_SET);
      data.bytes    = mulle_allocator_malloc( allocator, data.length);
      actual_length = fread( data.bytes, 1, data.length, fp);
      fclose( fp);

      if( actual_length != data.length)
      {
//      [self release];  // classcluster, not needed
         return( nil);
      }
   }
   else  // read from pipe)
   {
      data = [self _dataContentsOfPipeDescriptor:fileno( fp)];
      fclose( fp);
      if( ! data.bytes)
         return( nil);
   }

   return( [self initWithFileCData:data
                     sharingObject:nil
                         allocator:allocator]);
}


- (void) dealloc
{
   [_fileDataSharingObject release];
   if( _fileDataAllocator)
      mulle_allocator_free( _fileDataAllocator, _fileData.bytes);

   [super dealloc];
}


- (UIImageDataEncoding) fileEncoding
{
   return( _fileEncoding);
}


- (BOOL) isMultiSample
{
   return( NO);
}


@end

