//
//  UISVGImage.m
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
#import "UISVGImage.h"

#import "import-private.h"

#define NANOSVG_IMPLEMENTATION

#import "nanosvg.h"
#import <errno.h>
#import <stdio.h>


/*
 * the nsvg parser modifies the data and needs a trailing zero.
 * SVG text read from a file will not have this zero. Also for
 * UITextView we want to keep the SVG text intact. Therefore
 * always operate on a copy of the incoming data for parsing
 */

@implementation UISVGImage

static const struct mulle_allocator   nsvgAllocator;


+ (instancetype) newWithFileCData:(struct mulle_data) data
                     sharingObject:(id) sharingObject
                         allocator:(struct mulle_allocator *) allocator
{
   UISVGImage   *obj;
   NSVGimage    *image;
   BOOL         hasZero;
   char         *tmp;

   if( ! data.bytes || ! data.length)
   {
      errno = EINVAL;
      return( nil);
   }

   // must be 0 terminated
   hasZero = ! ((char *) data.bytes)[ data.length - 1];

   tmp = mulle_malloc( data.length + (hasZero ? 0 : 1));
   memcpy( tmp, data.bytes, data.length);
   if( ! hasZero)
      tmp[ data.length] = 0;

   // parser is destructive, so we give it a copy
   image = nsvgParse( tmp, "px", 96.0);   // make this flexible
   mulle_free( tmp);

   // check that parser sets errno again
   if( ! image)
   {
//      errno = EACCESS;
      return( nil);
   }

   obj = [self new];
   obj->_fileDataSharingObject = [sharingObject retain];
   obj->_fileData              = data;
   obj->_fileDataAllocator     = allocator;
   obj->_fileEncoding          = UIImageDataEncodingSVG;
   obj->_allocator             = (void *) &nsvgAllocator;
   obj->_NSVGImage             = image;

   return( obj);
}


- (instancetype) initWithNSVGImage:(struct NSVGimage *) image
                         allocator:(struct mulle_allocator *) allocator
{
   if( ! image)
   {
      [self release];
      return( nil);
   }

   _NSVGImage = image;
   _allocator = allocator;
   return( self);
}


- (void) dealloc
{
   if( _allocator == &nsvgAllocator)
      nsvgDelete( _NSVGImage);
   [super dealloc];
}


- (CGSize) size
{
   CGSize   size;

   size.width  = _NSVGImage->width;
   size.height = _NSVGImage->height;

#if DEBUG
   fprintf( stderr, "%s size= %.1f,%.1f\n",
                     __PRETTY_FUNCTION__,
                     size.width,
                     size.height);
#endif
   return( size);
}


- (CGRect) bounds
{
	NSVGshape   *shape;
   CGRect      bounds;
   CGRect      box;
   CGFloat     overdraw;

   bounds = CGRectZero;

	for( shape = _NSVGImage->shapes; shape != NULL; shape = shape->next)
	{
	   if( ! (shape->flags & NSVG_FLAGS_VISIBLE))
   	   continue;

      overdraw        = shape->strokeWidth / 2.0;
      box.origin.x    = shape->bounds[ 0] - overdraw;
      box.origin.y    = shape->bounds[ 1] - overdraw;
      box.size.width  = shape->bounds[ 2] - shape->bounds[ 0] + 1 + shape->strokeWidth;
      box.size.height = shape->bounds[ 3] - shape->bounds[ 1] + 1 + shape->strokeWidth;
#if 0
      fprintf( stderr, "+ %.1f,%.1f,%.1f,%.1f\n",
                        box.origin.x,
                        box.origin.y,
                        box.size.width,
                        box.size.height);
#endif
      bounds = CGRectUnion( bounds, box);
   }
#if 0
   fprintf( stderr, "visibleBounds= %.1f,%.1f,%.1f,%.1f\n",
                     bounds.origin.x,
                     bounds.origin.y,
                     bounds.size.width,
                     bounds.size.height);
#endif
   return( bounds);
}

@end
