macro(tobasa_configure_nghttp2)
   set(TOBASA_NGHTTP2_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_NGHTTP2_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(PkgConfig QUIET)
      if(PkgConfig_FOUND)
         pkg_check_modules(NGHTTP2 QUIET IMPORTED_TARGET "libnghttp2>=${TOBASA_NGHTTP2_VERSION_MIN}")
         if(NGHTTP2_FOUND)
            set(_TOBASA_NGHTTP2_SYSTEM_FOUND TRUE)
         endif()
      endif()

      if(NOT _TOBASA_NGHTTP2_SYSTEM_FOUND)
         message(STATUS "tobasa nghttp2 ${TOBASA_NGHTTP2_VERSION_MIN} or newer not found; building ${TOBASA_NGHTTP2_VERSION} from source")
      endif()
   endif()

   if(TOBASA_HTTP_USE_PREBUILT_NGHTTP2)
      message(STATUS "tobasahttp Using prebuilt nghttp2")
      if(NOT DEFINED TOBASA_HTTP2_DIR)
         set(TOBASA_HTTP2_DIR ${TOBASA_HTTP2_DIR_DEF})
      endif()

      set(TOBASA_NGHTTP2_FOUND        TRUE)
      set(TOBASA_NGHTTP2_INCLUDE_DIRS "${TOBASA_HTTP2_DIR}/include")

      if (MSVC)
         set(TOBASA_NGHTTP2_LIBRARIES optimized ${TOBASA_HTTP2_DIR}/lib/nghttp2.lib debug ${TOBASA_HTTP2_DIR}/debug/lib/nghttp2.lib)
      else()
         set(TOBASA_NGHTTP2_LIBRARIES optimized ${TOBASA_HTTP2_DIR}/lib/libnghttp2.a debug ${TOBASA_HTTP2_DIR}/lib/libnghttp2.a)
      endif()

   elseif(_TOBASA_NGHTTP2_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasasql Using nghttp2 from VCPKG pkg-config")
         set(TOBASA_NGHTTP2_INCLUDE_DIRS "${NGHTTP2_INCLUDE_DIRS}")
         set(TOBASA_NGHTTP2_LIBRARIES    PkgConfig::NGHTTP2)
         set(TOBASA_NGHTTP2_FOUND        TRUE)
      else()
         message(STATUS "tobasasql Using nghttp2 with pkg-config")
         set(TOBASA_NGHTTP2_INCLUDE_DIRS "${NGHTTP2_INCLUDE_DIRS}")  # ${NGHTTP2_INCLUDE_DIR}
         set(TOBASA_NGHTTP2_LIBRARIES    "PkgConfig::NGHTTP2")       # ${NGHTTP2_LIBRARY}"
         set(TOBASA_NGHTTP2_FOUND        TRUE)
      endif()

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      set(ENABLE_LIB_ONLY     ON)
      set(BUILD_SHARED_LIBS   OFF)
      set(BUILD_STATIC_LIBS   ON)
      set(ENABLE_DOC          OFF)

      check_deps_lib_source_archive("nghttp2" "${TOBASA_NGHTTP2_VERSION}" _has_nghttp2_archive _nghttp2_archive)
      if(_has_nghttp2_archive)
         message(STATUS "tobasahttp Using nghttp2 Archive ${_nghttp2_archive}")
         set(nghttp2_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/nghttp2-build")
         extract_deps_lib_source_archive("${_nghttp2_archive}" "${CMAKE_BINARY_DIR}/_deps/nghttp2-src" nghttp2_SOURCE_DIR)
         add_subdirectory("${nghttp2_SOURCE_DIR}" "${nghttp2_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasahttp Fetching nghttp2 ${TOBASA_NGHTTP2_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            nghttp2
            URL           "https://github.com/nghttp2/nghttp2/releases/download/v${TOBASA_NGHTTP2_VERSION}/nghttp2-${TOBASA_NGHTTP2_VERSION}.tar.gz"
            URL_HASH      "SHA256=${TOBASA_NGHTTP2_ARCHIVE_SHA256}"
            DOWNLOAD_NAME "nghttp2-${TOBASA_NGHTTP2_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            EXCLUDE_FROM_ALL
         )
         FetchContent_MakeAvailable(nghttp2)
      endif()

      set(TOBASA_NGHTTP2_LIBRARIES        "nghttp2_static")
      if(WIN32)
         set(TOBASA_NGHTTP2_INCLUDE_DIRS "${nghttp2_SOURCE_DIR}/lib" "${nghttp2_SOURCE_DIR}/lib/includes" "${nghttp2_BINARY_DIR}" "${nghttp2_BINARY_DIR}/lib/includes")
      else()
         set(TOBASA_NGHTTP2_INCLUDE_DIRS "${nghttp2_SOURCE_DIR}" "${nghttp2_BINARY_DIR}")
      endif()

      set(TOBASA_NGHTTP2_FOUND        TRUE)
      set(TOBASA_NGHTTP2_BUILT_FROM_SOURCE TRUE)

      restore_cmake_pic_state()
   endif()

   set(TOBASA_NGHTTP2_BUILT_FROM_SOURCE "${TOBASA_NGHTTP2_BUILT_FROM_SOURCE}" PARENT_SCOPE)
   
   message(STATUS "tobasahttp nghttp2 include dirs : ${TOBASA_NGHTTP2_INCLUDE_DIRS}")
   message(STATUS "tobasahttp nghttp2 libraries    : ${TOBASA_NGHTTP2_LIBRARIES}")

   tbrecord_configure_dependency("NGHTTP2" "${TOBASA_NGHTTP2_VERSION}" "${NGHTTP2_VERSION}" "${_TOBASA_NGHTTP2_SYSTEM_FOUND}" "${TOBASA_NGHTTP2_BUILT_FROM_SOURCE}" "${TOBASA_HTTP_USE_PREBUILT_NGHTTP2}" "")
endmacro()