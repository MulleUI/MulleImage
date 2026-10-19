# MulleImage

#### Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.

This library defines `UIImage`, the base class for images in MulleUI, and
provides the image file formats. `UIImage` subclasses are `UIBitmapImage`
(which holds pixels and can scale itself) and `UISVGImage`. Bitmap images can
be read from and written to PNG, BMP, JPG and GIF files.



| Release Version                                       | Release Notes  | AI Documentation
|-------------------------------------------------------|----------------|---------------
| ![Mulle kybernetiK tag](https://img.shields.io/github/tag/MulleUI/MulleImage.svg) [![Build Status](https://github.com/MulleUI/MulleImage/workflows/CI/badge.svg)](//github.com/MulleUI/MulleImage/actions) | [RELEASENOTES](RELEASENOTES.md) | [DeepWiki for MulleImage](https://deepwiki.com/MulleUI/MulleImage)




## Documentation & Guides

* [API Summary](asset/dox/api/toc)
* [Coder Guide](asset/howto/coder/mulle-image)
* [Debugger Guide](asset/howto/debugger/mulle-image)
* [Verifier Guide](asset/howto/verifier/mulle-image)

## Usage

Load an image from disk and scale it. `UIImage` knows its `fileEncoding` and
`size`; the concrete `UIBitmapImage` can rescale its pixels and write itself
out again:

``` objc
#import <MulleImage/MulleImage.h>

int  main( void)
{
   UIImage        *image;
   UIBitmapImage  *scaled;

   image = [UIImage imageWithContentsOfFileUTF8String:"parrot.png"];
   if( ! image)
      return( 1);

   fprintf( stderr, "loaded %g x %g\n",
                   [image size].width,
                   [image size].height);

   if( ![image isKindOfClass:[UIBitmapImage class]])
      return( 1);

   scaled = [(UIBitmapImage *) image bitmapImageForBitmapInfo:CGBitmapInfoMakeWHRGBABytes( 100, 100)
                                                   allocator:NULL];
   if( scaled)
      [scaled writeToPNGUTF8String:"parrot-100.png"];

   return( 0);
}
```


### You are here

![Overview](overview.dot.svg)





## Add





### Add MulleImage as a cmake subproject

In your code include its header:

``` c
#include <MulleImage/MulleImage.h>
```

Add MulleImage and its dependencies to your `CMakeLists.txt` with
[FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html):

``` cmake
include( FetchContent)

include_directories( SYSTEM "${CMAKE_BINARY_DIR}/include")

set( MULLEOBJC_TAG "master" CACHE STRING "branch or tag to fetch MulleObjC from")

FetchContent_Declare( MULLEOBJC
   GIT_REPOSITORY https://github.com/mulle-objc/MulleObjC.git
   GIT_TAG        "${MULLEOBJC_TAG}")
FetchContent_MakeAvailable( MULLEOBJC)

set( MULLE__GFX_TAG "master" CACHE STRING "branch or tag to fetch mulle-gfx from")

FetchContent_Declare( MULLE__GFX
   GIT_REPOSITORY https://github.com/mulle-gfx/mulle-gfx.git
   GIT_TAG        "${MULLE__GFX_TAG}")
FetchContent_MakeAvailable( MULLE__GFX)

set( MULLE__OBJC__TOOLS_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-tools from")

FetchContent_Declare( MULLE__OBJC__TOOLS
   GIT_REPOSITORY https://github.com/mulle-objc/mulle-objc-tools.git
   GIT_TAG        "${MULLE__OBJC__TOOLS_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__TOOLS)

set( MULLEIMAGE_TAG "master" CACHE STRING "branch or tag to fetch MulleImage from")

FetchContent_Declare( MULLEIMAGE
   GIT_REPOSITORY https://github.com/MulleUI/MulleImage.git
   GIT_TAG        "${MULLEIMAGE_TAG}")
FetchContent_MakeAvailable( MULLEIMAGE)

target_link_libraries( ${PROJECT_NAME} PUBLIC MulleImage)
```

Or add to your mulle-sde project with:

``` sh
mulle-sde add github:MulleUI/MulleImage
```

## Install

Use [mulle-sde](//github.com/mulle-sde) to build and install MulleImage and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleImage/archive/latest.tar.gz
```

### Manual Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleObjC](https://github.com/mulle-objc/MulleObjC)             | 💎 A collection of Objective-C root classes for mulle-objc
| [mulle-gfx](https://github.com/mulle-gfx/mulle-gfx)             | 🧰 The amalgamated mulle-gfx libraries
| [mulle-objc-tools](https://github.com/mulle-objc/mulle-objc-tools)             | 📒 Lists mulle-objc runtime information contained in executables.

Download the latest [tar](https://github.com/MulleUI/MulleImage/archive/refs/tags/latest.tar.gz) or [zip](https://github.com/MulleUI/MulleImage/archive/refs/tags/latest.zip) archive and unpack it.

Install **MulleImage** into `/usr/local` with [cmake](https://cmake.org):

``` sh
PREFIX_DIR="/usr/local"
cmake -B build                               \
      -DMULLE_SDK_PATH="${PREFIX_DIR}"       \
      -DCMAKE_INSTALL_PREFIX="${PREFIX_DIR}" \
      -DCMAKE_PREFIX_PATH="${PREFIX_DIR}"    \
      -DCMAKE_BUILD_TYPE=Release &&
cmake --build build --config Release &&
cmake --install build --config Release
```


## Author

[Nat!](https://mulle-kybernetik.com/weblog) for Mulle kybernetiK  



