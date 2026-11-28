if(POLICY CMP0207)
   cmake_policy(SET CMP0207 NEW)
endif()

include(GNUInstallDirs)
get_filename_component(_TBS_APPSRV_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)

if(NOT TARGET webservice)
   message(FATAL_ERROR "App-server install rules require the webservice target to exist")
endif()

if(NOT WIN32)
   target_compile_definitions(webservice PRIVATE
      TOBASA_INSTALL_LIBDIR="${CMAKE_INSTALL_LIBDIR}")
endif()

# On Windows, install runtime libraries in bin and plugins in bin/plugins.
# Unix layouts keep libraries under lib and use relative RPATHs.
set(_TBS_APPSRV_INSTALL_DIR            "${CMAKE_INSTALL_BINDIR}")
set(_TBS_APPSRV_LIBRARY_INSTALL_DIR    "${CMAKE_INSTALL_LIBDIR}")
set(_TBS_APPSRV_PLUGIN_INSTALL_DIR     "${CMAKE_INSTALL_LIBDIR}/tobasa/plugins")
set(_TBS_APPSRV_RUNTIME_SET            TobasaAppServerRuntimeDependencies)

if(WIN32)
   set(_TBS_APPSRV_LIBRARY_INSTALL_DIR       "${_TBS_APPSRV_INSTALL_DIR}")
   set(_TBS_APPSRV_PLUGIN_INSTALL_DIR        "${_TBS_APPSRV_INSTALL_DIR}/plugins")
elseif(APPLE)
   set(_TBS_APPSRV_EXECUTABLE_INSTALL_RPATH  "@loader_path/../${CMAKE_INSTALL_LIBDIR}")
   set(_TBS_APPSRV_LIBRARY_INSTALL_RPATH     "@loader_path")
   set(_TBS_APPSRV_PLUGIN_INSTALL_RPATH      "@loader_path/../../")
elseif(UNIX)
   set(_TBS_APPSRV_EXECUTABLE_INSTALL_RPATH  "$ORIGIN/../${CMAKE_INSTALL_LIBDIR}")
   set(_TBS_APPSRV_LIBRARY_INSTALL_RPATH     "$ORIGIN")
   set(_TBS_APPSRV_PLUGIN_INSTALL_RPATH      "$ORIGIN/../../")
endif()

if(DEFINED _TBS_APPSRV_EXECUTABLE_INSTALL_RPATH)
   set_target_properties(webservice PROPERTIES
      INSTALL_RPATH "${_TBS_APPSRV_EXECUTABLE_INSTALL_RPATH}"
      INSTALL_RPATH_USE_LINK_PATH OFF)
endif()

if(WIN32)
   set(_TBS_APPSRV_RUNTIME_DIRECTORIES "$<TARGET_FILE_DIR:webservice>")
else()
   set(_TBS_APPSRV_RUNTIME_DIRECTORIES
      "${CMAKE_BINARY_DIR}/bin"
      "${CMAKE_BINARY_DIR}/bin/$<CONFIG>"
      "$<TARGET_FILE_DIR:webservice>")
endif()
set(_TBS_APPSRV_RUNTIME_TARGETS)
set(_TBS_APPSRV_TARGETS_WITH_LOCAL_RUNTIME_PATH
   tobasahttp tobasasql tobasaweb tobasalis tobasadicom tobasa_monolithic)

foreach(_target IN ITEMS
   tobasa tobasahttp tobasasql tobasaweb tobasalis tobasadicom tobasa_monolithic
   sqlite3mc session_store_sqlite_plugin)
   if(TARGET "${_target}")
      get_target_property(_target_type "${_target}" TYPE)
      if(_target_type MATCHES "^(SHARED_LIBRARY|MODULE_LIBRARY)$")
         list(APPEND _TBS_APPSRV_RUNTIME_DIRECTORIES "$<TARGET_FILE_DIR:${_target}>")
         if(NOT _target STREQUAL "session_store_sqlite_plugin")
            list(APPEND _TBS_APPSRV_RUNTIME_TARGETS "${_target}")
         endif()
      endif()
   endif()
endforeach()

if(TOBASA_SQLITE3_BUILT_FROM_SOURCE AND TARGET sqlite3)
   get_target_property(_sqlite3_imported sqlite3 IMPORTED)
   get_target_property(_sqlite3_type sqlite3 TYPE)
   if(NOT _sqlite3_imported AND _sqlite3_type STREQUAL "SHARED_LIBRARY")
      # CMake excludes separately installed targets from runtime dependency sets.
      list(APPEND _TBS_APPSRV_RUNTIME_DIRECTORIES "$<TARGET_FILE_DIR:sqlite3>")
      list(APPEND _TBS_APPSRV_RUNTIME_TARGETS sqlite3)
      list(APPEND _TBS_APPSRV_TARGETS_WITH_LOCAL_RUNTIME_PATH sqlite3)
   endif()
endif()

if(TOBASA_SQL_USE_MYSQL AND TOBASA_SQL_USE_MARIADB_DLL AND TARGET libmariadb)
   get_target_property(_mariadb_target_type libmariadb TYPE)
   if(_mariadb_target_type STREQUAL "SHARED_LIBRARY")
      list(APPEND _TBS_APPSRV_RUNTIME_DIRECTORIES "$<TARGET_FILE_DIR:libmariadb>")
      list(APPEND _TBS_APPSRV_RUNTIME_TARGETS libmariadb)
      list(APPEND _TBS_APPSRV_TARGETS_WITH_LOCAL_RUNTIME_PATH libmariadb)
   endif()
endif()

# Search configured dependency roots and CMake package prefixes when resolving
# runtime libraries. These directories are search paths, not install inputs.
foreach(_dependency_root_var IN ITEMS
      TOBASA_OPENSSL_DIR  TOBASA_LIBPQ_DIR     TOBASA_MARIADB_DIR
      TOBASA_SQLITE3_DIR  TOBASA_PROTOBUF_DIR  TOBASA_HTTP2_DIR
   )
   if(DEFINED ${_dependency_root_var} AND NOT "${${_dependency_root_var}}" STREQUAL "")
      list(APPEND _TBS_APPSRV_RUNTIME_DIRECTORIES
         "${${_dependency_root_var}}/bin"
         "${${_dependency_root_var}}/debug/bin"
         "${${_dependency_root_var}}/lib"
         "${${_dependency_root_var}}/debug/lib")
   endif()
endforeach()

foreach(_package_prefix IN LISTS CMAKE_PREFIX_PATH)
   list(APPEND _TBS_APPSRV_RUNTIME_DIRECTORIES
      "${_package_prefix}/bin"
      "${_package_prefix}/debug/bin"
      "${_package_prefix}/lib"
      "${_package_prefix}/debug/lib")
endforeach()
list(REMOVE_DUPLICATES _TBS_APPSRV_RUNTIME_DIRECTORIES)

set(_TBS_APPSRV_PRE_EXCLUDE_REGEXES)
set(_TBS_APPSRV_POST_EXCLUDE_REGEXES)
# Exclude known operating-system runtime libraries so the app package contains
# application dependencies rather than platform-provided libraries.
if(WIN32)
   list(APPEND _TBS_APPSRV_PRE_EXCLUDE_REGEXES
      "^api-ms-win-.*"
      "^ext-ms-.*")
   list(APPEND _TBS_APPSRV_POST_EXCLUDE_REGEXES
      ".*[Ww]indows[/\\][Ss]ystem32[/\\].*"
      ".*[Ww]indows[/\\][Ss]ysWOW64[/\\].*")
   if(TOBASA_BUILD_SHARED_LIB)
      # Use the webservice output as the canonical staged copy of runtime DLLs.
      foreach(_target IN LISTS _TBS_APPSRV_RUNTIME_TARGETS)
         list(APPEND _TBS_APPSRV_POST_EXCLUDE_REGEXES
            ".*/${_target}/.*")
      endforeach()
      if(TARGET session_store_sqlite_plugin)
         list(APPEND _TBS_APPSRV_POST_EXCLUDE_REGEXES
            ".*/session_store_sqlite_plugin/.*")
      endif()
   endif()
elseif(APPLE)
   list(APPEND _TBS_APPSRV_POST_EXCLUDE_REGEXES
      "^/System/Library/.*"
      "^/usr/lib/.*")
elseif(UNIX)
   # Package-managed dependencies remain external when using system packages.
   if(TOBASA_FIND_DEPS)
      list(APPEND _TBS_APPSRV_POST_EXCLUDE_REGEXES
         "^/(usr/)?lib(32|64)?/.*"
         "^/usr/local/lib(32|64)?/.*")
   endif()
   list(APPEND _TBS_APPSRV_POST_EXCLUDE_REGEXES
      ".*/libc(-[0-9][^/]*)?\\.so(\\..*)?$"
      ".*/libm(-[0-9][^/]*)?\\.so(\\..*)?$"
      ".*/libpthread(-[0-9][^/]*)?\\.so(\\..*)?$"
      ".*/libdl(-[0-9][^/]*)?\\.so(\\..*)?$"
      ".*/librt(-[0-9][^/]*)?\\.so(\\..*)?$"
      ".*/libgcc_s\\.so(\\..*)?$"
      ".*/libstdc\\+\\+\\.so(\\..*)?$"
      ".*/ld[^/]*\\.so(\\..*)?$")
endif()

set(_TBS_APPSRV_RUNTIME_FILTERS)
if(_TBS_APPSRV_PRE_EXCLUDE_REGEXES)
   list(APPEND _TBS_APPSRV_RUNTIME_FILTERS
      PRE_EXCLUDE_REGEXES ${_TBS_APPSRV_PRE_EXCLUDE_REGEXES})
endif()
if(_TBS_APPSRV_POST_EXCLUDE_REGEXES)
   list(APPEND _TBS_APPSRV_RUNTIME_FILTERS
      POST_EXCLUDE_REGEXES ${_TBS_APPSRV_POST_EXCLUDE_REGEXES})
endif()

# Collect runtime dependencies for the executable and the shared Tobasa
# libraries that are installed with the app server.
install(TARGETS webservice
   RUNTIME_DEPENDENCY_SET ${_TBS_APPSRV_RUNTIME_SET}
   RUNTIME DESTINATION    "${_TBS_APPSRV_INSTALL_DIR}"
   COMPONENT              TobasaAppServer)

if(_TBS_APPSRV_RUNTIME_TARGETS)
   foreach(_target IN LISTS _TBS_APPSRV_RUNTIME_TARGETS)
      if(DEFINED _TBS_APPSRV_LIBRARY_INSTALL_RPATH AND
         _target IN_LIST _TBS_APPSRV_TARGETS_WITH_LOCAL_RUNTIME_PATH)
         set_target_properties("${_target}" PROPERTIES
            INSTALL_RPATH "${_TBS_APPSRV_LIBRARY_INSTALL_RPATH}"
            INSTALL_RPATH_USE_LINK_PATH OFF)
      endif()
   endforeach()

   install(TARGETS ${_TBS_APPSRV_RUNTIME_TARGETS}
      RUNTIME_DEPENDENCY_SET ${_TBS_APPSRV_RUNTIME_SET}
      RUNTIME DESTINATION    "${_TBS_APPSRV_INSTALL_DIR}"
      COMPONENT              TobasaAppServer
      LIBRARY DESTINATION    "${_TBS_APPSRV_LIBRARY_INSTALL_DIR}"
      COMPONENT              TobasaAppServer)
endif()

# Install the SQLite session-store plugin separately so it lands in the
# platform-specific plugin directory.
if(TOBASA_BUILD_SHARED_LIB)
   if(NOT TARGET session_store_sqlite_plugin)
      message(FATAL_ERROR "Include app-server install rules after session_store_sqlite_plugin is defined")
   endif()

   if(DEFINED _TBS_APPSRV_PLUGIN_INSTALL_RPATH)
      set_target_properties(session_store_sqlite_plugin PROPERTIES
         INSTALL_RPATH "${_TBS_APPSRV_PLUGIN_INSTALL_RPATH}"
         INSTALL_RPATH_USE_LINK_PATH OFF)
   endif()
   install(TARGETS session_store_sqlite_plugin
      RUNTIME_DEPENDENCY_SET ${_TBS_APPSRV_RUNTIME_SET}
      RUNTIME DESTINATION    "${_TBS_APPSRV_PLUGIN_INSTALL_DIR}"
      LIBRARY DESTINATION    "${_TBS_APPSRV_PLUGIN_INSTALL_DIR}"
      COMPONENT              TobasaAppServer)
endif()

install(RUNTIME_DEPENDENCY_SET ${_TBS_APPSRV_RUNTIME_SET}
   ${_TBS_APPSRV_RUNTIME_FILTERS}
   DIRECTORIES           ${_TBS_APPSRV_RUNTIME_DIRECTORIES}
   RUNTIME DESTINATION   "${_TBS_APPSRV_INSTALL_DIR}"
   COMPONENT             TobasaAppServer
   LIBRARY DESTINATION   "${_TBS_APPSRV_LIBRARY_INSTALL_DIR}"
   COMPONENT             TobasaAppServer
   FRAMEWORK DESTINATION "${_TBS_APPSRV_LIBRARY_INSTALL_DIR}"
   COMPONENT             TobasaAppServer)

if(UNIX AND NOT APPLE)
   # Rewrite RPATHs on prebuilt shared dependencies so they resolve from the
   # app-server library directory after installation.
   if(CMAKE_READELF)
      set(_TBS_APPSRV_READELF "${CMAKE_READELF}")
   else()
      find_program(_TBS_APPSRV_READELF NAMES readelf llvm-readelf)
   endif()

   function(_TBS_APPSRV_rewrite_runtime_rpath source_library)
      if(NOT EXISTS "${source_library}")
         return()
      endif()
      if(NOT _TBS_APPSRV_READELF)
         message(FATAL_ERROR "readelf is required to make app-server runtime RPATHs relocatable")
      endif()

      get_filename_component(_resolved_source_library "${source_library}" REALPATH)
      get_filename_component(_installed_library "${_resolved_source_library}" NAME)
      execute_process(
         COMMAND "${_TBS_APPSRV_READELF}" -d "${_resolved_source_library}"
         RESULT_VARIABLE _readelf_result
         OUTPUT_VARIABLE _dynamic_info
         ERROR_VARIABLE  _readelf_error)
      if(NOT _readelf_result EQUAL 0)
         message(FATAL_ERROR "Failed to inspect runtime RPATH for ${source_library}: ${_readelf_error}")
      endif()

      string(REPLACE "\n" ";" _dynamic_lines "${_dynamic_info}")
      set(_old_rpath "")
      foreach(_line IN LISTS _dynamic_lines)
         if(_line MATCHES "\\((RUNPATH|RPATH)\\).*\\[([^]]*)\\]")
            set(_old_rpath "${CMAKE_MATCH_2}")
            break()
         endif()
      endforeach()

      if(_old_rpath)
         set(_install_code [=[
if(EXISTS "$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/@_TBS_APPSRV_LIBRARY_INSTALL_DIR@/@_installed_library@")
   file(RPATH_CHANGE
      FILE "$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/@_TBS_APPSRV_LIBRARY_INSTALL_DIR@/@_installed_library@"
      OLD_RPATH "@_old_rpath@"
      NEW_RPATH "$ORIGIN")
endif()
]=])
         string(CONFIGURE "${_install_code}" _install_code @ONLY)
         install(CODE "${_install_code}" COMPONENT TobasaAppServer)
      endif()
   endfunction()

   _TBS_APPSRV_rewrite_runtime_rpath("${TOBASA_LIBPQ_DIR}/lib/libpq.so.5.17")
   _TBS_APPSRV_rewrite_runtime_rpath("${TOBASA_OPENSSL_DIR}/lib/libssl.so.3")
   _TBS_APPSRV_rewrite_runtime_rpath("${TOBASA_OPENSSL_DIR}/lib/libcrypto.so.3")
endif()

# Install runtime data directories and fail early when a required directory is
# missing from the source tree.
function(_TBS_APPSRV_install_directory source_dir destination)
   if(NOT IS_DIRECTORY "${source_dir}")
      message(FATAL_ERROR "App-server runtime data directory not found: ${source_dir}")
   endif()

   install(DIRECTORY "${source_dir}/" DESTINATION "${destination}" COMPONENT TobasaAppServer)
endfunction()

set(_TBS_APPSRV_CONFIGURATION_DIR "${_TBS_APPSRV_INSTALL_DIR}/configuration")
if(EXISTS "${_TBS_APPSRV_SOURCE_DIR}/configuration/appsettings.json" AND
   EXISTS "${_TBS_APPSRV_SOURCE_DIR}/configuration/appsettings_header_rules.json")
   install(FILES
      "${_TBS_APPSRV_SOURCE_DIR}/configuration/appsettings.json"
      "${_TBS_APPSRV_SOURCE_DIR}/configuration/appsettings_header_rules.json"
      DESTINATION "${_TBS_APPSRV_CONFIGURATION_DIR}"
      COMPONENT   TobasaAppServer)
endif()

# Install the common web, view, TLS, and application data used at runtime.
_TBS_APPSRV_install_directory("${_TBS_APPSRV_SOURCE_DIR}/wwwroot"    "${_TBS_APPSRV_INSTALL_DIR}/wwwroot")
_TBS_APPSRV_install_directory("${_TBS_APPSRV_SOURCE_DIR}/views"      "${_TBS_APPSRV_INSTALL_DIR}/views")
_TBS_APPSRV_install_directory("${_TBS_APPSRV_SOURCE_DIR}/tls_asset"  "${_TBS_APPSRV_INSTALL_DIR}/tls_asset")
_TBS_APPSRV_install_directory("${_TBS_APPSRV_SOURCE_DIR}/appdata"    "${_TBS_APPSRV_INSTALL_DIR}/appdata")

# Optional modules add their own configuration and static assets only when
# enabled in the build.

if(TOBASA_BUILD_LIS_ENGINE)
   if(EXISTS "${_TBS_APPSRV_SOURCE_DIR}/configuration/appsettings_lis.json")
      install(FILES "${_TBS_APPSRV_SOURCE_DIR}/configuration/appsettings_lis.json"
              DESTINATION "${_TBS_APPSRV_CONFIGURATION_DIR}"
              COMPONENT TobasaAppServer)
   endif()

   _TBS_APPSRV_install_directory("${_TBS_APPSRV_SOURCE_DIR}/views_lis/lis"       "${_TBS_APPSRV_INSTALL_DIR}/views/lis")
endif()


if(NOT TOBASA_USE_STD_CALENDAR_TZONE AND NOT TOBASA_BUILD_IN_MEMORY_TZDB)
   _TBS_APPSRV_install_directory("${TOBASA_FRAMEWORK_ROOTDIR}/res/tzdata"        "${_TBS_APPSRV_INSTALL_DIR}/tzdata")
endif()


if(EXISTS "${CMAKE_BINARY_DIR}/tobasa_build_info.txt")
   install(FILES "${CMAKE_BINARY_DIR}/tobasa_build_info.txt" DESTINATION "." COMPONENT TobasaAppServer)
endif()