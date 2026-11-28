set(_TOBASA_LIBICONV_CMAKE_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/libiconv")

macro(tobasa_configure_libiconv)
   set(TOBASA_LIBICONV_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_LIBICONV_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(Iconv QUIET)
      if(Iconv_FOUND AND Iconv_IS_BUILT_IN)
         set(_TOBASA_LIBICONV_SYSTEM_FOUND TRUE)
      elseif(Iconv_FOUND)
         find_package(PkgConfig QUIET)
         if(PkgConfig_FOUND)
            pkg_check_modules(TOBASA_LIBICONV_SYSTEM QUIET
               "libiconv>=${TOBASA_LIBICONV_VERSION_MIN}")
            if(TOBASA_LIBICONV_SYSTEM_FOUND)
               set(_TOBASA_LIBICONV_SYSTEM_FOUND TRUE)
            endif()
         endif()
      endif()
      if(NOT _TOBASA_LIBICONV_SYSTEM_FOUND)
         message(STATUS "tobasa LibIconv ${TOBASA_LIBICONV_VERSION_MIN} or newer not found; building ${TOBASA_LIBICONV_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_LIBICONV_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibIconv with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibIconv with find_package")
      endif()

      set(TOBASA_LIBICONV_INCLUDE_DIRS        CACHE"${Iconv_INCLUDE_DIRS}")
      set(TOBASA_LIBICONV_LIBRARIES           Iconv::Iconv)
      set(TOBASA_LIBICONV_LIBRARIES_OPTIMIZED Iconv::Iconv)
      set(TOBASA_LIBICONV_LIBRARIES_DEBUG     Iconv::Iconv)
      set(TOBASA_LIBICONV_FOUND TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      check_deps_lib_source_archive("libiconv" "${TOBASA_LIBICONV_VERSION}" _has_libiconv_archive _libiconv_archive)
      if(_has_libiconv_archive)
         message(STATUS "tobasa Using LibIconv Archive ${_libiconv_archive}")
         extract_deps_lib_source_archive("${_libiconv_archive}" "${CMAKE_BINARY_DIR}/_deps/libiconv-src" TOBASA_LIBICONV_SOURCE_DIR)
      else()
         message(STATUS "tobasa Fetching LibIconv ${TOBASA_LIBICONV_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            libiconv
            URL "https://ftp.gnu.org/gnu/libiconv/libiconv-${TOBASA_LIBICONV_VERSION}.tar.gz"
            DOWNLOAD_NAME "libiconv-${TOBASA_LIBICONV_VERSION}.tar.gz"
            DOWNLOAD_DIR "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         )
         FetchContent_GetProperties(libiconv)
         if(NOT libiconv_POPULATED)
            FetchContent_Populate(libiconv)
         endif()
         set(TOBASA_LIBICONV_SOURCE_DIR "${libiconv_SOURCE_DIR}")
      endif()

      set(TOBASA_LIBICONV_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/libiconv")
      add_subdirectory("${_TOBASA_LIBICONV_CMAKE_SOURCE_DIR}" "${TOBASA_LIBICONV_BINARY_DIR}" EXCLUDE_FROM_ALL)

      if(NOT TARGET Iconv::Iconv)
         add_library(Iconv::Iconv INTERFACE IMPORTED GLOBAL)
         set_target_properties(Iconv::Iconv PROPERTIES
            INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_LIBICONV_BINARY_DIR}/include"
            INTERFACE_LINK_LIBRARIES tobasa_libiconv)
      endif()

      set(TOBASA_LIBICONV_INCLUDE_DIRS        "${TOBASA_LIBICONV_BINARY_DIR}/include")
      set(TOBASA_LIBICONV_LIBRARIES           tobasa_libiconv)
      set(TOBASA_LIBICONV_LIBRARIES_OPTIMIZED tobasa_libiconv)
      set(TOBASA_LIBICONV_LIBRARIES_DEBUG     tobasa_libiconv)
      set(TOBASA_LIBICONV_FOUND               TRUE)
      set(Iconv_FOUND                         TRUE)
      set(Iconv_INCLUDE_DIRS                  "${TOBASA_LIBICONV_INCLUDE_DIRS}")
      set(Iconv_LIBRARIES                     "${TOBASA_LIBICONV_LIBRARIES}")
      set(Iconv_INCLUDE_DIR                   "${TOBASA_LIBICONV_INCLUDE_DIRS}")
      set(Iconv_LIBRARY                       "${TOBASA_LIBICONV_LIBRARIES}")
      set(TOBASA_LIBICONV_BUILT_FROM_SOURCE   TRUE)

      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa LibIconv include dirs    : ${TOBASA_LIBICONV_INCLUDE_DIRS}")
   message(STATUS "tobasa LibIconv libraries       : ${TOBASA_LIBICONV_LIBRARIES}")

   tbrecord_configure_dependency("ICONV" "${TOBASA_LIBICONV_VERSION}" "${Iconv_VERSION}" "${_TOBASA_LIBICONV_SYSTEM_FOUND}" "${TOBASA_LIBICONV_BUILT_FROM_SOURCE}" "" "")
endmacro()
