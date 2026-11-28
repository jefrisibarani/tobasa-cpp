macro(tobasa_configure_protobuf)
   set(TOBASA_PROTOBUF_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_PROTOBUF_SYSTEM_FOUND     FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      find_package(Protobuf ${TOBASA_PROTOBUF_VERSION_MIN} QUIET)
      if(Protobuf_FOUND)
         set(_TOBASA_PROTOBUF_SYSTEM_FOUND TRUE)
      else()
         message(STATUS "tobasa Protobuf ${TOBASA_PROTOBUF_VERSION_MIN} or newer not found; building ${TOBASA_PROTOBUF_VERSION} from source")
      endif()
   endif()

   if(TOBASA_USE_PREBUILT_PROTOBUF)
      message(STATUS "tobasa Using prebuilt Protobuf")
      if(NOT DEFINED TOBASA_PROTOBUF_DIR)
         set(TOBASA_PROTOBUF_DIR "${TOBASA_PROTOBUF_DIR_DEF}")
      endif()

      set(TOBASA_PROTOBUF_INCLUDE_DIRS "${TOBASA_PROTOBUF_DIR}/include")
      if(NOT EXISTS "${TOBASA_PROTOBUF_INCLUDE_DIRS}/google/protobuf/port_def.inc")
         message(FATAL_ERROR "Protobuf headers not found under ${TOBASA_PROTOBUF_INCLUDE_DIRS}; check TOBASA_PROTOBUF_DIR")
      endif()

      if(MSVC)
         set(TOBASA_PROTOBUF_LIBRARIES optimized "${TOBASA_PROTOBUF_DIR}/lib/libprotobuf.lib" debug "${TOBASA_PROTOBUF_DIR}/debug/lib/libprotobufd.lib")
      else()
         set(TOBASA_PROTOBUF_LIBRARIES "${TOBASA_PROTOBUF_DIR}/lib/libprotobuf.a")
      endif()
      set(TOBASA_PROTOBUF_FOUND TRUE)

   elseif(_TOBASA_PROTOBUF_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding Protobuf with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding Protobuf with find_package")
      endif()

      set(TOBASA_PROTOBUF_INCLUDE_DIRS "${Protobuf_INCLUDE_DIRS}")
      set(TOBASA_PROTOBUF_LIBRARIES    "protobuf::libprotobuf")
      set(TOBASA_PROTOBUF_FOUND        TRUE)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      set(protobuf_BUILD_TESTS           OFF CACHE BOOL "" FORCE)
      set(protobuf_BUILD_SHARED_LIBS     OFF CACHE BOOL "" FORCE)
      set(protobuf_BUILD_LIBPROTOC       OFF CACHE BOOL "" FORCE)
      set(protobuf_BUILD_PROTOC_BINARIES OFF CACHE BOOL "" FORCE)
      set(protobuf_WITH_ZLIB             OFF CACHE BOOL "" FORCE)

      if(MSVC)
         if(TOBASA_BUILD_SHARED_LIB)
            set(protobuf_MSVC_STATIC_RUNTIME OFF CACHE BOOL "" FORCE)
         else()
            set(protobuf_MSVC_STATIC_RUNTIME ON  CACHE BOOL "" FORCE)
         endif()
      endif()

      check_deps_lib_source_archive("protobuf" "${TOBASA_PROTOBUF_VERSION}" _has_protobuf_archive _protobuf_archive)
      if(_has_protobuf_archive)
         message(STATUS "tobasa Using Protobuf Archive ${_protobuf_archive}")
         extract_deps_lib_source_archive("${_protobuf_archive}" "${CMAKE_BINARY_DIR}/_deps/protobuf-src" protobuf_SOURCE_DIR)
         set(protobuf_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/protobuf-build")
         add_subdirectory("${protobuf_SOURCE_DIR}" "${protobuf_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching Protobuf ${TOBASA_PROTOBUF_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            protobuf
            URL           "https://github.com/protocolbuffers/protobuf/archive/refs/tags/v${TOBASA_PROTOBUF_VERSION}.tar.gz"
            DOWNLOAD_NAME "protobuf-${TOBASA_PROTOBUF_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            EXCLUDE_FROM_ALL
         )
         FetchContent_MakeAvailable(protobuf)
      endif()

      set(TOBASA_PROTOBUF_INCLUDE_DIRS "${protobuf_SOURCE_DIR}/src")
      set(TOBASA_PROTOBUF_LIBRARIES    "libprotobuf")
      set(TOBASA_PROTOBUF_FOUND        TRUE)

      set(TOBASA_PROTOBUF_BUILT_FROM_SOURCE TRUE)
      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa Protobuf include dirs    : ${TOBASA_PROTOBUF_INCLUDE_DIRS}")
   message(STATUS "tobasa Protobuf libraries       : ${TOBASA_PROTOBUF_LIBRARIES}")

   tbrecord_configure_dependency("PROTOBUF" "${TOBASA_PROTOBUF_VERSION}" "${Protobuf_VERSION}" "${_TOBASA_PROTOBUF_SYSTEM_FOUND}" "${TOBASA_PROTOBUF_BUILT_FROM_SOURCE}" "${TOBASA_USE_PREBUILT_PROTOBUF}" "")

endmacro()   