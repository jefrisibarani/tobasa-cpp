macro(tobasa_configure_png)

   set(TOBASA_PNG_VERSION_TAG "v1.6.59")
   set(TOBASA_BUILD_PNG_FROM_SOURCE FALSE)

   check_cmake_project("${TOBASA_EXTERNAL_DEPS_DIR}/libpng" "${TOBASA_PNG_VERSION_TAG}" _has_bundled_libpng)
   if(_has_bundled_libpng)
      message(STATUS "tobasa Has bundled LibPNG")
   endif()

   if(TOBASA_USE_PREBUILT_PNG)
      message(STATUS "tobasa Using prebuilt LibPNG") 

      set(TOBASA_PNG_INCLUDE_DIRS ${TOBASA_PNG_DIR}/include)
      set(TOBASA_PNG_LIBRARIES    optimized ${TOBASA_PNG_DIR}/lib/libpng16.lib debug ${TOBASA_PNG_DIR}/debug/lib/libpng16d.lib )
      set(TOBASA_PNG_LIBRARIES_OPTIMIZED ${TOBASA_PNG_DIR}/lib/libpng16.lib)
      set(TOBASA_PNG_LIBRARIES_DEBUG ${TOBASA_PNG_DIR}/debug/lib/libpng16d.lib)
      set(TOBASA_PNG_FOUND        TRUE)
      set(PNG_FOUND               TRUE)
      set(PNG_INCLUDE_DIRS        "${TOBASA_PNG_INCLUDE_DIRS}")
      set(PNG_LIBRARIES           "${TOBASA_PNG_LIBRARIES}")

   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibPNG with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibPNG with find_package")
      endif()

      set(PNG_USE_STATIC_LIBS ON)
      find_package(PNG REQUIRED)
      set(TOBASA_PNG_INCLUDE_DIRS "${PNG_INCLUDE_DIRS}")
      set(TOBASA_PNG_LIBRARIES    "${PNG_LIBRARIES}")
      set(TOBASA_PNG_FOUND TRUE)

   else()
      # Build from source
      set_and_save_cmake_pic_state()
      # Build options
      
      # -----------------------------------------------------------
      set(PNG_SHARED    OFF CACHE BOOL "" FORCE)
      set(PNG_STATIC    ON  CACHE BOOL "" FORCE)
      set(PNG_TESTS     OFF CACHE BOOL "" FORCE)
      set(PNG_TOOLS     OFF CACHE BOOL "" FORCE)
      # -----------------------------------------------------------

      if(_has_bundled_libpng)
         set(TOBASA_USE_BUNDLED_PNG ON)
         message(STATUS "tobasa Using bundled LibPNG ${TOBASA_PNG_VERSION_TAG}")
         set(TOBASA_PNG_SOURCE_DIR "${TOBASA_EXTERNAL_DEPS_DIR}/libpng")
         set(TOBASA_PNG_BINARY_DIR "${CMAKE_BINARY_DIR}/_exts/libpng")
         # patch original CMakeLists.txt
         #include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/patches/apply_png_patch.cmake")
         add_subdirectory("${TOBASA_PNG_SOURCE_DIR}" "${TOBASA_PNG_BINARY_DIR}" EXCLUDE_FROM_ALL)

      else()
         message(STATUS "tobasa Fetching LibPNG ${TOBASA_PNG_VERSION_TAG}")
         include(FetchContent)
         FetchContent_Declare(
            libpng
            GIT_REPOSITORY https://github.com/pnggroup/libpng.git
            GIT_TAG        "${TOBASA_PNG_VERSION_TAG}"
            GIT_SHALLOW    TRUE
         )
         #FetchContent_MakeAvailable(libpng)
         # Download without configuring LibPNG.
         FetchContent_GetProperties(libpng)

         if(NOT libpng_POPULATED)
            FetchContent_Populate(libpng)
         endif()

         set(TOBASA_PNG_SOURCE_DIR "${libpng_SOURCE_DIR}")
         set(TOBASA_PNG_BINARY_DIR "${libpng_BINARY_DIR}")
         # patch original CMakeLists.txt
         #include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/patches/apply_png_patch.cmake")
         add_subdirectory("${TOBASA_PNG_SOURCE_DIR}" "${TOBASA_PNG_BINARY_DIR}")

      endif()

      # -----------------------------------------------------------
      # Prepare TOBASA_PNG_DIR and its contents to mirror the prebuilt layout
      set(TOBASA_PNG_DIR ${CMAKE_BINARY_DIR})
      # copy png.h, pngconf.h and pnglibconf.h into ${CMAKE_BINARY_DIR}/include
      set(TOBASA_PNG_INCLUDE_OUTPUT_DIR "${CMAKE_BINARY_DIR}/include")
      set(TOBASA_PNG_HEADER         "${TOBASA_PNG_SOURCE_DIR}/png.h")
      set(TOBASA_PNGCONF_HEADER     "${TOBASA_PNG_SOURCE_DIR}/pngconf.h")
      set(TOBASA_PNGLIBCONF_HEADER  "${TOBASA_PNG_BINARY_DIR}/pnglibconf.h")
      
      if(NOT EXISTS "${TOBASA_PNG_HEADER}")
         message(FATAL_ERROR "LibPNG header not found: ${TOBASA_PNG_HEADER}")
      endif()
      if(NOT EXISTS "${TOBASA_PNGCONF_HEADER}")
         message(FATAL_ERROR "Generated pngconf.h not found: ${TOBASA_PNGCONF_HEADER}")
      endif()
      if(NOT EXISTS "${TOBASA_PNGLIBCONF_HEADER}")
         message(FATAL_ERROR "Generated pnglibconf.h not found: ${TOBASA_PNGLIBCONF_HEADER}")
      endif()

      file(MAKE_DIRECTORY "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}")
      configure_file("${TOBASA_PNG_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/png.h" COPYONLY)
      configure_file("${TOBASA_PNGCONF_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/pngconf.h" COPYONLY)
      configure_file("${TOBASA_PNGLIBCONF_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/pnglibconf.h" COPYONLY)

      file(MAKE_DIRECTORY "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}")
      configure_file("${TOBASA_PNG_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}/png.h" COPYONLY)
      configure_file("${TOBASA_PNGCONF_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}/pngconf.h" COPYONLY)
      configure_file("${TOBASA_PNGLIBCONF_HEADER}" "${TOBASA_PNG_INCLUDE_OUTPUT_DIR}/libpng${PNGLIB_ABI_VERSION}/pnglibconf.h" COPYONLY)

      message(STATUS "tobasa Copied LibPNG headers to ${TOBASA_PNG_INCLUDE_OUTPUT_DIR}")

      # -----------------------------------------------------------
      set(PNG_FOUND               TRUE)
      set(PNG_LIBRARIES           "png_static")
      set(PNG_INCLUDE_DIRS        "${libpng_SOURCE_DIR}" "${libpng_BINARY_DIR}")
      set(TOBASA_PNG_INCLUDE_DIRS "${PNG_INCLUDE_DIRS}")
      set(TOBASA_PNG_LIBRARIES    "${PNG_LIBRARIES}")
      set(TOBASA_PNG_FOUND        ${PNG_FOUND})

      set(TOBASA_PNG_LIBRARIES_OPTIMIZED ${PNG_LIBRARIES})
      set(TOBASA_PNG_LIBRARIES_DEBUG     ${PNG_LIBRARIES})

      set(TOBASA_BUILD_PNG_FROM_SOURCE TRUE)
      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa LibPNG include dirs      : ${TOBASA_PNG_INCLUDE_DIRS}")
   message(STATUS "tobasa LibPNG libraries         : ${TOBASA_PNG_LIBRARIES}")

endmacro()