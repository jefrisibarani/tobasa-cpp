macro(tobasa_configure_png)
   set(TOBASA_PNG_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_PNG_SYSTEM_FOUND     FALSE)

   if((TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG) AND NOT TOBASA_USE_PREBUILT_PNG)
      set(PNG_USE_STATIC_LIBS ON)
      if(TOBASA_FIND_DEPS)
         find_package(PNG ${TOBASA_PNG_VERSION_MIN} QUIET)
      else()
         find_package(PNG QUIET)
      endif()
      if(PNG_FOUND)
         set(_TOBASA_PNG_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa LibPNG ${TOBASA_PNG_VERSION_MIN} or newer not found; building ${TOBASA_PNG_VERSION} from source")
      endif()
   endif()

   if(TOBASA_USE_PREBUILT_PNG)
      message(STATUS "tobasa Using prebuilt LibPNG") 

      set(TOBASA_PNG_INCLUDE_DIRS        ${TOBASA_PNG_DIR}/include)
      set(TOBASA_PNG_LIBRARIES           optimized ${TOBASA_PNG_DIR}/lib/libpng16.lib debug ${TOBASA_PNG_DIR}/debug/lib/libpng16d.lib )
      set(TOBASA_PNG_LIBRARIES_OPTIMIZED ${TOBASA_PNG_DIR}/lib/libpng16.lib)
      set(TOBASA_PNG_LIBRARIES_DEBUG     ${TOBASA_PNG_DIR}/debug/lib/libpng16d.lib)
      set(TOBASA_PNG_FOUND               TRUE)
      set(PNG_FOUND                      TRUE)
      set(PNG_INCLUDE_DIRS               "${TOBASA_PNG_INCLUDE_DIRS}")
      set(PNG_LIBRARIES                  "${TOBASA_PNG_LIBRARIES}")

   elseif(_TOBASA_PNG_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibPNG with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibPNG with find_package")
      endif()
      set(TOBASA_PNG_INCLUDE_DIRS "${PNG_INCLUDE_DIRS}")
      set(TOBASA_PNG_LIBRARIES    "${PNG_LIBRARIES}")
      set(TOBASA_PNG_FOUND TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      set(PNG_SHARED    OFF CACHE BOOL "" FORCE)
      set(PNG_STATIC    ON  CACHE BOOL "" FORCE)
      set(PNG_TESTS     OFF CACHE BOOL "" FORCE)
      set(PNG_TOOLS     OFF CACHE BOOL "" FORCE)

      prepend_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/zlib")

      check_deps_lib_source_archive("libpng" "${TOBASA_PNG_VERSION}" _has_libpng_archive _libpng_archive)
      if(_has_libpng_archive)
         message(STATUS "tobasa Using LibPNG Archive ${_libpng_archive}")
         extract_deps_lib_source_archive("${_libpng_archive}" "${CMAKE_BINARY_DIR}/_deps/libpng-src" TOBASA_PNG_SOURCE_DIR)
         set(TOBASA_PNG_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/libpng-build")
         if(NOT TARGET png_static)
            add_subdirectory("${TOBASA_PNG_SOURCE_DIR}" "${TOBASA_PNG_BINARY_DIR}" EXCLUDE_FROM_ALL)
         endif()
      else()
         message(STATUS "tobasa Fetching LibPNG ${TOBASA_PNG_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            libpng
            URL           "https://github.com/pnggroup/libpng/archive/refs/tags/v${TOBASA_PNG_VERSION}.tar.gz"
            DOWNLOAD_NAME "libpng-${TOBASA_PNG_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         )
         FetchContent_GetProperties(libpng)
         if(NOT libpng_POPULATED)
            FetchContent_Populate(libpng)
         endif()

         set(TOBASA_PNG_SOURCE_DIR "${libpng_SOURCE_DIR}")
         set(TOBASA_PNG_BINARY_DIR "${libpng_BINARY_DIR}")
         if(NOT TARGET png_static)
            add_subdirectory("${TOBASA_PNG_SOURCE_DIR}" "${TOBASA_PNG_BINARY_DIR}" EXCLUDE_FROM_ALL)
         endif()
      endif()

      remove_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/zlib")

      # ------------------------------------------------------------------------
      set(TOBASA_PNG_DIR                 ${CMAKE_BINARY_DIR})
      # copy png.h, pngconf.h and pnglibconf.h into ${CMAKE_BINARY_DIR}/include
      set(TOBASA_PNG_INCLUDE_OUTPUT_DIR "${CMAKE_BINARY_DIR}/include")
      set(TOBASA_PNG_HEADER             "${TOBASA_PNG_SOURCE_DIR}/png.h")
      set(TOBASA_PNGCONF_HEADER         "${TOBASA_PNG_SOURCE_DIR}/pngconf.h")
      set(TOBASA_PNGLIBCONF_HEADER      "${TOBASA_PNG_BINARY_DIR}/pnglibconf.h")
      if(NOT EXISTS "${TOBASA_PNGLIBCONF_HEADER}")
         set(TOBASA_PNGLIBCONF_HEADER   "${TOBASA_PNG_SOURCE_DIR}/scripts/pnglibconf.h.prebuilt")
      endif()
      
      if(NOT EXISTS "${TOBASA_PNG_HEADER}")
         message(FATAL_ERROR "LibPNG header not found: ${TOBASA_PNG_HEADER}")
      endif()
      if(NOT EXISTS "${TOBASA_PNGCONF_HEADER}")
         message(FATAL_ERROR "Generated pngconf.h not found: ${TOBASA_PNGCONF_HEADER}")
      endif()
      if(NOT EXISTS "${TOBASA_PNGLIBCONF_HEADER}")
         message(FATAL_ERROR "LibPNG configuration header not found: ${TOBASA_PNGLIBCONF_HEADER}")
      endif()

      file(MAKE_DIRECTORY "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}")
      configure_file("${TOBASA_PNG_HEADER}"        "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/png.h" COPYONLY)
      configure_file("${TOBASA_PNGCONF_HEADER}"    "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/pngconf.h" COPYONLY)
      configure_file("${TOBASA_PNGLIBCONF_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/pnglibconf.h" COPYONLY)

      file(MAKE_DIRECTORY "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}")
      configure_file("${TOBASA_PNG_HEADER}"        "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}/png.h" COPYONLY)
      configure_file("${TOBASA_PNGCONF_HEADER}"    "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}/pngconf.h" COPYONLY)
      configure_file("${TOBASA_PNGLIBCONF_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}/pnglibconf.h" COPYONLY)

      message(STATUS "tobasa Copied LibPNG headers to ${TOBASA_PNG_INCLUDE_OUTPUT_DIR}")

      # ------------------------------------------------------------------------
      set(PNG_FOUND                      TRUE)
      set(PNG_LIBRARIES                  "png_static")
      set(PNG_INCLUDE_DIRS               "${TOBASA_PNG_SOURCE_DIR}" "${TOBASA_PNG_BINARY_DIR}")
      set(TOBASA_PNG_INCLUDE_DIRS        "${PNG_INCLUDE_DIRS}")
      set(TOBASA_PNG_LIBRARIES           "${PNG_LIBRARIES}")
      set(TOBASA_PNG_FOUND               ${PNG_FOUND})
      set(TOBASA_PNG_LIBRARIES_OPTIMIZED ${PNG_LIBRARIES})
      set(TOBASA_PNG_LIBRARIES_DEBUG     ${PNG_LIBRARIES})
      set(TOBASA_PNG_BUILT_FROM_SOURCE   TRUE)

      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa LibPNG include dirs      : ${TOBASA_PNG_INCLUDE_DIRS}")
   message(STATUS "tobasa LibPNG libraries         : ${TOBASA_PNG_LIBRARIES}")
   message(STATUS "tobasa LibPNG version           : ${PNG_VERSION_STRING}")

   tbrecord_configure_dependency("PNG" "${TOBASA_PNG_VERSION}" "${PNG_VERSION_STRING}" "${_TOBASA_PNG_SYSTEM_FOUND}" "${TOBASA_PNG_BUILT_FROM_SOURCE}" "${TOBASA_USE_PREBUILT_PNG}" "")

endmacro()