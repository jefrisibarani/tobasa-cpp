
include(FindPackageHandleStandardArgs)

find_path(NGHTTP2_INCLUDE_DIR
   NAMES nghttp2/nghttp2.h)

find_library(NGHTTP2_LIBRARY
   NAMES nghttp2)

if(NGHTTP2_INCLUDE_DIR AND
   EXISTS "${NGHTTP2_INCLUDE_DIR}/nghttp2/nghttp2ver.h")
   file(STRINGS "${NGHTTP2_INCLUDE_DIR}/nghttp2/nghttp2ver.h"
      _nghttp2_version_line
      REGEX "^#define[ \t]+NGHTTP2_VERSION[ \t]+\"[0-9.]+\"")
   if(_nghttp2_version_line)
      string(REGEX REPLACE
         "^#define[ \t]+NGHTTP2_VERSION[ \t]+\"([0-9.]+)\".*"
         "\\1" NGHTTP2_VERSION "${_nghttp2_version_line}")
   endif()
endif()

find_package_handle_standard_args(NGHTTP2
   REQUIRED_VARS
      NGHTTP2_INCLUDE_DIR
      NGHTTP2_LIBRARY
   VERSION_VAR NGHTTP2_VERSION
)

if(NGHTTP2_FOUND AND NOT TARGET NGHTTP2::NGHTTP2)
   add_library(NGHTTP2::NGHTTP2 UNKNOWN IMPORTED)

   set_target_properties(NGHTTP2::NGHTTP2 PROPERTIES
      IMPORTED_LOCATION "${NGHTTP2_LIBRARY}"
      INTERFACE_INCLUDE_DIRECTORIES "${NGHTTP2_INCLUDE_DIR}")
endif()

mark_as_advanced(
   NGHTTP2_INCLUDE_DIR
   NGHTTP2_LIBRARY)
