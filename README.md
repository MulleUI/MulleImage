# MulleImage

#### 📸 MulleImage defines UIImage and provides some image file formats


# 📸 MulleUIImage

#### 📸 MulleUIImage defines UIImage and provides some image file formats





| Release Version                                       | Release Notes  | AI Documentation
|-------------------------------------------------------|----------------|---------------
| ![Mulle kybernetiK tag](https://img.shields.io/github/tag/MulleUI/MulleImage.svg) [![Build Status](https://github.com/MulleUI/MulleImage/workflows/CI/badge.svg)](//github.com/MulleUI/MulleImage/actions) | [RELEASENOTES](RELEASENOTES.md) | [DeepWiki for MulleImage](https://deepwiki.com/MulleUI/MulleImage)






### You are here

![Overview](overview.dot.svg)





## Add

Use [mulle-sde](//github.com/mulle-sde) to add MulleImage to your project:

``` sh
mulle-sde add github:MulleUI/MulleImage
```

To only add the sources of MulleImage with dependency
sources use [clib](https://github.com/clibs/clib):


``` sh
clib install --out src/MulleUI MulleUI/MulleImage
```

Add `-isystem src/MulleUI` to your `CFLAGS` and compile all the sources that were downloaded with your project.


## Install

Use [mulle-sde](//github.com/mulle-sde) to build and install MulleImage and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleImage/archive/latest.tar.gz
```

### Legacy Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleObjC](https://github.com/mulle-objc/MulleObjC)             | 💎 A collection of Objective-C root classes for mulle-objc
| [mulle-gfx](https://github.com/mulle-gfx/mulle-gfx)             | 
| [mulle-objc-list](https://github.com/mulle-objc/mulle-objc-list)             | 📒 Lists mulle-objc runtime information contained in executables.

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



