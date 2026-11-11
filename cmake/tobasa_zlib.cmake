macro(tobasa_configure_zlib)

   set(ZLIB_VERSION_TAG "v1.3.2")
   set(TOBASA_ZLIB_BUILT_FROM_SOURCE FALSE)

   check_cmake_project("${TOBASA_EXTERNAL_DEPS_DIR}/zlib" "${ZLIB_VERSION_TAG}" _has_bundled_zlib)
   if(_has_bundled_zlib)
      message(STATUS "tobasa Has bundled Zlib")
   endif()

   if(TOBASA_USE_PREBUILT_ZLIB)
      message(STATUS "tobasa Using prebuilt Zlib")

      set(TOBASA_ZLIB_INCLUDE_DIRS ${TOBASA_ZLIB_DIR}/include)
      set(TOBASA_ZLIB_LIBRARIES    optimized ${TOBASA_ZLIB_DIR}/lib/zlib.lib debug ${TOBASA_ZLIB_DIR}/debug/lib/zlibd.lib )
      set(TOBASA_ZLIB_LIBRARIES_OPTIMIZED ${TOBASA_ZLIB_DIR}/lib/zlib.lib)
      set(TOBASA_ZLIB_LIBRARIES_DEBUG ${TOBASA_ZLIB_DIR}/debug/lib/zlibd.lib)
      set(TOBASA_ZLIB_FOUND        TRUE)
      set(ZLIB_FOUND               TRUE)
      set(ZLIB_INCLUDE_DIRS        "${TOBASA_ZLIB_INCLUDE_DIRS}")
      set(ZLIB_LIBRARIES           "${TOBASA_ZLIB_LIBRARIES}")
   
   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding Zlib with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding Zlib with find_package")
      endif()

      set(ZLIB_USE_STATIC_LIBS ON)
      find_package(ZLIB REQUIRED)
      set(TOBASA_ZLIB_INCLUDE_DIRS "${ZLIB_INCLUDE_DIRS}")
      set(TOBASA_ZLIB_LIBRARIES    "${ZLIB_LIBRARIES}")
      set(TOBASA_ZLIB_FOUND TRUE)

   else()
      # Build from source
      set_and_save_cmake_pic_state()

      # Build options
      # -----------------------------------------------------------
      set(ZLIB_BUILD_STATIC    ON  CACHE BOOL "" FORCE)
      set(ZLIB_BUILD_SHARED    OFF CACHE BOOL "" FORCE)
      set(ZLIB_BUILD_TESTING   OFF CACHE BOOL "" FORCE)
      set(ZLIB_BUILD_MINIZIP   ON  CACHE BOOL "" FORCE)
      set(ZLIB_INSTALL         OFF CACHE BOOL "" FORCE)
      set(MINIZIP_ENABLE_BZIP2 OFF CACHE BOOL "" FORCE)
      # -----------------------------------------------------------

      set(TOBASA_ZLIB_INSTALL_DIR         "${CMAKE_BINARY_DIR}/_deps/zlib-install")
      set(TOBASA_ZLIB_INSTALL_INCLUDE_DIR "${TOBASA_ZLIB_INSTALL_DIR}/include")

      if(_has_bundled_zlib)
         message(STATUS "tobasa Using bundled Zlib ${ZLIB_VERSION_TAG}")   
         set(TOBASA_USE_BUNDLED_ZLIB ON)
         set(TOBASA_ZLIB_SOURCE_DIR    "${TOBASA_EXTERNAL_DEPS_DIR}/zlib")
         set(TOBASA_ZLIB_BINARY_DIR    "${CMAKE_BINARY_DIR}/_exts/zlib")
         set(TOBASA_MINIZIP_SOURCE_DIR "${TOBASA_EXTERNAL_DEPS_DIR}/zlib/contrib/minizip")

         # patch original CMakeLists.txt
         include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/patches/apply_minizip_patch.cmake")
         add_subdirectory("${TOBASA_ZLIB_SOURCE_DIR}" "${TOBASA_ZLIB_BINARY_DIR}" EXCLUDE_FROM_ALL)

      else()
         message(STATUS "tobasa Fetching Zlib ${ZLIB_VERSION_TAG}")
         include(FetchContent)
         FetchContent_Declare(
            zlib
            GIT_REPOSITORY https://github.com/madler/zlib.git
            GIT_TAG        "${ZLIB_VERSION_TAG}"
            GIT_SHALLOW    TRUE
         )
         #FetchContent_MakeAvailable(zlib)
         # Download without configuring Zlib.
         FetchContent_GetProperties(zlib)

         if(NOT zlib_POPULATED)
            FetchContent_Populate(zlib)
         endif()

         set(TOBASA_ZLIB_SOURCE_DIR    "${zlib_SOURCE_DIR}")
         set(TOBASA_ZLIB_BINARY_DIR    "${zlib_BINARY_DIR}")
         set(TOBASA_MINIZIP_SOURCE_DIR "${zlib_SOURCE_DIR}/contrib/minizip")

         # patch original CMakeLists.txt
         include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/patches/apply_minizip_patch.cmake")
         add_subdirectory("${zlib_SOURCE_DIR}" "${zlib_BINARY_DIR}" EXCLUDE_FROM_ALL)
      endif()

      set_target_properties(zlibstatic PROPERTIES
         ARCHIVE_OUTPUT_DIRECTORY "${TOBASA_ZLIB_INSTALL_DIR}/$<IF:$<CONFIG:Debug>,debug/lib,lib>")

      # -----------------------------------------------------------
      # Prepare TOBASA_ZLIB_DIR and its contents to mirror the prebuilt layout
      set(TOBASA_ZLIB_DIR ${CMAKE_BINARY_DIR})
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

      file(MAKE_DIRECTORY
         "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}"
         "${TOBASA_ZLIB_INSTALL_INCLUDE_DIR}")
      configure_file("${TOBASA_ZLIB_HEADER}"    "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}/zlib.h"   COPYONLY)
      configure_file("${TOBASA_ZCONF_HEADER}"   "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}/zconf.h"  COPYONLY)
      configure_file("${TOBASA_ZLIB_HEADER}"    "${TOBASA_ZLIB_INSTALL_INCLUDE_DIR}/zlib.h"  COPYONLY)
      configure_file("${TOBASA_ZCONF_HEADER}"   "${TOBASA_ZLIB_INSTALL_INCLUDE_DIR}/zconf.h" COPYONLY)

      message(STATUS "tobasa Copied zlib headers to ${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}")
      message(STATUS "tobasa Zlib install dir         : ${TOBASA_ZLIB_INSTALL_DIR}")

      # -----------------------------------------------------------
      set(ZLIB_FOUND               TRUE)
      set(ZLIB_LIBRARIES           "ZLIB::ZLIBSTATIC")
      set(ZLIB_INCLUDE_DIRS        "${zlib_SOURCE_DIR}" "${zlib_BINARY_DIR}")
      set(MINIZIP_LIBRARIES        "MINIZIP::minizipstatic")
      set(MINIZIP_INCLUDE_DIRS     "${zlib_SOURCE_DIR}/contrib/minizip")
      set(TOBASA_ZLIB_INCLUDE_DIRS "${ZLIB_INCLUDE_DIRS}")
      set(TOBASA_ZLIB_LIBRARIES    "${ZLIB_LIBRARIES}")
      set(TOBASA_ZLIB_FOUND        ${ZLIB_FOUND})

      set(TOBASA_ZLIB_LIBRARIES_OPTIMIZED ${ZLIB_LIBRARIES})
      set(TOBASA_ZLIB_LIBRARIES_DEBUG     ${ZLIB_LIBRARIES})      

      set(TOBASA_ZLIB_BUILT_FROM_SOURCE TRUE)
      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa Zlib include dirs        : ${TOBASA_ZLIB_INCLUDE_DIRS}")
   message(STATUS "tobasa Zlib libraries           : ${TOBASA_ZLIB_LIBRARIES}")

endmacro()