#define MULLE_IMAGE_VERSION  ((0 << 20) | (0 << 8) | 1)

#import "import.h"

#import "_MulleImage-export.h"

// we don't expose those
// #import "_MulleImage-provide.h"


//                            .------------.
//                            | CGDrawable |--------.
//                            '------------'        |
//                                   |              |
//                                   |              |
//                                   |              |
//                                   |              |
//                                   |              |
//                                   |              |
//                                   |              |
//            .------------------.   |              |
//            | CGBitmapDrawable |<--'              |
//            '------------------'                  |
//                      ^                           |
//                      |                           |
//                      |                           |
//                      |                           |
//                      |                           v
//                      |                 .------------------.
//                      |             .-->| CGVectorDrawable |
//            .------------------.    |   '------------------'
//        .-->| MulleBitmapImage |    |
//        |   '------------------'    |
//        |                           |
//        |                           |
//        |                           |
//   .---------.              .---------------.
//   | UIImage |------------->| UISVGImage |
//   '---------'              '---------------'
