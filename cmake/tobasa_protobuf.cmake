macro(tobasa_configure_protobuf)

   set(PROTOBUF_VERSION_TAG "v21.12")
   set(TOBASA_PROTOBUF_BUILT_FROM_SOURCE FALSE)

   check_cmake_project("${TOBASA_EXTERNAL_DEPS_DIR}/protobuf" "${PROTOBUF_VERSION_TAG}" _has_bundled_protobuf)
   if(_has_bundled_protobuf)
      message(STATUS "tobasa Has bundled Protobuf")
   endif()

   if(TOBASA_USE_PREBUILT_PROTOBUF)
      message(STATUS "tobasa Using prebuilt Protobuf")

      if(NOT DEFINED TOBASA_PROTOBUF_DIR)
         set(TOBASA_PROTOBUF_DIR "${TOBASA_PROTOBUF_DIR_DEF}")
      endif()

      set(TOBASA_PROTOBUF_INCLUDE_DIRS "${TOBASA_PROTOBUF_DIR}/include")
      if(NOT EXISTS "${TOBASA_PROTOBUF_INCLUDE_DIRS}/google/protobuf/port_def.inc")
         message(FATAL_ERROR
            "Protobuf headers not found under ${TOBASA_PROTOBUF_INCLUDE_DIRS}; "
            "check TOBASA_PROTOBUF_DIR")
      endif()

      if(MSVC)
         set(TOBASA_PROTOBUF_LIBRARIES
            optimized "${TOBASA_PROTOBUF_DIR}/lib/libprotobuf.lib"
            debug "${TOBASA_PROTOBUF_DIR}/debug/lib/libprotobufd.lib")
      else()
         set(TOBASA_PROTOBUF_LIBRARIES "${TOBASA_PROTOBUF_DIR}/lib/libprotobuf.a")
      endif()
      set(TOBASA_PROTOBUF_FOUND TRUE)

   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding Protobuf with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding Protobuf with find_package")
      endif()

      find_package(Protobuf REQUIRED)
      set(TOBASA_PROTOBUF_INCLUDE_DIRS "${Protobuf_INCLUDE_DIRS}")
      set(TOBASA_PROTOBUF_LIBRARIES "protobuf::libprotobuf")
      set(TOBASA_PROTOBUF_FOUND TRUE)

   else()
      set(protobuf_BUILD_TESTS           OFF CACHE BOOL "" FORCE)
      set(protobuf_BUILD_SHARED_LIBS     OFF CACHE BOOL "" FORCE)
      set(protobuf_BUILD_LIBPROTOC       OFF CACHE BOOL "" FORCE)
      set(protobuf_BUILD_PROTOC_BINARIES OFF CACHE BOOL "" FORCE)
      set(protobuf_WITH_ZLIB             OFF CACHE BOOL "" FORCE)

      if(MSVC)
         if(TOBASA_BUILD_SHARED_LIB)
            set(protobuf_MSVC_STATIC_RUNTIME OFF CACHE BOOL "" FORCE)
         else()
            set(protobuf_MSVC_STATIC_RUNTIME ON CACHE BOOL "" FORCE)
         endif()
      endif()

      if(_has_bundled_protobuf)
         message(STATUS "tobasa Using bundled Protobuf ${PROTOBUF_VERSION_TAG}")
         set(TOBASA_USE_BUNDLED_PROTOBUF TRUE)
         set(protobuf_SOURCE_DIR "${TOBASA_EXTERNAL_DEPS_DIR}/protobuf")
         set(protobuf_BINARY_DIR "${CMAKE_BINARY_DIR}/_exts/protobuf")
         add_subdirectory("${protobuf_SOURCE_DIR}" "${protobuf_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching Protobuf ${PROTOBUF_VERSION_TAG}")
         include(FetchContent)
         FetchContent_Declare(
            protobuf
            #GIT_REPOSITORY https://github.com/protocolbuffers/protobuf.git
            #GIT_TAG        "${PROTOBUF_VERSION_TAG}"
            #GIT_SHALLOW    TRUE
            URL "https://github.com/protocolbuffers/protobuf/archive/refs/tags/${PROTOBUF_VERSION_TAG}.tar.gz"
            EXCLUDE_FROM_ALL
         )
         FetchContent_MakeAvailable(protobuf)
      endif()

      set(TOBASA_PROTOBUF_INCLUDE_DIRS "${protobuf_SOURCE_DIR}/src")
      set(TOBASA_PROTOBUF_LIBRARIES "protobuf::libprotobuf")
      set(TOBASA_PROTOBUF_FOUND TRUE)
      set(TOBASA_PROTOBUF_BUILT_FROM_SOURCE TRUE)
   endif()

   message(STATUS "tobasa Protobuf include dirs    : ${TOBASA_PROTOBUF_INCLUDE_DIRS}")
   message(STATUS "tobasa Protobuf libraries       : ${TOBASA_PROTOBUF_LIBRARIES}")

endmacro()   