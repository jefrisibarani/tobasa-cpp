function(tbmessage text)
   get_property(_summary GLOBAL PROPERTY TOBASA_TBMESSAGE_CONTENT)
   string(APPEND _summary "${text}\n")
   set_property(GLOBAL PROPERTY TOBASA_TBMESSAGE_CONTENT "${_summary}")
endfunction()

function(tbgetstate out_name prebuilt bundled built_from_source system_found)
   set(_outstate "not configured")

   if(built_from_source AND prebuilt)
      set(_outstate "source build (prebuilt output)")
   elseif(prebuilt)
      set(_outstate "prebuilt")
   elseif(built_from_source)
      set(_outstate "source build")
   elseif(bundled)
      set(_outstate "bundled")
   elseif(system_found)
      if(TOBASA_BUILD_WITH_VCPKG)
         set(_outstate "VCPKG/system")
      else()
         set(_outstate "system")
      endif()
   endif()
   
   set(${out_name} "${_outstate}" PARENT_SCOPE)
endfunction()

function(tbrecord_configure_dependency key pinned_version detected_version
         system_found built_from_source prebuilt bundled)
   string(TOUPPER "${key}" _key)
   set(_state "not configured")
   tbgetstate(_state "${prebuilt}" "${bundled}" "${built_from_source}" "${system_found}")

   if(system_found AND detected_version)
      set(_version "${detected_version}")
   else()
      set(_version "${pinned_version}")
   endif()

   set_property(GLOBAL PROPERTY "TOBASA_CONFIGURE_DEP_${_key}_VERSION"  "${_version}")
   set_property(GLOBAL PROPERTY "TOBASA_CONFIGURE_DEP_${_key}_STATE"    "${_state}")
endfunction()

function(tbsummary_dependency name pinned_version detected_version state)
   set(_version "${pinned_version}")
   if(DEFINED detected_version AND NOT "${detected_version}" STREQUAL "")
      set(_version "${detected_version}")
   elseif(NOT _version)
      set(_version "unknown")
   endif()
   tbmessage("    ${name} ${_version} (${state})")
endfunction()

function(tbsummary_configured_dependency key name fallback_version fallback_state)
   string(TOUPPER "${key}" _key)
   get_property(_version GLOBAL PROPERTY "TOBASA_CONFIGURE_DEP_${_key}_VERSION")
   get_property(_state   GLOBAL PROPERTY "TOBASA_CONFIGURE_DEP_${_key}_STATE")
   if(NOT _version)
      set(_version "${fallback_version}")
   endif()
   if(NOT _state)
      set(_state "${fallback_state}")
   endif()
   tbsummary_dependency("${name}" "${_version}" "" "${_state}")
endfunction()

function(tbprint_configuration_summary)
   tbmessage("Project:")
   tbmessage("  Tobasa Framework ${PROJECT_VERSION}")
   tbmessage("  Source:                         ${TOBASA_FRAMEWORK_ROOTDIR}")
   tbmessage("  Binary:                         ${TOBASA_FRAMEWORK_BINARY_DIR}")
   tbmessage("  External dependencies:          ${TOBASA_EXTERNAL_DEPS_DIR}")
   tbmessage("  Downloads:                      ${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}")
   tbmessage("  Package output:                 ${TOBASA_PACKAGE_OUTPUT_DIR}")

   tbmessage("Toolchain:")
   tbmessage("  CMake:                          ${CMAKE_VERSION}")
   tbmessage("  Generator:                      ${CMAKE_GENERATOR}")
   if(CMAKE_GENERATOR_PLATFORM)
      tbmessage("  Generator platform:             ${CMAKE_GENERATOR_PLATFORM}")
   endif()
   if(CMAKE_BUILD_TYPE)
      tbmessage("  Build type:                     ${CMAKE_BUILD_TYPE}")
   elseif(CMAKE_CONFIGURATION_TYPES)
      string(REPLACE ";" ", " _tobasa_configs "${CMAKE_CONFIGURATION_TYPES}")
      tbmessage("  Configurations:                 ${_tobasa_configs}")
   endif()
   tbmessage("  C compiler:                     ${CMAKE_C_COMPILER_ID} ${CMAKE_C_COMPILER_VERSION} (${CMAKE_C_COMPILER})")
   tbmessage("  C++ compiler:                   ${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION} (${CMAKE_CXX_COMPILER})")
   tbmessage("  C++ standard:                   ${CMAKE_CXX_STANDARD}")
   if(MSVC AND CMAKE_MSVC_RUNTIME_LIBRARY)
      tbmessage("  MSVC runtime:                   ${CMAKE_MSVC_RUNTIME_LIBRARY}")
   endif()
   if(TOBASA_BUILD_WITH_VCPKG)
      tbmessage("  Package manager:                VCPKG")
      if(VCPKG_TARGET_TRIPLET)
         tbmessage("  VCPKG target triplet:           ${VCPKG_TARGET_TRIPLET}")
      endif()
      if(CMAKE_TOOLCHAIN_FILE)
         tbmessage("  Toolchain file:                 ${CMAKE_TOOLCHAIN_FILE}")
      endif()
   elseif(TOBASA_FIND_DEPS)
      tbmessage("  Package discovery:              find_package")
   else()
      tbmessage("  Package discovery:              bundled/source")
   endif()

   tbmessage("System:")
   tbmessage("  Target OS:                      ${CMAKE_SYSTEM_NAME} ${CMAKE_SYSTEM_VERSION} (${CMAKE_SYSTEM_PROCESSOR})")
   tbmessage("  Host OS:                        ${CMAKE_HOST_SYSTEM_NAME} (${CMAKE_HOST_SYSTEM_PROCESSOR})")

   tbmessage("Build options:")
   tbmessage("  Shared library:                 ${TOBASA_BUILD_SHARED_LIB}")
   tbmessage("  Monolithic shared library:      ${TOBASA_BUILD_MONOLITHIC_SHARED_LIB}")
   tbmessage("  LIS engine:                     ${TOBASA_BUILD_LIS_ENGINE}")
   tbmessage("  Samples:                        ${TOBASA_BUILD_SAMPLES}")
   tbmessage("  Tests:                          ${TOBASA_BUILD_TESTS}")
   tbmessage("  Install runtime dependencies:   ${TOBASA_INSTALL_RUNTIME_DEPENDENCIES}")
   tbmessage("  Install dependency libraries:   ${TOBASA_INSTALL_DEPENDENCIES}")

   tbmessage("Tobasa libraries:")
   get_property(_tobasa_install_targets  GLOBAL PROPERTY "TOBASA_INSTALL_TARGET_LIST")
   foreach(_tbslib IN LISTS _tobasa_install_targets)
      if(TARGET "${_tbslib}")
         tbmessage("    ${_tbslib}")
      endif()
   endforeach()

   tbmessage("External dependencies:")

   set(_openssl_state "not configured") #TOBASA_OPENSSL_PREBUILT_BY_SCRIPT
   tbgetstate(_openssl_state "${TOBASA_USE_PREBUILT_OPENSSL}" "" "${TOBASA_OPENSSL_PREBUILT_BY_SCRIPT}" "${OPENSSL_FOUND}")
   tbsummary_dependency("OpenSSL" "${TOBASA_OPENSSL_VERSION}" "${OPENSSL_VERSION}" "${_openssl_state}")

   set(_zlib_state "not configured")
   tbgetstate(_zlib_state "${TOBASA_USE_PREBUILT_ZLIB}" OFF "${TOBASA_ZLIB_BUILT_FROM_SOURCE}" "${_TOBASA_ZLIB_SYSTEM_FOUND}")
   tbsummary_dependency("Zlib" "${TOBASA_ZLIB_VERSION}" "${ZLIB_VERSION_STRING}" "${_zlib_state}")

   tbsummary_dependency("Asio"          "${TOBASA_ASIO_VERSION}"     "" "header library/bundled")
   tbsummary_dependency("nlohmann-json" "${TOBASA_NLOHMANN_VERSION}" "" "header library/bundled")
   tbsummary_dependency("jwt-cpp"       "${TOBASA_JWTCPP_VERSION}"   "" "header library/bundled")
   tbsummary_dependency("utf8cpp"       "${TOBASA_UTF8CPP_VERSION}"  "" "header library/bundled")
   
   tbsummary_configured_dependency("LIBPQ"    "libpq"               "${TOBASA_LIBPQ_VERSION}"     "not configured")
   
   if(TOBASA_BUILD_SQLITE3_MC)
   tbsummary_configured_dependency("SQLITEMC" "SQLite3MC"           "${TOBASA_SQLITE3MC_VERSION}" "not configured")
   else()
   tbsummary_configured_dependency("SQLITE"   "SQLite3"             "${TOBASA_SQLITE3_VERSION}"   "not configured")
   endif()
   
   tbsummary_configured_dependency("PROTOBUF" "Protobuf"            "${TOBASA_PROTOBUF_VERSION}"  "not configured")
   tbsummary_configured_dependency("NGHTTP2"  "nghttp2"             "${TOBASA_NGHTTP2_VERSION}"   "not configured")
   tbsummary_configured_dependency("MARIADB"  "MariaDB Connector/C" "${TOBASA_MARIADB_VERSION}"   "not configured")
   tbsummary_configured_dependency("ODBC"     "ODBC"                "unknown"                     "not configured")
   tbsummary_configured_dependency("MINIZIP"  "MiniZip"             "${TOBASA_MINIZIP_VERSION}"   "not configured")
   tbsummary_configured_dependency("FMT"      "fmt"                 "${TOBASA_FMT_VERSION}"       "not configured")
   tbsummary_configured_dependency("SPDLOG"   "spdlog"              "${TOBASA_SPDLOG_VERSION}"    "not configured")
   tbsummary_configured_dependency("DATE_TZ"  "date/tz"             "${TOBASA_DATE_VERSION}"      "not configured")

   if(TOBASA_BUILD_LIS_ENGINE)
      tbsummary_configured_dependency("LIBXLSXWRITER" "libxlsxwriter" "${TOBASA_XLSXWRITER_VERSION}" "not configured")
   endif()

   if(TOBASA_BUILD_DICOM_ENGINE)
      tbsummary_configured_dependency("LIBHARU"     "libharu"       "${TOBASA_LIBHARU_VERSION}"   "not configured")
      tbsummary_configured_dependency("DCMTK"       "DCMTK"         "${TOBASA_DCMTK_VERSION}"     "not configured")
      tbsummary_configured_dependency("PNG"         "libpng"        "${TOBASA_PNG_VERSION}"       "not configured")
      tbsummary_configured_dependency("JPEG_TURBO"  "libjpeg-turbo" "${TOBASA_JPEGTURBO_VERSION}" "not configured")
      tbsummary_configured_dependency("LIBLZMA"     "liblzma"       "${TOBASA_LIBLZMA_VERSION}"   "not configured")
      tbsummary_configured_dependency("TIFF"        "libtiff"       "${TOBASA_LIBTIFF_VERSION}"   "not configured")
      tbsummary_configured_dependency("LIBXML2"     "libxml2"       "${TOBASA_LIBXML2_VERSION}"   "not configured")
      tbsummary_configured_dependency("OPENJPEG"    "OpenJPEG"      "${TOBASA_OPENJPEG_VERSION}"  "not configured")
      tbsummary_configured_dependency("ICONV"       "libiconv"      "${TOBASA_LIBICONV_VERSION}"  "not configured")
   endif()

   get_property(_summary_content GLOBAL PROPERTY TOBASA_TBMESSAGE_CONTENT)
   file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/tobasa_build_info.txt" "${_summary_content}")
   message("")
   message("                     Tobasa Configuration Summary")
   message("--------------------------------------------------------------------------------")
   message("${_summary_content}")
endfunction()

function(tbsave_build_variables)
   set(_build_info_variables
      TOBASA_FRAMEWORK_MASTER_PROJECT
      TOBASA_BUILD_SHARED_LIB
      TOBASA_BUILD_MONOLITHIC_SHARED_LIB
      TOBASA_BUILD_WITH_VCPKG
      TOBASA_FIND_DEPS
      TOBASA_BUILD_DICOM_ENGINE
      TOBASA_BUILD_LIS_ENGINE
      TOBASA_BUILD_CHAT_MODULE
      TOBASA_BUILD_MJKN_MODULE
      TOBASA_BUILD_MED_MODULE
      TOBASA_BUILD_SAMPLES
      TOBASA_BUILD_TESTS
      TOBASA_BUILD_TESTS_SQLDB_INTEGRATION
      TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF
      TOBASA_BUILD_IN_MEMORY_RESOURCES
      TOBASA_BUILD_IN_MEMORY_TZDB
      TOBASA_CREATE_PACKAGE_OUTPUT_DIR
      TOBASA_SQL_USE_PGSQL
      TOBASA_SQL_USE_ADODB
      TOBASA_SQL_USE_ODBC
      TOBASA_SQL_USE_SQLITE
      TOBASA_SQL_USE_MYSQL
      TOBASA_HTTP_USE_HTTP2
      TOBASA_USE_PREBUILT_OPENSSL
      TOBASA_SQL_USE_PREBUILT_LIBPQ
      TOBASA_USE_PREBUILT_ZLIB
      TOBASA_USE_PREBUILT_MINIZIP
      TOBASA_USE_PREBUILT_SQLITE3
      TOBASA_USE_PREBUILT_PROTOBUF
      TOBASA_HTTP_USE_PREBUILT_NGHTTP2
      TOBASA_SQL_USE_PREBUILT_MARIADB
      TOBASA_OPENSSL_SHARED
      TOBASA_LIBPQ_SHARED
      TOBASA_LIBPQ_WITH_SSL
      TOBASA_SQL_USE_MARIADB_DLL
      TOBASA_OPENSSL_DIR
      TOBASA_OPENSSL_BUILD_INSTALL_DIR
      TOBASA_OPENSSL_BUILD_WORK_DIR
      TOBASA_LIBPQ_DIR
      TOBASA_LIBPQ_BUILD_INSTALL_DIR
      TOBASA_LIBPQ_BUILD_WORK_DIR
      TOBASA_ZLIB_DIR
      TOBASA_SQLITE3_DIR
      TOBASA_MINIZIP_DIR
      TOBASA_MARIADB_DIR
      TOBASA_HTTP2_DIR
      TOBASA_FRAMEWORK_ROOTDIR
      TOBASA_FRAMEWORK_BINARY_DIR
      TOBASA_EXTERNAL_DEPS_DIR
      TOBASA_PACKAGE_OUTPUT_DIR
      VCPKG_TARGET_TRIPLET
      VCPKG_HOST_TRIPLET
      VCPKG_OVERLAY_PORTS
      CMAKE_TOOLCHAIN_FILE
      CMAKE_VERSION
      CMAKE_GENERATOR
      CMAKE_GENERATOR_PLATFORM
      CMAKE_GENERATOR_TOOLSET
      CMAKE_GENERATOR_INSTANCE
      CMAKE_VS_PLATFORM_TOOLSET
      CMAKE_VS_PLATFORM_TOOLSET_VERSION
      CMAKE_VS_PLATFORM_TOOLSET_HOST_ARCHITECTURE
      CMAKE_BUILD_TYPE
      CMAKE_CONFIGURATION_TYPES
      CMAKE_C_COMPILER
      CMAKE_C_COMPILER_ID
      CMAKE_C_COMPILER_VERSION
      CMAKE_CXX_COMPILER
      CMAKE_CXX_COMPILER_ID
      CMAKE_CXX_COMPILER_VERSION
      CMAKE_CXX_STANDARD
      MSVC_TOOLSET_VERSION
      CMAKE_LINKER
      CMAKE_MSVC_RUNTIME_LIBRARY
      CMAKE_SYSTEM_NAME
      CMAKE_SYSTEM_VERSION
      CMAKE_SYSTEM_PROCESSOR
      CMAKE_HOST_SYSTEM_NAME
      CMAKE_HOST_SYSTEM_PROCESSOR)

   set(_build_info "TOBASA_BUILD_INFO_FORMAT=1\n")
   foreach(_variable IN LISTS _build_info_variables)
      if(DEFINED ${_variable})
         set(_value "${${_variable}}")
      else()
         set(_value "<undefined>")
      endif()
      string(APPEND _build_info "${_variable}=${_value}\n")
   endforeach()

   file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/tobasa_build_variables.txt" "${_build_info}")
endfunction()