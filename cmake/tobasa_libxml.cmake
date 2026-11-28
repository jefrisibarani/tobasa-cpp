macro(tobasa_configure_libxml2)

   set(TOBASA_LIBXML2_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_LIBXML2_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(LibXml2 ${TOBASA_LIBXML2_VERSION_MIN} QUIET)
      if(LIBXML2_FOUND OR LibXml2_FOUND)
         set(_TOBASA_LIBXML2_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa LibXml2 ${TOBASA_LIBXML2_VERSION_MIN} or newer not found; building ${TOBASA_LIBXML2_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_LIBXML2_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibXML2 with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibXML2 with find_package")
      endif()

      set(TOBASA_LIBXML2_INCLUDE_DIRS        "${LIBXML2_INCLUDE_DIRS}")
      set(TOBASA_LIBXML2_LIBRARIES           LibXml2::LibXml2)
      set(TOBASA_LIBXML2_LIBRARIES_OPTIMIZED LibXml2::LibXml2)
      set(TOBASA_LIBXML2_LIBRARIES_DEBUG     LibXml2::LibXml2)
      set(TOBASA_LIBXML2_FOUND               TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()
      prepend_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/zlib")
      prepend_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/png")

      set(BUILD_SHARED_LIBS      OFF CACHE BOOL "" FORCE)
      set(LIBXML2_WITH_DOCS      OFF CACHE BOOL "" FORCE)
      set(LIBXML2_WITH_PROGRAMS  OFF CACHE BOOL "" FORCE)
      set(LIBXML2_WITH_TESTS     OFF CACHE BOOL "" FORCE)
      set(LIBXML2_WITH_ICONV     ON  CACHE BOOL "" FORCE)
      set(LIBXML2_WITH_ZLIB      ON  CACHE BOOL "" FORCE)

      check_deps_lib_source_archive("libxml2" "${TOBASA_LIBXML2_VERSION}" _has_libxml2_archive _libxml2_archive)
      if(_has_libxml2_archive)
         message(STATUS "tobasa Using LibXML2 Archive ${_libxml2_archive}")
         extract_deps_lib_source_archive("${_libxml2_archive}" "${CMAKE_BINARY_DIR}/_deps/libxml2-src" TOBASA_LIBXML2_SOURCE_DIR)
         set(TOBASA_LIBXML2_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/libxml2-build")
         add_subdirectory("${TOBASA_LIBXML2_SOURCE_DIR}" "${TOBASA_LIBXML2_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching LibXML2 ${TOBASA_LIBXML2_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            libxml2
            URL           "https://github.com/GNOME/libxml2/archive/refs/tags/v${TOBASA_LIBXML2_VERSION}.tar.gz"
            DOWNLOAD_NAME "libxml2-${TOBASA_LIBXML2_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}" 
         )
         FetchContent_GetProperties(libxml2)
         if(NOT libxml2_POPULATED)
            FetchContent_Populate(libxml2)
         endif()

         set(TOBASA_LIBXML2_SOURCE_DIR "${libxml2_SOURCE_DIR}")
         set(TOBASA_LIBXML2_BINARY_DIR "${libxml2_BINARY_DIR}")
         add_subdirectory("${TOBASA_LIBXML2_SOURCE_DIR}" "${TOBASA_LIBXML2_BINARY_DIR}" EXCLUDE_FROM_ALL)
      endif()

      remove_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/png")
      remove_cmake_module_path("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/modules/zlib")

      set(TOBASA_LIBXML2_INCLUDE_DIRS
         "${TOBASA_LIBXML2_SOURCE_DIR}/include"
         "${TOBASA_LIBXML2_BINARY_DIR}")

      set(TOBASA_LIBXML2_LIBRARIES           LibXml2::LibXml2)
      set(TOBASA_LIBXML2_LIBRARIES_OPTIMIZED LibXml2::LibXml2)
      set(TOBASA_LIBXML2_LIBRARIES_DEBUG     LibXml2::LibXml2)
      set(TOBASA_LIBXML2_FOUND               TRUE)
      set(LIBXML2_FOUND                      TRUE)
      set(LIBXML2_INCLUDE_DIRS               "${TOBASA_LIBXML2_INCLUDE_DIRS}")
      set(LIBXML2_LIBRARIES                  "${TOBASA_LIBXML2_LIBRARIES}")
      set(TOBASA_LIBXML2_BUILT_FROM_SOURCE   TRUE)

      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa LibXML2 include dirs     : ${TOBASA_LIBXML2_INCLUDE_DIRS}")
   message(STATUS "tobasa LibXML2 libraries        : ${TOBASA_LIBXML2_LIBRARIES}")

   tbrecord_configure_dependency("LIBXML2" "${TOBASA_LIBXML2_VERSION}" "${LIBXML2_VERSION}" "${_TOBASA_LIBXML2_SYSTEM_FOUND}" "${TOBASA_LIBXML2_BUILT_FROM_SOURCE}" "" "")
endmacro()