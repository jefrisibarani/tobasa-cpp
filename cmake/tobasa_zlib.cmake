macro(tobasa_configure_zlib)
   set(TOBASA_ZLIB_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_ZLIB_SYSTEM_FOUND     FALSE)

   if( (TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG) AND 
      NOT TOBASA_USE_PREBUILT_ZLIB AND NOT TOBASA_FORCE_BUILD_ZLIB_FROM_SOURCE)
      if(TOBASA_BUILD_SHARED_LIB)
         set(ZLIB_USE_STATIC_LIBS OFF)
      else()
         set(ZLIB_USE_STATIC_LIBS ON)
      endif()
      find_package(ZLIB ${TOBASA_ZLIB_VERSION_MIN} QUIET)
      if(ZLIB_FOUND)
         set(_TOBASA_ZLIB_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa Zlib ${TOBASA_ZLIB_VERSION_MIN} or newer not found; building ${TOBASA_ZLIB_VERSION} from source")
      endif()
   endif()

   if(TOBASA_USE_PREBUILT_ZLIB AND NOT TOBASA_FORCE_BUILD_ZLIB_FROM_SOURCE)
      message(STATUS "tobasa Using prebuilt Zlib")

      set(TOBASA_ZLIB_INCLUDE_DIRS        ${TOBASA_ZLIB_DIR}/include)
      set(TOBASA_ZLIB_LIBRARIES           optimized ${TOBASA_ZLIB_DIR}/lib/zlib.lib debug ${TOBASA_ZLIB_DIR}/debug/lib/zlibd.lib )
      set(TOBASA_ZLIB_LIBRARIES_OPTIMIZED ${TOBASA_ZLIB_DIR}/lib/zlib.lib)
      set(TOBASA_ZLIB_LIBRARIES_DEBUG     ${TOBASA_ZLIB_DIR}/debug/lib/zlibd.lib)
      set(TOBASA_ZLIB_FOUND               TRUE)
      set(ZLIB_FOUND                      TRUE)
      set(ZLIB_INCLUDE_DIRS               "${TOBASA_ZLIB_INCLUDE_DIRS}")
      set(ZLIB_LIBRARIES                  "${TOBASA_ZLIB_LIBRARIES}")
      if(NOT TARGET ZLIB::ZLIB)
         add_library(ZLIB::ZLIB UNKNOWN IMPORTED GLOBAL)
         set_target_properties(ZLIB::ZLIB PROPERTIES
            IMPORTED_CONFIGURATIONS       "DEBUG;RELEASE"
            IMPORTED_LOCATION_DEBUG       "${TOBASA_ZLIB_DIR}/debug/lib/zlibd.lib"
            IMPORTED_LOCATION_RELEASE     "${TOBASA_ZLIB_DIR}/lib/zlib.lib"
            INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_ZLIB_INCLUDE_DIRS}")
      endif()
      set(ZLIB_INCLUDE_DIR "${TOBASA_ZLIB_INCLUDE_DIRS}")
      set(ZLIB_LIBRARY     ZLIB::ZLIB)
   
   elseif(_TOBASA_ZLIB_SYSTEM_FOUND AND NOT TOBASA_FORCE_BUILD_ZLIB_FROM_SOURCE)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding Zlib with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding Zlib with find_package")
      endif()

      set(TOBASA_ZLIB_INCLUDE_DIRS        "${ZLIB_INCLUDE_DIRS}")
      set(TOBASA_ZLIB_LIBRARIES           ZLIB::ZLIB)
      set(TOBASA_ZLIB_LIBRARIES_OPTIMIZED ZLIB::ZLIB)
      set(TOBASA_ZLIB_LIBRARIES_DEBUG     ZLIB::ZLIB)
      set(TOBASA_ZLIB_FOUND               TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      if(TARGET zlibstatic AND TARGET MINIZIP::minizipstatic)
         set(TOBASA_ZLIB_SOURCE_DIR    "${CMAKE_BINARY_DIR}/_deps/zlib-src")
         set(TOBASA_ZLIB_BINARY_DIR    "${CMAKE_BINARY_DIR}/_deps/zlib-build")
         set(TOBASA_MINIZIP_SOURCE_DIR "${TOBASA_ZLIB_SOURCE_DIR}/contrib/minizip")
      else()
         set_and_save_cmake_pic_state()

         set(ZLIB_BUILD_STATIC    ON  CACHE BOOL "" FORCE)
         set(ZLIB_BUILD_SHARED    OFF CACHE BOOL "" FORCE)
         set(ZLIB_BUILD_TESTING   OFF CACHE BOOL "" FORCE)
         set(ZLIB_BUILD_MINIZIP   ON  CACHE BOOL "" FORCE)
         set(ZLIB_INSTALL         OFF CACHE BOOL "" FORCE)
         set(MINIZIP_ENABLE_BZIP2 OFF CACHE BOOL "" FORCE)

         check_deps_lib_source_archive("zlib" "${TOBASA_ZLIB_VERSION}" _has_zlib_archive _zlib_archive)
         if(_has_zlib_archive)
            message(STATUS "tobasa Using Zlib Archive ${_zlib_archive}")
            extract_deps_lib_source_archive("${_zlib_archive}" "${CMAKE_BINARY_DIR}/_deps/zlib-src" TOBASA_ZLIB_SOURCE_DIR)
            set(TOBASA_ZLIB_BINARY_DIR    "${CMAKE_BINARY_DIR}/_deps/zlib-build")
            set(TOBASA_MINIZIP_SOURCE_DIR "${TOBASA_ZLIB_SOURCE_DIR}/contrib/minizip")

            # patch original CMakeLists.txt
            include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/patches/apply_minizip_patch.cmake")
            add_subdirectory("${TOBASA_ZLIB_SOURCE_DIR}" "${TOBASA_ZLIB_BINARY_DIR}" EXCLUDE_FROM_ALL)
         else()
            message(STATUS "tobasa Fetching Zlib ${TOBASA_ZLIB_VERSION}")
            include(FetchContent)
            FetchContent_Declare(
               zlib
               URL           "https://github.com/madler/zlib/archive/refs/tags/v${TOBASA_ZLIB_VERSION}.tar.gz"
               DOWNLOAD_NAME "zlib-${TOBASA_ZLIB_VERSION}.tar.gz"
               DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            )
            FetchContent_GetProperties(zlib)
            if(NOT zlib_POPULATED)
               FetchContent_Populate(zlib)
            endif()

            set(TOBASA_ZLIB_SOURCE_DIR    "${zlib_SOURCE_DIR}")
            set(TOBASA_ZLIB_BINARY_DIR    "${zlib_BINARY_DIR}")
            set(TOBASA_MINIZIP_SOURCE_DIR "${zlib_SOURCE_DIR}/contrib/minizip")

            # patch original CMakeLists.txt
            include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/patches/apply_minizip_patch.cmake")
            add_subdirectory("${zlib_SOURCE_DIR}" "${zlib_BINARY_DIR}" EXCLUDE_FROM_ALL)
         endif()

         restore_cmake_pic_state()
      endif()

      # copy zlib.h and zconf.h into ${CMAKE_BINARY_DIR}/include
      set(TOBASA_ZLIB_INCLUDE_OUTPUT_DIR  "${CMAKE_BINARY_DIR}/include")
      set(TOBASA_ZLIB_HEADER              "${TOBASA_ZLIB_SOURCE_DIR}/zlib.h")
      set(TOBASA_ZCONF_HEADER             "${TOBASA_ZLIB_BINARY_DIR}/zconf.h")

      if(NOT EXISTS "${TOBASA_ZLIB_HEADER}")
         message(FATAL_ERROR "Zlib header not found: ${TOBASA_ZLIB_HEADER}")
      endif()
      if(NOT EXISTS "${TOBASA_ZCONF_HEADER}")
         message(FATAL_ERROR "Generated zconf.h not found: ${TOBASA_ZCONF_HEADER}")
      endif()

      file(MAKE_DIRECTORY "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}" )
      configure_file("${TOBASA_ZLIB_HEADER}"    "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}/zlib.h"   COPYONLY)
      configure_file("${TOBASA_ZCONF_HEADER}"   "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}/zconf.h"  COPYONLY)

      message(STATUS "tobasa Copied zlib headers to ${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}")

      # ------------------------------------------------------------------------
      set(ZLIB_FOUND               TRUE)
      set(ZLIB_LIBRARIES           "ZLIB::ZLIB")
      set(ZLIB_INCLUDE_DIRS        "${TOBASA_ZLIB_SOURCE_DIR}" "${TOBASA_ZLIB_BINARY_DIR}")
      set(ZLIB_INCLUDE_DIR         "${TOBASA_ZLIB_SOURCE_DIR}")
      if(NOT TARGET ZLIB::ZLIB)
         if(NOT TARGET zlibstatic)
            message(FATAL_ERROR "tobasa Zlib source build did not create target zlibstatic")
         endif()
         add_library(ZLIB::ZLIB INTERFACE IMPORTED GLOBAL)
         set_target_properties(ZLIB::ZLIB PROPERTIES
            INTERFACE_LINK_LIBRARIES ZLIB::ZLIBSTATIC
            INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_ZLIB_INCLUDE_DIRS}")
      endif()
      set(ZLIB_LIBRARY ZLIB::ZLIB)
      set(MINIZIP_LIBRARIES        "MINIZIP::minizipstatic")
      set(MINIZIP_INCLUDE_DIRS     "${TOBASA_MINIZIP_SOURCE_DIR}")
      set(TOBASA_ZLIB_INCLUDE_DIRS "${ZLIB_INCLUDE_DIRS}")
      set(TOBASA_ZLIB_LIBRARIES    "${ZLIB_LIBRARIES}")
      set(TOBASA_ZLIB_FOUND        ${ZLIB_FOUND})

      set(TOBASA_ZLIB_LIBRARIES_OPTIMIZED ${ZLIB_LIBRARIES})
      set(TOBASA_ZLIB_LIBRARIES_DEBUG     ${ZLIB_LIBRARIES})

      set(TOBASA_ZLIB_BUILT_FROM_SOURCE TRUE)
   endif()

   message(STATUS "tobasa Zlib include dirs        : ${TOBASA_ZLIB_INCLUDE_DIRS}")
   message(STATUS "tobasa Zlib libraries           : ${TOBASA_ZLIB_LIBRARIES}")

   tbrecord_configure_dependency("ZLIB" "${TOBASA_ZLIB_VERSION}" "${ZLIB_VERSION_STRING}" "${_TOBASA_ZLIB_SYSTEM_FOUND}" "${TOBASA_ZLIB_BUILT_FROM_SOURCE}" "${TOBASA_USE_PREBUILT_ZLIB}" "OFF")

endmacro()