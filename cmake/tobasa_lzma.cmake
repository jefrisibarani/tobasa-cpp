macro(tobasa_configure_liblzma)
   set(TOBASA_LIBLZMA_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_LIBLZMA_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(LibLZMA ${TOBASA_LIBLZMA_VERSION_MIN} QUIET)
      if(LIBLZMA_FOUND OR LibLZMA_FOUND)
         set(_TOBASA_LIBLZMA_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa LibLZMA ${TOBASA_LIBLZMA_VERSION_MIN} or newer not found; building ${TOBASA_LIBLZMA_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_LIBLZMA_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibLZMA with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibLZMA with find_package")
      endif()

      set(TOBASA_LIBLZMA_INCLUDE_DIRS        "${LIBLZMA_INCLUDE_DIRS}")
      set(TOBASA_LIBLZMA_LIBRARIES           LibLZMA::LibLZMA)
      set(TOBASA_LIBLZMA_LIBRARIES_OPTIMIZED LibLZMA::LibLZMA)
      set(TOBASA_LIBLZMA_LIBRARIES_DEBUG     LibLZMA::LibLZMA)
      set(TOBASA_LIBLZMA_FOUND               TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
      set(XZ_NLS            OFF CACHE BOOL "" FORCE)
      set(XZ_TOOL_XZ        OFF CACHE BOOL "" FORCE)
      set(XZ_TOOL_XZDEC     OFF CACHE BOOL "" FORCE)
      set(XZ_TOOL_LZMADEC   OFF CACHE BOOL "" FORCE)
      set(XZ_TOOL_LZMAINFO  OFF CACHE BOOL "" FORCE)
      set(XZ_TOOL_SCRIPTS   OFF CACHE BOOL "" FORCE)
      set(XZ_DOC            OFF CACHE BOOL "" FORCE)
      set(XZ_DOXYGEN        OFF CACHE BOOL "" FORCE)

      disable_build_testing_and_save_state()
      check_deps_lib_source_archive("xz" "${TOBASA_LIBLZMA_VERSION}" _has_liblzma_archive _liblzma_archive)
      if(_has_liblzma_archive)
         message(STATUS "tobasa Using LibLZMA Archive ${_liblzma_archive}")
         extract_deps_lib_source_archive("${_liblzma_archive}" "${CMAKE_BINARY_DIR}/_deps/liblzma-src" TOBASA_LIBLZMA_SOURCE_DIR)
         set(TOBASA_LIBLZMA_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/liblzma-build")
         include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/patches/apply_lzma_patch.cmake")
         add_subdirectory("${TOBASA_LIBLZMA_SOURCE_DIR}" "${TOBASA_LIBLZMA_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching LibLZMA ${TOBASA_LIBLZMA_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            liblzma
            URL           "https://github.com/tukaani-project/xz/releases/download/v${TOBASA_LIBLZMA_VERSION}/xz-${TOBASA_LIBLZMA_VERSION}.tar.gz"
            DOWNLOAD_NAME "xz-${TOBASA_LIBLZMA_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         )
         FetchContent_GetProperties(liblzma)
         if(NOT liblzma_POPULATED)
            FetchContent_Populate(liblzma)
         endif()
         set(TOBASA_LIBLZMA_SOURCE_DIR "${liblzma_SOURCE_DIR}")
         set(TOBASA_LIBLZMA_BINARY_DIR "${liblzma_BINARY_DIR}")
         include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/patches/apply_lzma_patch.cmake")
         add_subdirectory("${TOBASA_LIBLZMA_SOURCE_DIR}" "${TOBASA_LIBLZMA_BINARY_DIR}" EXCLUDE_FROM_ALL)
      endif()
      restore_build_testing_state()

      if(NOT TARGET liblzma::liblzma)
         add_library(liblzma::liblzma ALIAS liblzma)
      endif()
      if(NOT TARGET LibLZMA::LibLZMA)
         add_library(LibLZMA::LibLZMA ALIAS liblzma)
      endif()
      target_include_directories(liblzma PUBLIC
         "$<BUILD_INTERFACE:${TOBASA_LIBLZMA_SOURCE_DIR}/src/liblzma/api>")

      set(TOBASA_LIBLZMA_INCLUDE_DIRS        "${TOBASA_LIBLZMA_SOURCE_DIR}/src/liblzma/api")
      set(TOBASA_LIBLZMA_LIBRARIES           liblzma::liblzma)
      set(TOBASA_LIBLZMA_LIBRARIES_OPTIMIZED liblzma::liblzma)
      set(TOBASA_LIBLZMA_LIBRARIES_DEBUG     liblzma::liblzma)
      set(TOBASA_LIBLZMA_FOUND               TRUE)
      set(LIBLZMA_FOUND                      TRUE)
      set(LIBLZMA_INCLUDE_DIRS               "${TOBASA_LIBLZMA_INCLUDE_DIRS}")
      set(LIBLZMA_LIBRARIES                  "${TOBASA_LIBLZMA_LIBRARIES}")
      set(LIBLZMA_INCLUDE_DIR                "${TOBASA_LIBLZMA_INCLUDE_DIRS}")
      set(LIBLZMA_LIBRARY                    "${TOBASA_LIBLZMA_LIBRARIES}")
      set(LibLZMA_FOUND                      TRUE)
      set(TOBASA_LIBLZMA_BUILT_FROM_SOURCE   TRUE)
      
      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa LibLZMA include dirs     : ${TOBASA_LIBLZMA_INCLUDE_DIRS}")
   message(STATUS "tobasa LibLZMA libraries        : ${TOBASA_LIBLZMA_LIBRARIES}")

   tbrecord_configure_dependency("LIBLZMA" "${TOBASA_LIBLZMA_VERSION}" "${LIBLZMA_VERSION_STRING}" "${_TOBASA_LIBLZMA_SYSTEM_FOUND}"  "${TOBASA_LIBLZMA_BUILT_FROM_SOURCE}"  ""  "")
endmacro()