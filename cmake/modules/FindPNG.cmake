include(FindPackageHandleStandardArgs)

set(_PNG_ROOT_HINTS
   "${TOBASA_PNG_DIR}"
   "${PNG_DIR}"
   "${PNG_ROOT}")

find_path(PNG_INCLUDE_DIR
   NAMES png.h
   HINTS ${_PNG_ROOT_HINTS}
   PATH_SUFFIXES include)

## tobasa built libpng from source
if(TARGET png_static)
   if(NOT TARGET PNG::PNG)
      add_library(PNG::PNG INTERFACE IMPORTED)
      set_target_properties(PNG::PNG PROPERTIES
         INTERFACE_LINK_LIBRARIES png_static)
   endif()

   set(PNG_FOUND TRUE)
   set(PNG_LIBRARY PNG::PNG)
   set(PNG_LIBRARIES PNG::PNG)
   set(PNG_INCLUDE_DIRS "${TOBASA_PNG_INCLUDE_DIRS}")
   set(PNG_PNG_INCLUDE_DIR "${TOBASA_PNG_INCLUDE_DIRS}")

   return()
endif()


find_library(PNG_LIBRARY_DEBUG
   NAMES libpng_d libpngd pngd
   HINTS ${_PNG_ROOT_HINTS}
   PATH_SUFFIXES debug/lib lib)

find_library(PNG_LIBRARY_RELEASE
   NAMES libpng_o libpng libpng16 png
   HINTS ${_PNG_ROOT_HINTS}
   PATH_SUFFIXES lib)

if(PNG_LIBRARY_RELEASE)
   set(PNG_LIBRARY "${PNG_LIBRARY_RELEASE}")
elseif(PNG_LIBRARY_DEBUG)
   set(PNG_LIBRARY "${PNG_LIBRARY_DEBUG}")
endif()

find_package_handle_standard_args(PNG
   REQUIRED_VARS PNG_INCLUDE_DIR PNG_LIBRARY)

if(PNG_FOUND)
   set(PNG_INCLUDE_DIRS "${PNG_INCLUDE_DIR}")
   set(PNG_PNG_INCLUDE_DIR "${PNG_INCLUDE_DIR}")
   set(PNG_LIBRARIES "${PNG_LIBRARY}")

   if(NOT TARGET PNG::PNG)
      add_library(PNG::PNG UNKNOWN IMPORTED)
      set_target_properties(PNG::PNG PROPERTIES
         INTERFACE_INCLUDE_DIRECTORIES "${PNG_INCLUDE_DIR}")

      if(PNG_LIBRARY_DEBUG AND PNG_LIBRARY_RELEASE)
         set_property(TARGET PNG::PNG APPEND PROPERTY
            IMPORTED_CONFIGURATIONS DEBUG)
         set_property(TARGET PNG::PNG APPEND PROPERTY
            IMPORTED_CONFIGURATIONS RELEASE)
         set_target_properties(PNG::PNG PROPERTIES
            IMPORTED_LOCATION_DEBUG "${PNG_LIBRARY_DEBUG}"
            IMPORTED_LOCATION_RELEASE "${PNG_LIBRARY_RELEASE}")
      else()
         set_target_properties(PNG::PNG PROPERTIES
            IMPORTED_LOCATION "${PNG_LIBRARY}")
      endif()
   endif()
endif()

mark_as_advanced(
   PNG_INCLUDE_DIR
   PNG_LIBRARY_DEBUG
   PNG_LIBRARY_RELEASE)
