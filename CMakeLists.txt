cmake_minimum_required(VERSION 3.24)
include(CMakeDependentOption)
cmake_policy(SET CMP0091 NEW)
if(POLICY CMP0169)
   cmake_policy(SET CMP0169 OLD)
endif()

option(TOBASA_FIND_DEPS
           "Use `find_package()` for including Tobasa dependencies."  OFF)
# Valid only when using the MSVC compiler
option(TOBASA_BUILD_WITH_VCPKG 
                     "Build Tobasa with VCPKG libraries"              OFF )
# When OFF, build Tobasa as static libraries and link against the static MSVC runtime
option(TOBASA_BUILD_SHARED_LIB 
  "Build Tobasa as a shared library and use the dynamic MSVC runtime" ON )

# Build Tobasa as single shared library
CMAKE_DEPENDENT_OPTION(TOBASA_BUILD_MONOLITHIC_SHARED_LIB
                     "Build Tobasa modules into one shared library"   OFF
                     "TOBASA_BUILD_SHARED_LIB" OFF)

# Database Drivers
option(TOBASA_SQL_USE_PGSQL      "Enable PostgreSQL driver"           ON )
option(TOBASA_SQL_USE_ADODB      "Enable ADO driver"                  ON )
option(TOBASA_SQL_USE_ODBC       "Enable ODBC driver"                 ON )
option(TOBASA_SQL_USE_SQLITE     "Enable SQLite driver"               ON )
option(TOBASA_SQL_USE_MYSQL      "Enable MariaDB driver"              ON )

option(TOBASA_HTTP_USE_HTTP2     "Enable HTTP/2 support"              ON )
option(TOBASA_BUILD_LIS_ENGINE   "Build LIS Engine"                   ON )

option(TOBASA_BUILD_SAMPLES      "Build Sample apps"                  ON )

option(TOBASA_BUILD_TESTS        "Build Test Module"                  ON )
option(TOBASA_BUILD_TESTS_SQLDB_INTEGRATION
                                 "Build database integration tests"   ON )

option(TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF 
                                 "Build Test Websocket with protobuf" ON )

CMAKE_DEPENDENT_OPTION(TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF 
                                 "Build Test Websocket with protobuf" ON
                                 "TOBASA_BUILD_TESTS" OFF )

option(TOBASA_BUILD_IN_MEMORY_RESOURCES 
                                 "Whether to use compiled resources"  ON )
option(TOBASA_BUILD_IN_MEMORY_TZDB      
                     "Whether to use compiled timezone data"          ON )

option(TOBASA_USE_SQLITE3_MC
   "Use SQLite3 MC instead of official SQLite3"                       OFF)

# When these PREBUILT lib OFF, we build from source
option(TOBASA_USE_PREBUILT_OPENSSL       ""                           OFF)
option(TOBASA_SQL_USE_PREBUILT_LIBPQ     ""                           OFF)
option(TOBASA_USE_PREBUILT_ZLIB          ""                           OFF)
option(TOBASA_USE_PREBUILT_MINIZIP       ""                           OFF)
option(TOBASA_USE_PREBUILT_SQLITE3       ""                           OFF)
option(TOBASA_USE_PREBUILT_PROTOBUF      ""                           OFF)
option(TOBASA_HTTP_USE_PREBUILT_NGHTTP2  ""                           OFF)
option(TOBASA_SQL_USE_PREBUILT_MARIADB   ""                           OFF)


option(TOBASA_CREATE_PACKAGE_OUTPUT_DIR
            "Create a package directory bundle"                       OFF)
option(TOBASA_INSTALL_RUNTIME_DEPENDENCIES
    "Install Windows runtime dependencies for shared-library builds"  ON )
option(TOBASA_INSTALL_DEPENDENCIES
        "Install built-from-source dependency libraries and headers"  ON )


# -----------------------------------------------------------------------
if(TOBASA_FIND_DEPS AND WIN32)
   message(FATAL_ERROR "TOBASA_FIND_DEPS is not supported on Windows")
endif()

set(TOBASA_FRAMEWORK_MASTER_PROJECT OFF)
if(CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
   set(TOBASA_FRAMEWORK_MASTER_PROJECT ON)
endif()

set(TOBASA_FRAMEWORK_ROOTDIR     "${CMAKE_CURRENT_SOURCE_DIR}")
set(TOBASA_FRAMEWORK_BINARY_DIR  "${CMAKE_CURRENT_BINARY_DIR}")
if(NOT DEFINED TOBASA_EXTERNAL_DEPS_DIR)
   set(TOBASA_EXTERNAL_DEPS_DIR  "${TOBASA_FRAMEWORK_ROOTDIR}/src/ext")
endif()

if(NOT DEFINED TOBASA_PACKAGE_OUTPUT_DIR)
   set(TOBASA_PACKAGE_OUTPUT_DIR ${TOBASA_FRAMEWORK_ROOTDIR}/_output 
       CACHE STRING "Location of package directory" )
endif()

set(TOBASA_DEPENDENCIES_DOWNLOAD_DIR
   "${TOBASA_FRAMEWORK_ROOTDIR}/_downloads"
   CACHE PATH "Directory for downloaded third-party dependencies")
file(MAKE_DIRECTORY "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}")

include(cmake/tobasa_versions.cmake)

# External library deps location
# Must included before project(), because 
# CMAKE_TOOLCHAIN_FILE must be defined before the first project() call and before CMake starts configuring
# so we have correct path for required libs when building with MSVC or VCPKG
include("CMakeDefaults.txt")

if(TOBASA_BUILD_WITH_VCPKG)
   set(_vcpkg_triplet   "x64-windows-${_msvs_link}-${_msvs_ver}")
   set(_vcpkg_overlay   "d:/vcpkg/my_ports_${_msvs_ver}")
   set(_vcpkg_toolchain "d:/vcpkg/scripts/buildsystems/vcpkg.cmake" )

   set(VCPKG_TARGET_TRIPLET ${_vcpkg_triplet}   CACHE STRING "VCPKG triplet to use"     FORCE)
   set(VCPKG_OVERLAY_PORTS  ${_vcpkg_overlay}   CACHE STRING "VCPKG custom port folder" FORCE)
   set(VCPKG_TOOLCHAIN_FILE ${_vcpkg_toolchain} CACHE STRING "VCPKG toolchain file"     FORCE)
   set(CMAKE_TOOLCHAIN_FILE ${VCPKG_TOOLCHAIN_FILE})
endif() 

# -------------------------------------------------------
# Global MSVC runtime to the selected library type.
if(TOBASA_BUILD_SHARED_LIB)
   set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>DLL")
else()
   set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()
# -------------------------------------------------------
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   cmake_policy(SET CMP0079 NEW)
endif()
# -------------------------------------------------------
if(TOBASA_BUILD_SHARED_LIB AND NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB AND TOBASA_SQL_USE_MYSQL)
   set(TOBASA_SQL_USE_MARIADB_DLL    ON  CACHE BOOL "" FORCE)
elseif(TOBASA_SQL_USE_MYSQL)
   set(TOBASA_SQL_USE_MARIADB_DLL    OFF CACHE BOOL "" FORCE)
endif()
# -------------------------------------------------------
if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
   set(TOBASA_USE_PREBUILT_OPENSSL   OFF CACHE BOOL "" )
   set(TOBASA_SQL_USE_PREBUILT_LIBPQ OFF CACHE BOOL "" )
endif()
# -------------------------------------------------------


# Build OpenSSL and Libpq
include(cmake/prepare_deps/build_dependencies.cmake)


# -------------------------------------------------------
# Our Framework project
# -------------------------------------------------------
project(TobasaFramework VERSION 1.0
   DESCRIPTION "Modular C++ libraries for building HTTP services, SQL-backed applications, and laboratory instrument integrations")

include(cmake/configuration_summary.cmake)
include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

if(TOBASA_BUILD_WITH_VCPKG AND NOT MSVC)
   message(FATAL_ERROR "VCPKG only valid for building with MSVC")
endif()

include(cmake/tobasa_set_cmake_and_cpp_features.cmake NO_POLICY_SCOPE)

# Prebuilt libraries

if(TOBASA_OPENSSL_PREBUILT_BY_SCRIPT)
   set(TOBASA_OPENSSL_DIR       ${TOBASA_OPENSSL_BUILD_INSTALL_DIR})
elseif(TOBASA_USE_PREBUILT_OPENSSL AND NOT TOBASA_OPENSSL_PREBUILT_BY_SCRIPT)
   set(TOBASA_OPENSSL_DIR       ${TOBASA_OPENSSL_DIR_DEF} )
endif()

if(TOBASA_LIBPQ_PREBUILT_BY_SCRIPT)
   set(TOBASA_LIBPQ_DIR         ${TOBASA_LIBPQ_BUILD_INSTALL_DIR} )
elseif(TOBASA_SQL_USE_PREBUILT_LIBPQ AND NOT TOBASA_LIBPQ_PREBUILT_BY_SCRIPT)
   set(TOBASA_LIBPQ_DIR         ${TOBASA_LIBPQ_DIR_DEF} )
endif()

if(TOBASA_USE_PREBUILT_ZLIB)
   set(TOBASA_ZLIB_DIR          ${TOBASA_ZLIB_DIR_DEF} )
endif()
if(TOBASA_USE_PREBUILT_MINIZIP)
   set(TOBASA_MINIZIP_DIR       ${TOBASA_MINIZIP_DIR_DEF} )
endif()
if(TOBASA_USE_PREBUILT_SQLITE3)
   set(TOBASA_SQLITE3_DIR       ${TOBASA_SQLITE3_DIR_DEF} )
endif()
if(TOBASA_USE_PREBUILT_PROTOBUF)
   set(TOBASA_PROTOBUF_DIR      ${TOBASA_PROTOBUF_DIR_DEF} )
endif()
if(TOBASA_HTTP_USE_PREBUILT_NGHTTP2)
   set(TOBASA_HTTP2_DIR         ${TOBASA_HTTP2_DIR_DEF} )
endif()
if(TOBASA_SQL_USE_PREBUILT_MARIADB)
   set(TOBASA_MARIADB_DIR       ${TOBASA_MARIADB_DIR_DEF} )
endif()

include(cmake/utils.cmake)

# Zlib library
include(cmake/tobasa_zlib.cmake)
tobasa_configure_zlib()

# SQLite3 library
include(cmake/tobasa_sqlite3.cmake)
tobasa_configure_sqlite3()

# OpenSSL library
include(cmake/tobasa_openssl.cmake)
tobasa_configure_openssl()


# Disable selected MSVC C++ warnings.
if(MSVC)
   add_compile_options(
      "$<$<COMPILE_LANGUAGE:CXX>:/utf-8>"   # Required by the bundled fmt headers
      "$<$<COMPILE_LANGUAGE:CXX>:/wd4251>"  # DLL interface warning
      "$<$<COMPILE_LANGUAGE:CXX>:/wd4275>"  # Non-DLL base class warning
      "$<$<COMPILE_LANGUAGE:CXX>:/wd4566>"  # Character encoding warning
   )
endif()

include(cmake/tobasa_stage_shared_runtime.cmake)

if(TOBASA_BUILD_TESTS)
   include(cmake/tobasa_testing.cmake)
endif()


# Ensure all dependency targets are available for INSTALL_INTERFACE property
foreach(_dependency IN ITEMS
   asio  nlohmann  utf8cpp     jwt_cpp  fmt         date_headers  date  openssl
   zlib  nghttp2   postgresql  sqlite3  sqlite3mc   mariadb       odbc  spdlog
   dcmtk minizip)
   if(NOT TARGET TobasaDeps::${_dependency})
      add_library(TobasaDeps::${_dependency} INTERFACE IMPORTED GLOBAL)
   endif()
endforeach()


if(TOBASA_FRAMEWORK_MASTER_PROJECT)
   # Docs only available if this is the main app
   find_package(Doxygen)
   if(Doxygen_FOUND)
      add_subdirectory(docs)
   else()
      message(STATUS "tobasa Doxygen not found, skipping documentation build")
   endif()
endif()

# Apply target-specific runtime output directories after dependency setup so
# bundled dependencies keep their own output layout.
tobasa_set_target_output_directories()

# -------------------------------------------------------
# Build helpers tools
# -------------------------------------------------------
# File to C Array generator
add_executable(generate_resources_file ${PROJECT_SOURCE_DIR}/cmake/generate_resources.cpp)
target_compile_features(generate_resources_file PUBLIC cxx_std_17)

# Time Zone Database to C Array generator
add_executable(generate_tzdata_assets_file ${PROJECT_SOURCE_DIR}/cmake/generate_tzdata_assets.cpp)
target_compile_features(generate_tzdata_assets_file PUBLIC cxx_std_17)

# Build Info generator
add_executable(generate_build_info ${PROJECT_SOURCE_DIR}/cmake/generate_build_info.cpp)
target_compile_features(generate_build_info PUBLIC cxx_std_17)


# -------------------------------------------------------
# Projects to build
# -------------------------------------------------------
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   add_subdirectory(src/monolithic)
endif()

# Tobasa core libs
add_subdirectory(src/tobasa)
add_subdirectory(src/tobasasql)
add_subdirectory(src/tobasahttp)
add_subdirectory(src/tobasaweb)

if(TOBASA_BUILD_LIS_ENGINE)
   add_subdirectory(src/tobasalis)
endif()

if(TOBASA_BUILD_SHARED_LIB)
   add_subdirectory(src/plugins)
endif()

add_subdirectory(src/app_server)

if(TOBASA_BUILD_SAMPLES)
   add_subdirectory(src/samples)
endif()

# -------------------------------------------------------
tbsave_build_variables()

include(cmake/install_rules.cmake)

tbprint_configuration_summary()