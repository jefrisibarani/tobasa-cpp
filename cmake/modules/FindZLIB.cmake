include(FindPackageHandleStandardArgs)

set(_ZLIB_ROOT_HINTS
   "${TOBASA_ZLIB_DIR}"
   "${ZLIB_DIR}"
   "${ZLIB_ROOT}")

# tobasa built zlib from source
if(ZLIB_FOUND AND ZLIB_INCLUDE_DIRS AND ZLIB_LIBRARIES)
   message(STATUS "Using ZLIB configuration provided by parent project")
   if(NOT TARGET ZLIB::ZLIB)
      if(TARGET ZLIB::ZLIBSTATIC)
         add_library(ZLIB::ZLIB INTERFACE IMPORTED)
         set_target_properties(ZLIB::ZLIB PROPERTIES
            INTERFACE_LINK_LIBRARIES ZLIB::ZLIBSTATIC
            INTERFACE_INCLUDE_DIRECTORIES "${ZLIB_INCLUDE_DIRS}"
         )
      else()
         add_library(ZLIB::ZLIB INTERFACE IMPORTED)
         set_target_properties(ZLIB::ZLIB PROPERTIES
            INTERFACE_LINK_LIBRARIES "${ZLIB_LIBRARIES}"
            INTERFACE_INCLUDE_DIRECTORIES "${ZLIB_INCLUDE_DIRS}"
         )
      endif()
   endif()
   return()
endif()

# tobasa built zlib from source
if(TARGET ZLIB::ZLIBSTATIC OR TARGET zlibstatic)
   if(NOT TARGET ZLIB::ZLIB)
      add_library(ZLIB::ZLIB INTERFACE IMPORTED)

      if(TARGET ZLIB::ZLIBSTATIC)
         set_target_properties(ZLIB::ZLIB PROPERTIES
            INTERFACE_LINK_LIBRARIES ZLIB::ZLIBSTATIC)
      else()
         set_target_properties(ZLIB::ZLIB PROPERTIES
            INTERFACE_LINK_LIBRARIES zlibstatic)
      endif()
   endif()

   set(ZLIB_FOUND TRUE)
   set(ZLIB_LIBRARY ZLIB::ZLIB)
   set(ZLIB_LIBRARIES ZLIB::ZLIB)
   set(ZLIB_INCLUDE_DIRS "${TOBASA_ZLIB_INCLUDE_DIRS}")

   return()
endif()

find_path(ZLIB_INCLUDE_DIR
   NAMES zlib.h
   HINTS ${_ZLIB_ROOT_HINTS}
   PATH_SUFFIXES include)

find_library(ZLIB_LIBRARY_DEBUG
   NAMES zlib_d zlibd zlib z
   HINTS ${_ZLIB_ROOT_HINTS}
   PATH_SUFFIXES debug/lib lib)

find_library(ZLIB_LIBRARY_RELEASE
   NAMES zlib_o zlib zlibstatic z
   HINTS ${_ZLIB_ROOT_HINTS}
   PATH_SUFFIXES lib)

if(ZLIB_LIBRARY_RELEASE)
   set(ZLIB_LIBRARY "${ZLIB_LIBRARY_RELEASE}")
elseif(ZLIB_LIBRARY_DEBUG)
   set(ZLIB_LIBRARY "${ZLIB_LIBRARY_DEBUG}")
endif()

find_package_handle_standard_args(ZLIB
   REQUIRED_VARS ZLIB_INCLUDE_DIR ZLIB_LIBRARY)

if(ZLIB_FOUND)
   set(ZLIB_INCLUDE_DIRS "${ZLIB_INCLUDE_DIR}")
   set(ZLIB_LIBRARIES "${ZLIB_LIBRARY}")

   if(NOT TARGET ZLIB::ZLIB)
      add_library(ZLIB::ZLIB UNKNOWN IMPORTED)
      set_target_properties(ZLIB::ZLIB PROPERTIES
         INTERFACE_INCLUDE_DIRECTORIES "${ZLIB_INCLUDE_DIR}")

      if(ZLIB_LIBRARY_DEBUG AND ZLIB_LIBRARY_RELEASE)
         set_property(TARGET ZLIB::ZLIB APPEND PROPERTY
            IMPORTED_CONFIGURATIONS DEBUG)
         set_property(TARGET ZLIB::ZLIB APPEND PROPERTY
            IMPORTED_CONFIGURATIONS RELEASE)
         set_target_properties(ZLIB::ZLIB PROPERTIES
            IMPORTED_LOCATION_DEBUG "${ZLIB_LIBRARY_DEBUG}"
            IMPORTED_LOCATION_RELEASE "${ZLIB_LIBRARY_RELEASE}")
      else()
         set_target_properties(ZLIB::ZLIB PROPERTIES
            IMPORTED_LOCATION "${ZLIB_LIBRARY}")
      endif()
   endif()
endif()

mark_as_advanced(
   ZLIB_INCLUDE_DIR
   ZLIB_LIBRARY_DEBUG
   ZLIB_LIBRARY_RELEASE)
