macro(tobasa_configure_openjpeg)
   set(TOBASA_OPENJPEG_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_OPENJPEG_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(OpenJPEG ${TOBASA_OPENJPEG_VERSION_MIN} CONFIG QUIET)
      if(OpenJPEG_FOUND OR OPENJPEG_FOUND)
         set(_TOBASA_OPENJPEG_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa OpenJPEG ${TOBASA_OPENJPEG_VERSION_MIN} or newer not found; building ${TOBASA_OPENJPEG_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_OPENJPEG_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding OpenJPEG with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding OpenJPEG with find_package")
      endif()

      set(TOBASA_OPENJPEG_INCLUDE_DIRS        "${OPENJPEG_INCLUDE_DIRS}")
      set(TOBASA_OPENJPEG_LIBRARIES           "${OPENJPEG_LIBRARIES}")
      set(TOBASA_OPENJPEG_LIBRARIES_OPTIMIZED "${OPENJPEG_LIBRARIES}")
      set(TOBASA_OPENJPEG_LIBRARIES_DEBUG     "${OPENJPEG_LIBRARIES}")
      set(TOBASA_OPENJPEG_FOUND               TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()
      disable_build_testing_and_save_state()
      
      set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
      set(BUILD_STATIC_LIBS ON  CACHE BOOL "" FORCE)
      set(BUILD_TESTING     OFF CACHE BOOL "" FORCE)
      set(BUILD_CODEC       OFF CACHE BOOL "" FORCE)
      set(BUILD_DOC         OFF CACHE BOOL "" FORCE)

      check_deps_lib_source_archive("openjpeg" "${TOBASA_OPENJPEG_VERSION}" _has_openjpeg_archive _openjpeg_archive)
      if(_has_openjpeg_archive)
         message(STATUS "tobasa Using OpenJPEG Archive ${_openjpeg_archive}")
         extract_deps_lib_source_archive("${_openjpeg_archive}" "${CMAKE_BINARY_DIR}/_deps/openjpeg-src" TOBASA_OPENJPEG_SOURCE_DIR)
         set(TOBASA_OPENJPEG_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/openjpeg-build")
         add_subdirectory("${TOBASA_OPENJPEG_SOURCE_DIR}" "${TOBASA_OPENJPEG_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching OpenJPEG ${TOBASA_OPENJPEG_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            openjpeg
            URL           "https://github.com/uclouvain/openjpeg/archive/refs/tags/v${TOBASA_OPENJPEG_VERSION}.tar.gz"
            DOWNLOAD_NAME "openjpeg-${TOBASA_OPENJPEG_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         )
         FetchContent_GetProperties(openjpeg)
         if(NOT openjpeg_POPULATED)
            FetchContent_Populate(openjpeg)
         endif()

         set(TOBASA_OPENJPEG_SOURCE_DIR "${openjpeg_SOURCE_DIR}")
         set(TOBASA_OPENJPEG_BINARY_DIR "${openjpeg_BINARY_DIR}")
         add_subdirectory("${TOBASA_OPENJPEG_SOURCE_DIR}" "${TOBASA_OPENJPEG_BINARY_DIR}" EXCLUDE_FROM_ALL)
      endif()
      restore_build_testing_state()

      set(TOBASA_OPENJPEG_INCLUDE_DIRS        "${TOBASA_OPENJPEG_SOURCE_DIR}/src/lib/openjp2"
                                              "${TOBASA_OPENJPEG_BINARY_DIR}/src/lib/openjp2")
      set(TOBASA_OPENJPEG_LIBRARIES           openjp2)
      set(TOBASA_OPENJPEG_LIBRARIES_OPTIMIZED openjp2)
      set(TOBASA_OPENJPEG_LIBRARIES_DEBUG     openjp2)
      set(TOBASA_OPENJPEG_FOUND               TRUE)
      set(OPENJPEG_FOUND                      TRUE)
      set(OPENJPEG_INCLUDE_DIRS               "${TOBASA_OPENJPEG_INCLUDE_DIRS}")
      set(OPENJPEG_LIBRARIES                  "${TOBASA_OPENJPEG_LIBRARIES}")
      set(TOBASA_OPENJPEG_BUILT_FROM_SOURCE   TRUE)
      
      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa OpenJPEG include dirs    : ${TOBASA_OPENJPEG_INCLUDE_DIRS}")
   message(STATUS "tobasa OpenJPEG libraries       : ${TOBASA_OPENJPEG_LIBRARIES}")

   tbrecord_configure_dependency("OPENJPEG" "${TOBASA_OPENJPEG_VERSION}" "${OPENJPEG_VERSION}" "${_TOBASA_OPENJPEG_SYSTEM_FOUND}" "${TOBASA_OPENJPEG_BUILT_FROM_SOURCE}" "" "")
endmacro()
