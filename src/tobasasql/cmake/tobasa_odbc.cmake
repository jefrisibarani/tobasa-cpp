macro(tobasa_configure_odbc)

   set(TOBASA_ODBC_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_ODBC_SYSTEM_FOUND FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG OR WIN32)
      find_package(ODBC ${TOBASA_LIBXML2_VERSION_MIN} QUIET)
      if(ODBC_FOUND)
         set(_TOBASA_ODBC_SYSTEM_FOUND TRUE)
      elseif(WIN32)
         find_package(ODBC REQUIRED)
      else()
         message(STATUS "tobasasql System ODBC not found; building unixODBC ${TOBASA_ODBC_VERSION} from source")
      endif()
   endif()

   if(_TOBASA_ODBC_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasasql Finding ODBC with find_package VCPKG")
      else()
         message(STATUS "tobasasql Finding ODBC with find_package")
      endif()

      set(TOBASA_ODBC_INCLUDE_DIRS  "${ODBC_INCLUDE_DIRS}")
      set(TOBASA_ODBC_LIBRARIES      ODBC::ODBC)

   else()
      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()
      include(ExternalProject)

      check_deps_lib_source_archive("unixODBC" "${TOBASA_ODBC_VERSION}" _has_unixodbc_archive _unixodbc_archive)
      if(_has_unixodbc_archive)
         message(STATUS "tobasasql Using unixODBC Archive ${_unixodbc_archive}")
         extract_deps_lib_source_archive("${_unixodbc_archive}" "${CMAKE_BINARY_DIR}/_deps/unixodbc-src" TOBASA_ODBC_SOURCE_DIR)
      else()
         message(STATUS "tobasasql Fetching unixODBC ${TOBASA_ODBC_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            unixodbc
            URL           "https://www.unixodbc.org/unixODBC-${TOBASA_ODBC_VERSION}.tar.gz"
            DOWNLOAD_NAME "unixODBC-${TOBASA_ODBC_VERSION}.tar.gz"
            DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         )
         FetchContent_GetProperties(unixodbc)
         if(NOT unixodbc_POPULATED)
            FetchContent_Populate(unixodbc)
         endif()
         set(TOBASA_ODBC_SOURCE_DIR "${unixodbc_SOURCE_DIR}")
      endif()

      if(NOT EXISTS "${TOBASA_ODBC_SOURCE_DIR}/configure")
         message(FATAL_ERROR "unixODBC configure script not found under ${TOBASA_ODBC_SOURCE_DIR}")
      endif()

      find_program(TOBASA_MAKE_EXECUTABLE NAMES gmake make REQUIRED)
      set(TOBASA_ODBC_INSTALL_DIR "${CMAKE_BINARY_DIR}/_deps/unixodbc-install")

      if(TOBASA_BUILD_SHARED_LIB AND NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
         set(_odbc_library_type SHARED)
         set(_odbc_library_prefix "${CMAKE_SHARED_LIBRARY_PREFIX}")
         set(_odbc_library_suffix "${CMAKE_SHARED_LIBRARY_SUFFIX}")
         set(_odbc_library_options --enable-shared --disable-static)
      else()
         set(_odbc_library_type STATIC)
         set(_odbc_library_prefix "${CMAKE_STATIC_LIBRARY_PREFIX}")
         set(_odbc_library_suffix "${CMAKE_STATIC_LIBRARY_SUFFIX}")
         set(_odbc_library_options --disable-shared --enable-static)
      endif()
      set(_odbc_library           "${TOBASA_ODBC_INSTALL_DIR}/lib/${_odbc_library_prefix}odbc${_odbc_library_suffix}")
      file(MAKE_DIRECTORY         "${TOBASA_ODBC_INSTALL_DIR}/include" "${TOBASA_ODBC_INSTALL_DIR}/lib")

      # Touch these autotools inputs so archive timestamps do not trigger regeneration.
      file(GLOB_RECURSE _unixodbc_generated_files LIST_DIRECTORIES FALSE
         "${TOBASA_ODBC_SOURCE_DIR}/aclocal.m4"
         "${TOBASA_ODBC_SOURCE_DIR}/configure"
         "${TOBASA_ODBC_SOURCE_DIR}/config.h.in"
         "${TOBASA_ODBC_SOURCE_DIR}/Makefile.in")

      ExternalProject_Add(tobasa_unixodbc_external
         SOURCE_DIR       "${TOBASA_ODBC_SOURCE_DIR}"
         PREFIX           "${CMAKE_BINARY_DIR}/_deps/unixodbc"
         BUILD_IN_SOURCE  TRUE
         PATCH_COMMAND    "${CMAKE_COMMAND}" -E touch ${_unixodbc_generated_files}
         CONFIGURE_COMMAND
            "${CMAKE_COMMAND}" -E env "CC=${CMAKE_C_COMPILER}" "CFLAGS=-fPIC"
            <SOURCE_DIR>/configure
            "--prefix=${TOBASA_ODBC_INSTALL_DIR}"
            "--libdir=${TOBASA_ODBC_INSTALL_DIR}/lib"
            ${_odbc_library_options}
            --disable-drivers
            --disable-driver-config
            --disable-readline
            --disable-editline
         BUILD_COMMAND    "${TOBASA_MAKE_EXECUTABLE}" install
         INSTALL_COMMAND  ""
         BUILD_BYPRODUCTS "${_odbc_library}"
      )

      if(NOT TARGET ODBC::ODBC)
         add_library(ODBC::ODBC ${_odbc_library_type} IMPORTED GLOBAL)
         set_target_properties(ODBC::ODBC PROPERTIES
            IMPORTED_LOCATION "${_odbc_library}"
            INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_ODBC_INSTALL_DIR}/include")
      endif()

      if(_odbc_library_type STREQUAL "STATIC")
         # The static unixODBC archive does not carry its private libltdl dependency.
         find_library(_tobasa_odbc_ltdl_library NAMES ltdl REQUIRED)
         set_property(TARGET ODBC::ODBC APPEND PROPERTY
            INTERFACE_LINK_LIBRARIES "${_tobasa_odbc_ltdl_library}")
      endif()

      add_dependencies(ODBC::ODBC tobasa_unixodbc_external)

      set(TOBASA_ODBC_INCLUDE_DIRS        "${TOBASA_ODBC_INSTALL_DIR}/include")
      set(TOBASA_ODBC_LIBRARIES           ODBC::ODBC)
      set(TOBASA_ODBC_BUILT_FROM_SOURCE   TRUE)
      set(ODBC_FOUND                      TRUE)
      set(ODBC_VERSION                    "${TOBASA_ODBC_VERSION}")
      set(ODBC_INCLUDE_DIRS               "${TOBASA_ODBC_INCLUDE_DIRS}")
      set(ODBC_LIBRARIES                  "${TOBASA_ODBC_LIBRARIES}")
   endif()

   message(STATUS "tobasasql ODBC include dirs    : ${TOBASA_ODBC_INCLUDE_DIRS}")
   message(STATUS "tobasasql ODBC libraries       : ${TOBASA_ODBC_LIBRARIES}")

   set(_tobasa_odbc_pinned_version "unknown")
   if(TOBASA_ODBC_BUILT_FROM_SOURCE)
      set(_tobasa_odbc_pinned_version "${TOBASA_ODBC_VERSION}")
   endif()

   tbrecord_configure_dependency("ODBC" "${_tobasa_odbc_pinned_version}" "${ODBC_VERSION}" "${_TOBASA_ODBC_SYSTEM_FOUND}" "${TOBASA_ODBC_BUILT_FROM_SOURCE}" "" "")

   set(TOBASA_ODBC_BUILT_FROM_SOURCE "${TOBASA_ODBC_BUILT_FROM_SOURCE}" PARENT_SCOPE)
   if(TOBASA_ODBC_BUILT_FROM_SOURCE)
      set(TOBASA_ODBC_INSTALL_DIR "${TOBASA_ODBC_INSTALL_DIR}" PARENT_SCOPE)
   endif()
   restore_cmake_pic_state()
endmacro()