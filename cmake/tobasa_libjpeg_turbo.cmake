macro(tobasa_configure_jpeg_turbo)
   set(TOBASA_JPEG_TURBO_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_JPEG_TURBO_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      set(JPEG_USE_STATIC_LIBS ON)
      find_package(JPEG ${TOBASA_JPEGTURBO_VERSION_MIN} QUIET)
      if(JPEG_FOUND)
         set(_TOBASA_JPEG_TURBO_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa JPEG ABI ${TOBASA_JPEGTURBO_VERSION_MIN} or newer not found; building LibJPEG-Turbo ${TOBASA_JPEGTURBO_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_JPEG_TURBO_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding LibJPEG-Turbo with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding LibJPEG-Turbo with find_package")
      endif()

      set(TOBASA_JPEG_TURBO_INCLUDE_DIRS        "${JPEG_INCLUDE_DIRS}")
      set(TOBASA_JPEG_TURBO_LIBRARIES           JPEG::JPEG)
      set(TOBASA_JPEG_TURBO_LIBRARIES_OPTIMIZED JPEG::JPEG)
      set(TOBASA_JPEG_TURBO_LIBRARIES_DEBUG     JPEG::JPEG)
      set(TOBASA_JPEG_TURBO_FOUND               TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()
      set(_jpeg_turbo_external_prefix
         "${CMAKE_CURRENT_BINARY_DIR}/tobasa_libjpeg_turbo_external-prefix")
      set(TOBASA_JPEG_TURBO_SOURCE_DIR
         "${_jpeg_turbo_external_prefix}/src/tobasa_libjpeg_turbo_external")

      check_deps_lib_source_archive("libjpeg-turbo" "${TOBASA_JPEGTURBO_VERSION}" _has_jpeg_turbo_archive _jpeg_turbo_archive)
      if(_has_jpeg_turbo_archive)
         message(STATUS "tobasa Using LibJPEG-Turbo Archive ${_jpeg_turbo_archive}")
         extract_deps_lib_source_archive("${_jpeg_turbo_archive}" "${TOBASA_JPEG_TURBO_SOURCE_DIR}" TOBASA_JPEG_TURBO_SOURCE_DIR)
         set(_jpeg_turbo_source_args SOURCE_DIR "${TOBASA_JPEG_TURBO_SOURCE_DIR}")
      else()
         message(STATUS "tobasa Fetching LibJPEG-Turbo ${TOBASA_JPEGTURBO_VERSION}")
         file(MAKE_DIRECTORY "${TOBASA_JPEG_TURBO_SOURCE_DIR}")
         set(_jpeg_turbo_source_args
            URL           "https://github.com/libjpeg-turbo/libjpeg-turbo/archive/refs/tags/${TOBASA_JPEGTURBO_VERSION}.tar.gz"
            DOWNLOAD_NAME "libjpeg-turbo-${TOBASA_JPEGTURBO_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            SOURCE_DIR    "${TOBASA_JPEG_TURBO_SOURCE_DIR}")
      endif()

      set(TOBASA_JPEG_TURBO_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/libjpeg-turbo-build")
      set(_jpeg_turbo_cmake_args
         "-DENABLE_SHARED:BOOL=OFF"
         "-DENABLE_STATIC:BOOL=ON"
         "-DWITH_TURBOJPEG:BOOL=OFF"
         "-DCMAKE_POSITION_INDEPENDENT_CODE:BOOL=${CMAKE_POSITION_INDEPENDENT_CODE}")

      if(CMAKE_BUILD_TYPE)
         list(APPEND _jpeg_turbo_cmake_args "-DCMAKE_BUILD_TYPE:STRING=${CMAKE_BUILD_TYPE}")
      endif()
      if(CMAKE_TOOLCHAIN_FILE)
         list(APPEND _jpeg_turbo_cmake_args "-DCMAKE_TOOLCHAIN_FILE:FILEPATH=${CMAKE_TOOLCHAIN_FILE}")
      endif()
      if(CMAKE_MSVC_RUNTIME_LIBRARY)
         list(APPEND _jpeg_turbo_cmake_args "-DCMAKE_MSVC_RUNTIME_LIBRARY:STRING=${CMAKE_MSVC_RUNTIME_LIBRARY}")
      endif()

      set(_jpeg_turbo_generator_args)
      if(CMAKE_GENERATOR_PLATFORM)
         list(APPEND _jpeg_turbo_generator_args CMAKE_GENERATOR_PLATFORM "${CMAKE_GENERATOR_PLATFORM}")
      endif()
      if(CMAKE_GENERATOR_TOOLSET)
         list(APPEND _jpeg_turbo_generator_args CMAKE_GENERATOR_TOOLSET "${CMAKE_GENERATOR_TOOLSET}")
      endif()

      set(_jpeg_turbo_library_name "${CMAKE_STATIC_LIBRARY_PREFIX}jpeg${CMAKE_STATIC_LIBRARY_SUFFIX}")
      if(MSVC)
         set(_jpeg_turbo_library_name "jpeg-static${CMAKE_STATIC_LIBRARY_SUFFIX}")
      endif()

      if(CMAKE_CONFIGURATION_TYPES)
         set(_jpeg_turbo_build_byproducts
            "${TOBASA_JPEG_TURBO_BINARY_DIR}/$<CONFIG>/${_jpeg_turbo_library_name}")
         set(_jpeg_turbo_build_command
            "${CMAKE_COMMAND}" --build <BINARY_DIR> --config $<CONFIG> --target jpeg-static)
      else()
         set(_jpeg_turbo_build_byproducts
            "${TOBASA_JPEG_TURBO_BINARY_DIR}/${_jpeg_turbo_library_name}")
         set(_jpeg_turbo_build_command
            "${CMAKE_COMMAND}" --build <BINARY_DIR> --target jpeg-static)
      endif()

      include(ExternalProject)
      ExternalProject_Add(tobasa_libjpeg_turbo_external
         ${_jpeg_turbo_source_args}
         PREFIX           "${_jpeg_turbo_external_prefix}"
         BINARY_DIR       "${TOBASA_JPEG_TURBO_BINARY_DIR}"
         CMAKE_GENERATOR  "${CMAKE_GENERATOR}"
         ${_jpeg_turbo_generator_args}
         CMAKE_ARGS       ${_jpeg_turbo_cmake_args}
         BUILD_COMMAND    ${_jpeg_turbo_build_command}
         BUILD_BYPRODUCTS "${_jpeg_turbo_build_byproducts}"
         INSTALL_COMMAND  "")

      add_library(jpeg-static STATIC IMPORTED GLOBAL)

      if(CMAKE_CONFIGURATION_TYPES)
         set_property(TARGET jpeg-static PROPERTY IMPORTED_CONFIGURATIONS "DEBUG;RELEASE;RELWITHDEBINFO;MINSIZEREL")
         foreach(_configuration IN ITEMS DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
            set_property(TARGET jpeg-static PROPERTY "IMPORTED_LOCATION_${_configuration}"
               "${TOBASA_JPEG_TURBO_BINARY_DIR}/${_configuration}/${_jpeg_turbo_library_name}")
         endforeach()
      else()
         set_property(TARGET jpeg-static PROPERTY IMPORTED_LOCATION "${_jpeg_turbo_build_byproducts}")
      endif()

      set_target_properties(jpeg-static PROPERTIES INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_JPEG_TURBO_SOURCE_DIR};${TOBASA_JPEG_TURBO_BINARY_DIR}")
      add_dependencies(jpeg-static tobasa_libjpeg_turbo_external)
      if(NOT TARGET JPEG::JPEG)
         add_library(JPEG::JPEG ALIAS jpeg-static)
      endif()

      set(TOBASA_JPEG_TURBO_INCLUDE_DIRS
         "${TOBASA_JPEG_TURBO_SOURCE_DIR}"
         "${TOBASA_JPEG_TURBO_BINARY_DIR}")
      set(TOBASA_JPEG_TURBO_LIBRARIES           jpeg-static)
      set(TOBASA_JPEG_TURBO_LIBRARIES_OPTIMIZED jpeg-static)
      set(TOBASA_JPEG_TURBO_LIBRARIES_DEBUG     jpeg-static)
      set(TOBASA_JPEG_TURBO_FOUND               TRUE)
      set(JPEG_FOUND                            TRUE)
      set(JPEG_INCLUDE_DIRS                     "${TOBASA_JPEG_TURBO_INCLUDE_DIRS}")
      set(JPEG_LIBRARIES                        "${TOBASA_JPEG_TURBO_LIBRARIES}")
      set(JPEG_INCLUDE_DIR                      "${TOBASA_JPEG_TURBO_SOURCE_DIR}")
      set(JPEG_LIBRARY                          "${TOBASA_JPEG_TURBO_LIBRARIES}")
      set(TOBASA_JPEG_TURBO_BUILT_FROM_SOURCE   TRUE)

      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa JPEG-Turbo include dirs  : ${TOBASA_JPEG_TURBO_INCLUDE_DIRS}")
   message(STATUS "tobasa JPEG-Turbo libraries     : ${TOBASA_JPEG_TURBO_LIBRARIES}")

   tbrecord_configure_dependency("JPEG_TURBO" "${TOBASA_JPEGTURBO_VERSION}" "${JPEG_VERSION}" "${_TOBASA_JPEG_TURBO_SYSTEM_FOUND}" "${TOBASA_JPEG_TURBO_BUILT_FROM_SOURCE}" ""  "")
endmacro()
