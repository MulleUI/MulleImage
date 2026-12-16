## 0.1.0







* header-only (INTERFACE) libraries no longer leave stale compile/link targets behind, so callers can detect them and skip personalization that would fail
* dependency resolution is skipped outside the link phase, fixing `"MULLE__FOO__LIBRARY` was not found" aborts in parallel multi-phase crafts




* the bundled `nanosvg/` third-party sources are no longer tracked; the SVG parser is now supplied as an external dependency


feature: update bundled `stb_image_write` to v1.19 with strided write APIs

* new ``_strided`` writers for BMP, TGA, HDR and JPEG accept an explicit byte stride between rows
* matching ``_strided_to_func`` callback variants for custom output
* PNG stride arguments are now ``ptrdiff_t`` instead of `int` **BREAKING** (source-compatible for existing callers)
* writers validate dimensions and guard against size overflow, returning 0 on invalid input
* HDR writer now supports 1/2-component data and clamps infinite values



* new BRAIN.md manifest and TOC.md index describing the howto corpus
* coder, debugger, and verifier howto bundles now summarize their scope
* howto local references point at the generated API TOC path (`asset/dox/api/toc/index.md`)



* BMP and PNG writers now normalize the source image to straight-alpha RGBA before encoding, so images with ARGB/ABGR channel order, premultiplied alpha or a flipped orientation are written with correct colors
* PNG writer no longer rejects images that are not already in RGBA byte order
* fully-transparent detection now uses the actual alpha channel position, fixing the check for ARGB/ABGR and float-based images


### 0.0.3

Various small improvements

### 0.0.2





* rewritten README with project overview, usage example, and doc links
* added BSD license headers to all public headers and implementation files
* reorganized API documentation under asset/dox/api/toc

### 0.0.1

Various small improvements
