set(_TOBASA_LIBTIFF_CMAKE_DIR "${CMAKE_CURRENT_LIST_DIR}")

macro(tobasa_configure_libtiff)
   set(TOBASA_LIBTIFF_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_LIBTIFF_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(TIFF ${TOBASA_LIBTIFF_VERSION_MIN} QUIET)
      if(TIFF_FOUND)
         set(_TOBASA_LIBTIFF_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa LibTIFF ${TOBASA_LIBTIFF_VERSION_MIN} or newer not found; building ${TOBASA_LIBTIFF_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_LIBTIFF_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibTIFF with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibTIFF with find_package")
      endif()

      set(TOBASA_LIBTIFF_INCLUDE_DIRS        "${TIFF_INCLUDE_DIRS}")
      set(TOBASA_LIBTIFF_LIBRARIES           TIFF::TIFF)
      set(TOBASA_LIBTIFF_LIBRARIES_OPTIMIZED TIFF::TIFF)
      set(TOBASA_LIBTIFF_LIBRARIES_DEBUG     TIFF::TIFF)
      set(TOBASA_LIBTIFF_FOUND               TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      set(tiff-static  ON  CACHE BOOL "" FORCE)
      set(tiff-tools   OFF CACHE BOOL "" FORCE)
      set(tiff-tests   OFF CACHE BOOL "" FORCE)
      set(tiff-contrib OFF CACHE BOOL "" FORCE)
      set(tiff-docs    OFF CACHE BOOL "" FORCE)
      set(tiff-install OFF CACHE BOOL "" FORCE)

      foreach(_codec IN ITEMS jpeg zlib lzma)
         set(${_codec} ON)
      endforeach()
      set(jpeg-prefer-standard ON)
      foreach(_codec IN ITEMS libdeflate jbig lerc zstd webp)
         set(${_codec} OFF)
      endforeach()

      if(NOT TARGET JPEG::JPEG OR NOT TOBASA_JPEG_TURBO_LIBRARIES)
         message(FATAL_ERROR "Source-built LibTIFF requires a configured JPEG target")
      endif()

      if(TOBASA_ZLIB_FOUND)
         if(NOT TARGET ZLIB::ZLIB OR NOT TOBASA_ZLIB_INCLUDE_DIRS)
            message(FATAL_ERROR "Source-built LibTIFF requires Tobasa's configured Zlib target")
         endif()
         list(GET TOBASA_ZLIB_INCLUDE_DIRS 0 _tobasa_zlib_include_dir)
         set(ZLIB_FOUND          TRUE)
         set(ZLIB_INCLUDE_DIR    "${_tobasa_zlib_include_dir}")
         set(ZLIB_INCLUDE_DIRS   "${TOBASA_ZLIB_INCLUDE_DIRS}")
         set(ZLIB_LIBRARY        ZLIB::ZLIB)
         set(ZLIB_LIBRARIES      ZLIB::ZLIB)
      endif()

      if(NOT TARGET LibLZMA::LibLZMA)
         message(FATAL_ERROR "Source-built LibTIFF requires a configured LibLZMA target")
      endif()

      list(PREPEND CMAKE_MODULE_PATH "${_TOBASA_LIBTIFF_CMAKE_DIR}/modules/libtiff")
      if(DEFINED CMAKE_POLICY_DEFAULT_CMP0077)
         set(_TOBASA_LIBTIFF_POLICY_DEFAULT_CMP0077_DEFINED TRUE)
         set(_TOBASA_LIBTIFF_POLICY_DEFAULT_CMP0077 "${CMAKE_POLICY_DEFAULT_CMP0077}")
      endif()
      set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)

      check_deps_lib_source_archive("libtiff" "${TOBASA_LIBTIFF_VERSION}" _has_libtiff_archive _libtiff_archive)
      
      if(_has_libtiff_archive)
         message(STATUS "tobasa Using LibTIFF Archive ${_libtiff_archive}")
         extract_deps_lib_source_archive("${_libtiff_archive}" "${CMAKE_BINARY_DIR}/_deps/libtiff-src" TOBASA_LIBTIFF_SOURCE_DIR)
         set(TOBASA_LIBTIFF_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/libtiff-build")
         add_subdirectory("${TOBASA_LIBTIFF_SOURCE_DIR}" "${TOBASA_LIBTIFF_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching LibTIFF ${TOBASA_LIBTIFF_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            libtiff
            URL           "https://download.osgeo.org/libtiff/tiff-${TOBASA_LIBTIFF_VERSION}.tar.gz"
            DOWNLOAD_NAME "libtiff-${TOBASA_LIBTIFF_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         )
         FetchContent_GetProperties(libtiff)
         if(NOT libtiff_POPULATED)
            FetchContent_Populate(libtiff)
         endif()

         set(TOBASA_LIBTIFF_SOURCE_DIR "${libtiff_SOURCE_DIR}")
         set(TOBASA_LIBTIFF_BINARY_DIR "${libtiff_BINARY_DIR}")
         add_subdirectory("${TOBASA_LIBTIFF_SOURCE_DIR}" "${TOBASA_LIBTIFF_BINARY_DIR}" EXCLUDE_FROM_ALL)
      endif()

      if(_TOBASA_LIBTIFF_POLICY_DEFAULT_CMP0077_DEFINED)
         set(CMAKE_POLICY_DEFAULT_CMP0077 "${_TOBASA_LIBTIFF_POLICY_DEFAULT_CMP0077}")
         unset(_TOBASA_LIBTIFF_POLICY_DEFAULT_CMP0077_DEFINED)
         unset(_TOBASA_LIBTIFF_POLICY_DEFAULT_CMP0077)
      else()
         unset(CMAKE_POLICY_DEFAULT_CMP0077)
      endif()
      list(REMOVE_AT CMAKE_MODULE_PATH 0)

      set(TOBASA_LIBTIFF_INCLUDE_DIRS
         "${TOBASA_LIBTIFF_SOURCE_DIR}/libtiff"
         "${TOBASA_LIBTIFF_BINARY_DIR}/libtiff")

      if(NOT TARGET TIFF::tiff)
         message(FATAL_ERROR "Source-built LibTIFF did not create target TIFF::tiff")
      endif()
      set(TOBASA_LIBTIFF_LIBRARIES           TIFF::tiff)
      set(TOBASA_LIBTIFF_LIBRARIES_OPTIMIZED TIFF::tiff)
      set(TOBASA_LIBTIFF_LIBRARIES_DEBUG     TIFF::tiff)
      set(TOBASA_LIBTIFF_FOUND               TRUE)
      set(TIFF_FOUND                         TRUE)
      set(TIFF_INCLUDE_DIRS                  "${TOBASA_LIBTIFF_INCLUDE_DIRS}")
      set(TIFF_LIBRARIES                     "${TOBASA_LIBTIFF_LIBRARIES}")
      set(TOBASA_LIBTIFF_BUILT_FROM_SOURCE   TRUE)

      restore_cmake_pic_state()
      
   endif()

   message(STATUS "tobasa LibTIFF include dirs     : ${TOBASA_LIBTIFF_INCLUDE_DIRS}")
   message(STATUS "tobasa LibTIFF libraries        : ${TOBASA_LIBTIFF_LIBRARIES}")

   tbrecord_configure_dependency("TIFF" "${TOBASA_LIBTIFF_VERSION}" "${TIFF_VERSION}" "${_TOBASA_LIBTIFF_SYSTEM_FOUND}" "${TOBASA_LIBTIFF_BUILT_FROM_SOURCE}" "" "")
endmacro()
