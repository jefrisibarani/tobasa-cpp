macro(tobasa_configure_libxlsxwriter)
   # Build from source
   set_and_save_cmake_pic_state()

   if(TOBASA_BUILD_ZLIB_FROM_SOURCE AND NOT TARGET ZLIB::ZLIBSTATIC)
      message(FATAL_ERROR "TOBASA_BUILD_ZLIB_FROM_SOURCE is enabled, but ZLIB::ZLIBSTATIC is unavailable")
   endif()

   set(USE_SYSTEM_MINIZIP ON  CACHE BOOL "" FORCE)
   set(USE_OPENSSL_MD5    ON  CACHE BOOL "" FORCE)
   set(USE_NO_MD5         OFF CACHE BOOL "" FORCE)

   set_and_save_cmake_pic_state()
   prepend_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/zlib")
   check_deps_lib_source_archive("libxlsxwriter" "${TOBASA_XLSXWRITER_VERSION}" _has_libxlsxwriter_archive _libxlsxwriter_archive)

   if(_has_libxlsxwriter_archive)
      message(STATUS "tobasa Using libxlsxwriter Archive ${_libxlsxwriter_archive}")
      extract_deps_lib_source_archive("${_libxlsxwriter_archive}" "${CMAKE_BINARY_DIR}/_deps/libxlsxwriter-src" TOBASA_LIBXLSXWRITER_SOURCE_DIR)
      set(libxlsxwriter_SOURCE_DIR "${TOBASA_LIBXLSXWRITER_SOURCE_DIR}")
      set(libxlsxwriter_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/libxlsxwriter-build")
      include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/patches/apply_libxlsxwriter_patch.cmake")
      add_subdirectory("${TOBASA_LIBXLSXWRITER_SOURCE_DIR}" "${libxlsxwriter_BINARY_DIR}")

   else()
      message(STATUS "tobasa Fetching libxlsxwriter ${TOBASA_XLSXWRITER_VERSION}")
      include(FetchContent)
      FetchContent_Declare(
         libxlsxwriter
         URL           "https://github.com/jmcnamara/libxlsxwriter/archive/refs/tags/v${TOBASA_XLSXWRITER_VERSION}.tar.gz"
         DOWNLOAD_NAME "libxlsxwriter-${TOBASA_XLSXWRITER_VERSION}.tar.gz"
         DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
      )
      FetchContent_GetProperties(libxlsxwriter)
      if(NOT libxlsxwriter_POPULATED)
         FetchContent_Populate(libxlsxwriter)
      endif()

      set(TOBASA_LIBXLSXWRITER_SOURCE_DIR "${libxlsxwriter_SOURCE_DIR}")
      # patch original CMakeLists.txt
      include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/patches/apply_libxlsxwriter_patch.cmake")
      add_subdirectory("${libxlsxwriter_SOURCE_DIR}" "${libxlsxwriter_BINARY_DIR}")
   endif()
   remove_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/zlib")
   restore_cmake_pic_state()

   set(TOBASA_LIBXLSXWRITER_LIBRARIES "xlsxwriter")
   set(TOBASA_LIBXLSXWRITER_INCLUDE_DIRS "${TOBASA_LIBXLSXWRITER_SOURCE_DIR}/src/include")
   set(TOBASA_LIBXLSXWRITER_FOUND TRUE)

   restore_cmake_pic_state()

   message(STATUS "tobasa xlsxwriter version       : ${TOBASA_XLSXWRITER_VERSION}")
   message(STATUS "tobasa xlsxwriter include dirs  : ${TOBASA_LIBXLSXWRITER_INCLUDE_DIRS}")
   message(STATUS "tobasa xlsxwriter libraries     : ${TOBASA_LIBXLSXWRITER_LIBRARIES}")

   tbrecord_configure_dependency("LIBXLSXWRITER" "${TOBASA_XLSXWRITER_VERSION}" "" "" ON "" "")

endmacro()