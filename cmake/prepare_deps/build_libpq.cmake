get_filename_component(_TOBASA_BUILD_LIBPQ_ROOT "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
if(NOT COMMAND check_deps_lib_source_archive)
   include("${_TOBASA_BUILD_LIBPQ_ROOT}/cmake/utils.cmake")
endif()

if(NOT DEFINED TOBASA_DEPENDENCIES_DOWNLOAD_DIR)
   set(TOBASA_DEPENDENCIES_DOWNLOAD_DIR "${_TOBASA_BUILD_LIBPQ_ROOT}/_downloads")
endif()

# Build the pinned PostgreSQL client library with Meson and copy the libpq
# artifacts and generated headers needed by Tobasa into the install directory.
function(tobasa_do_build_libpq)
   set(_pgsql_version     "${TOBASA_LIBPQ_VERSION}")
   set(_pgsql_version_tag "${TOBASA_LIBPQ_VERSION_TAG}")
   set(_pgsql_sha256      "${TOBASA_LIBPQ_ARCHIVE_SHA256}")
   set(_pgsql_url         "https://ftp.postgresql.org/pub/source/v${_pgsql_version}/postgresql-${_pgsql_version}.tar.gz")

   if(DEFINED TOBASA_LIBPQ_BUILD_INSTALL_DIR)
      set(_install_root "${TOBASA_LIBPQ_BUILD_INSTALL_DIR}")
   else()
      set(_install_root "${_TOBASA_BUILD_LIBPQ_ROOT}/_deps_bin/libpq")
   endif()

   if(DEFINED TOBASA_LIBPQ_BUILD_WORK_DIR)
      set(_work_root "${TOBASA_LIBPQ_BUILD_WORK_DIR}")
   else()
      set(_work_root "${_TOBASA_BUILD_LIBPQ_ROOT}/build/_deps/postgresql-${_pgsql_version}")
   endif()

   # Use shared libpq for non-monolithic shared builds by default; static and
   # monolithic builds use static libpq.
   if(TOBASA_BUILD_SHARED_LIB AND NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
      if(DEFINED TOBASA_LIBPQ_SHARED)
         set(_build_shared "${TOBASA_LIBPQ_SHARED}")
      else()
         set(_build_shared ON)
      endif()
   else()
      set(_build_shared OFF)
   endif()

   if(_build_shared)
      set(_library_type shared)
      set(_library_name libpq)
      set(_common_library_name libpgcommon_shlib)
      set(_port_library_name libpgport_shlib)
   else()
      set(_library_type static)
      set(_library_name libpq)
      set(_common_library_name libpgcommon)
      set(_port_library_name libpgport)
   endif()

   if(CMAKE_HOST_WIN32)
      set(_library_suffix ".lib")
      set(_configurations Debug Release)
   else()
      set(_library_suffix ".a")
      set(_configurations Release)
   endif()

   if(_build_shared AND NOT CMAKE_HOST_WIN32)
      if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Darwin")
         set(_libpq_installed_name "libpq.5.17.dylib")
      else()
         set(_libpq_installed_name "libpq.so.5.17")
      endif()
   else()
      set(_libpq_installed_name "${_library_name}${_library_suffix}")
   endif()

   # Keep PostgreSQL on the same OpenSSL installation as the rest of Tobasa.
   if(DEFINED TOBASA_OPENSSL_DIR AND EXISTS "${TOBASA_OPENSSL_DIR}/include/openssl/ssl.h")
      set(_openssl_root "${TOBASA_OPENSSL_DIR}")
   elseif(DEFINED TOBASA_OPENSSL_BUILD_INSTALL_DIR AND EXISTS "${TOBASA_OPENSSL_BUILD_INSTALL_DIR}/include/openssl/ssl.h")
      set(_openssl_root "${TOBASA_OPENSSL_BUILD_INSTALL_DIR}")
   elseif(DEFINED TOBASA_OPENSSL_DIR_DEF AND EXISTS "${TOBASA_OPENSSL_DIR_DEF}/include/openssl/ssl.h")
      set(_openssl_root "${TOBASA_OPENSSL_DIR_DEF}")
   else()
      set(_openssl_root "${_TOBASA_BUILD_LIBPQ_ROOT}/_deps_bin/openssl")
   endif()
   if(TOBASA_LIBPQ_USE_SYSTEM_OPENSSL)
      set(_openssl_root "system")
   endif()

   if(DEFINED TOBASA_LIBPQ_WITH_SSL)
      set(_build_with_ssl "${TOBASA_LIBPQ_WITH_SSL}")
   elseif(TOBASA_LIBPQ_USE_SYSTEM_OPENSSL)
      set(_build_with_ssl ON)
   elseif(EXISTS "${_openssl_root}/include/openssl/ssl.h")
      set(_build_with_ssl ON)
   else()
      set(_build_with_ssl OFF)
   endif()
   set(TOBASA_LIBPQ_BUILT_SHARED   "${_build_shared}"   PARENT_SCOPE)
   set(TOBASA_LIBPQ_BUILT_WITH_SSL "${_build_with_ssl}" PARENT_SCOPE)

   if(_build_with_ssl AND NOT TOBASA_LIBPQ_USE_SYSTEM_OPENSSL)
      if(NOT EXISTS "${_openssl_root}/include/openssl/ssl.h")
         message(FATAL_ERROR "OpenSSL headers were not found under ${_openssl_root}")
      endif()
      if(CMAKE_HOST_WIN32)
         set(_openssl_debug_root "${_openssl_root}/debug")
         if(NOT EXISTS "${_openssl_debug_root}/include/openssl/ssl.h")
            message(FATAL_ERROR "OpenSSL Debug headers were not found under ${_openssl_debug_root}")
         endif()
         foreach(_library IN ITEMS libssl.lib libcrypto.lib)
            if(NOT EXISTS "${_openssl_root}/lib/${_library}" OR
               NOT EXISTS "${_openssl_debug_root}/lib/${_library}")
               message(FATAL_ERROR "OpenSSL library ${_library} is missing for Debug or Release")
            endif()
         endforeach()
      else()
         set(_openssl_debug_root "${_openssl_root}")
         file(GLOB _openssl_ssl_libraries
            "${_openssl_root}/lib/libssl.so*"
            "${_openssl_root}/lib/libssl.dylib"
            "${_openssl_root}/lib/libssl.a")
         file(GLOB _openssl_crypto_libraries
            "${_openssl_root}/lib/libcrypto.so*"
            "${_openssl_root}/lib/libcrypto.dylib"
            "${_openssl_root}/lib/libcrypto.a")
         if(NOT _openssl_ssl_libraries OR NOT _openssl_crypto_libraries)
            message(FATAL_ERROR "OpenSSL libraries were not found under ${_openssl_root}/lib")
         endif()
      endif()
      set(_openssl_release_root "${_openssl_root}")
   endif()

   set(_openssl_system_link_flags "")
   if(_build_with_ssl AND CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
      file(GLOB _openssl_shared_crypto_libraries "${_openssl_root}/lib/libcrypto.so*")
      if(NOT _openssl_shared_crypto_libraries AND  EXISTS "${_openssl_root}/lib/libcrypto.a")
         # Meson's pkg-config lookup omits Libs.private when probing static OpenSSL.
         set(_openssl_system_link_flags "-pthread -ldl")
      endif()
   endif()

   if(_build_shared)
      set(_libpq_build_byproducts "${_install_root}/lib/${_libpq_installed_name}")
      if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
         list(APPEND _libpq_build_byproducts "${_install_root}/lib/libpq.so.5")
      endif()
      if(CMAKE_HOST_WIN32)
         list(APPEND _libpq_build_byproducts
            "${_install_root}/bin/libpq.dll"
            "${_install_root}/debug/lib/${_libpq_installed_name}"
            "${_install_root}/debug/bin/libpq.dll")
      endif()
   else()
      set(_libpq_build_byproducts "${_install_root}/lib/${_libpq_installed_name}")
      list(APPEND _libpq_build_byproducts
         "${_install_root}/lib/${_common_library_name}${_library_suffix}"
         "${_install_root}/lib/libpgcommon_shlib${_library_suffix}"
         "${_install_root}/lib/${_port_library_name}${_library_suffix}")
      if(CMAKE_HOST_WIN32)
         list(APPEND _libpq_build_byproducts "${_install_root}/debug/lib/${_libpq_installed_name}")
         foreach(_library IN ITEMS
               "${_common_library_name}${_library_suffix}"
               "libpgcommon_shlib${_library_suffix}"
               "${_port_library_name}${_library_suffix}")
            list(APPEND _libpq_build_byproducts "${_install_root}/debug/lib/${_library}")
         endforeach()
      endif()
   endif()

   # Reuse an installation only when all required headers and libraries exist.
   set(_installed_outputs_valid TRUE)
   foreach(_header IN ITEMS
         libpq-fe.h libpq-events.h postgres_ext.h
         pg_config.h pg_config_ext.h pg_config_os.h pg_config_paths.h)
      if(NOT EXISTS "${_install_root}/include/${_header}")
         set(_installed_outputs_valid FALSE)
      endif()
   endforeach()
   if(CMAKE_HOST_WIN32)
      foreach(_header IN ITEMS
            libpq-fe.h libpq-events.h postgres_ext.h
            pg_config.h pg_config_ext.h pg_config_os.h pg_config_paths.h)
         if(NOT EXISTS "${_install_root}/debug/include/${_header}")
            set(_installed_outputs_valid FALSE)
         endif()
      endforeach()
   endif()
   foreach(_byproduct IN LISTS _libpq_build_byproducts)
      if(NOT EXISTS "${_byproduct}")
         set(_installed_outputs_valid FALSE)
      endif()
   endforeach()

   set(_ssl_signature "none")
   if(_build_with_ssl)
      # Different OpenSSL roots, pkg-config paths, or system link flags need
      # separate build directories because Meson caches dependency resolution.
      set(_ssl_signature "${_openssl_root}|${TOBASA_OPENSSL_SHARED}|${_openssl_root}/lib/pkgconfig|${_openssl_system_link_flags}")
   endif()
   set(_build_signature "${_pgsql_version_tag}|${_build_shared}|${_build_with_ssl}|${_ssl_signature}|${CMAKE_HOST_SYSTEM_NAME}|${CMAKE_HOST_SYSTEM_PROCESSOR}")
   string(SHA256 _build_signature_hash "${_build_signature}")
   string(SUBSTRING "${_build_signature_hash}" 0 16 _build_signature_hash)
   set(_build_marker "${_install_root}/.tobasa-libpq-build-info")

   # The marker prevents a rebuild only when both the outputs and configuration
   # signature match the current request.
   if(EXISTS "${_build_marker}" AND _installed_outputs_valid)
      file(READ "${_build_marker}" _installed_build_signature)
      if(_installed_build_signature STREQUAL _build_signature)
         message(STATUS "tobasa PostgreSQL libpq ${_pgsql_version} is already prepared under ${_install_root}")
         
         return()
      endif()
   endif()

   set(_download_dir "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}")
   file(MAKE_DIRECTORY "${_work_root}" "${_download_dir}")
   # A caller may provide a separate, already-extracted PostgreSQL source tree.
   if(DEFINED TOBASA_PGSQL_SOURCE_DIR AND EXISTS "${TOBASA_PGSQL_SOURCE_DIR}/meson.build")
      set(_source_dir "${TOBASA_PGSQL_SOURCE_DIR}")
   else()
      check_deps_lib_source_archive("postgresql" "${_pgsql_version}" _has_pgsql_archive _archive)
      if(_has_pgsql_archive)
         message(STATUS "tobasa Using PostgreSQL Archive ${_archive}")
      else()
         set(_archive "${_download_dir}/postgresql-${_pgsql_version}.tar.gz")
         message(STATUS "tobasa Downloading PostgreSQL ${_pgsql_version}")
         file(DOWNLOAD
            "${_pgsql_url}"
            "${_archive}"
            EXPECTED_HASH "SHA256=${_pgsql_sha256}"
            SHOW_PROGRESS
            STATUS _download_status
            LOG _download_log)

         list(GET _download_status 0 _download_result)
         if(NOT _download_result EQUAL 0)
            message(FATAL_ERROR "PostgreSQL download failed: ${_download_status}\n${_download_log}")
         endif()
      endif()

      file(SHA256 "${_archive}" _actual_sha256)
      if(NOT _actual_sha256 STREQUAL _pgsql_sha256)
         message(FATAL_ERROR "PostgreSQL archive hash mismatch: expected ${_pgsql_sha256}, got ${_actual_sha256}")
      endif()

      set(_source_parent "${_work_root}/source")
      extract_deps_lib_source_archive("${_archive}" "${_source_parent}" _source_dir)
      if(NOT EXISTS "${_source_dir}/meson.build")
         message(FATAL_ERROR "PostgreSQL meson.build not found in ${_source_dir}")
      endif()
   endif()

   if(DEFINED TOBASA_MESON_EXECUTABLE AND EXISTS "${TOBASA_MESON_EXECUTABLE}")
      set(_meson "${TOBASA_MESON_EXECUTABLE}")
   else()
      find_program(_meson NAMES meson REQUIRED)
   endif()
   if(DEFINED TOBASA_POSTGRES_NINJA_EXECUTABLE AND EXISTS "${TOBASA_POSTGRES_NINJA_EXECUTABLE}")
      set(_ninja "${TOBASA_POSTGRES_NINJA_EXECUTABLE}")
   else()
      find_program(_ninja NAMES ninja REQUIRED)
   endif()
   if(DEFINED TOBASA_POSTGRES_PYTHON_EXECUTABLE AND EXISTS "${TOBASA_POSTGRES_PYTHON_EXECUTABLE}")
      set(_python "${TOBASA_POSTGRES_PYTHON_EXECUTABLE}")
   else()
      find_program(_python NAMES python3 python REQUIRED)
   endif()
   if(DEFINED TOBASA_POSTGRES_PERL_EXECUTABLE AND EXISTS "${TOBASA_POSTGRES_PERL_EXECUTABLE}")
      set(_perl "${TOBASA_POSTGRES_PERL_EXECUTABLE}")
   else()
      find_program(_perl NAMES perl REQUIRED)
   endif()
   if(DEFINED TOBASA_POSTGRES_FLEX_EXECUTABLE AND EXISTS "${TOBASA_POSTGRES_FLEX_EXECUTABLE}")
      set(_flex "${TOBASA_POSTGRES_FLEX_EXECUTABLE}")
   else()
      find_program(_flex NAMES flex win_flex REQUIRED)
   endif()
   if(DEFINED TOBASA_POSTGRES_BISON_EXECUTABLE AND EXISTS "${TOBASA_POSTGRES_BISON_EXECUTABLE}")
      set(_bison "${TOBASA_POSTGRES_BISON_EXECUTABLE}")
   else()
      find_program(_bison NAMES bison win_bison REQUIRED)
   endif()

   if(CMAKE_HOST_WIN32)
      set(_native_file "${_work_root}/tobasa-native.ini")
      file(WRITE "${_native_file}"
         "[built-in options]\n"
         "c_link_args = ['ws2_32.lib', 'crypt32.lib']\n")
   endif()

   # Focus only for libpq features.
   set(_meson_options
      "-Ddefault_library=${_library_type}"
      "-Dssl=none"
      "-Dbonjour=disabled"
      "-Dbsd_auth=disabled"
      "-Ddocs=disabled"
      "-Ddocs_pdf=disabled"
      "-Ddtrace=disabled"
      "-Dgssapi=disabled"
      "-Dicu=disabled"
      "-Dldap=disabled"
      "-Dlibedit_preferred=false"
      "-Dlibxml=disabled"
      "-Dlibxslt=disabled"
      "-Dllvm=disabled"
      "-Dlz4=disabled"
      "-Dnls=disabled"
      "-Dpam=disabled"
      "-Dplperl=disabled"
      "-Dplpython=disabled"
      "-Dpltcl=disabled"
      "-Dreadline=disabled"
      "-Dselinux=disabled"
      "-Dsystemd=disabled"
      "-Dtap_tests=disabled"
      "-Duuid=none"
      "-Dzlib=disabled"
      "-Dzstd=disabled"
      "-DPYTHON=${_python}"
      "-DPERL=${_perl}"
      "-DFLEX=${_flex}"
      "-DBISON=${_bison}")

   if(_build_with_ssl)
      list(REMOVE_ITEM _meson_options "-Dssl=none")
      list(APPEND _meson_options "-Dssl=openssl")
   endif()

   foreach(_configuration IN LISTS _configurations)
      string(TOLOWER "${_configuration}" _configuration_lower)
      if(_configuration STREQUAL "Debug")
         set(_build_type          debug)
         set(_install_dir         "${_install_root}/debug")
         set(_openssl_config_root "${_openssl_debug_root}")
      else()
         set(_build_type          release)
         set(_install_dir         "${_install_root}")
         if(_build_with_ssl)
            set(_openssl_config_root "${_openssl_release_root}")
         endif()
      endif()

      set(_build_dir "${_work_root}/build-${_build_signature_hash}-${_configuration_lower}")
      set(_configuration_options
         ${_meson_options}
         "-Dbuildtype=${_build_type}"
         "-Dprefix=${_install_dir}"
         "-Dlibdir=lib"
         "-Dbindir=bin"
         "-Dincludedir=include")

      if(CMAKE_HOST_WIN32)
         if(_build_shared)
            if(_configuration STREQUAL "Debug")
               set(_vscrt mdd)
            else()
               set(_vscrt md)
            endif()
         else()
            if(_configuration STREQUAL "Debug")
               set(_vscrt mtd)
            else()
               set(_vscrt mt)
            endif()
         endif()
         list(APPEND _configuration_options "-Db_vscrt=${_vscrt}")
      endif()
      if(_build_with_ssl AND NOT TOBASA_LIBPQ_USE_SYSTEM_OPENSSL)
         list(APPEND _configuration_options
            "-Dextra_include_dirs=${_openssl_config_root}/include"
            "-Dextra_lib_dirs=${_openssl_config_root}/lib")
      endif()

      set(_configure_env "NINJA=${_ninja}")
      if(NOT _openssl_system_link_flags STREQUAL "")
         set(_ldflags "$ENV{LDFLAGS}")
         string(APPEND _ldflags " ${_openssl_system_link_flags}")
         list(APPEND _configure_env "LDFLAGS=${_ldflags}")
      endif()
      # Meson prefers pkg-config over extra_lib_dirs; prioritize metadata for
      # the selected OpenSSL so its headers and libraries stay in sync.
      if(_build_with_ssl AND NOT TOBASA_LIBPQ_USE_SYSTEM_OPENSSL AND
         EXISTS "${_openssl_config_root}/lib/pkgconfig/openssl.pc")
         if(CMAKE_HOST_WIN32)
            set(_path_separator ";")
         else()
            set(_path_separator ":")
         endif()
         set(_pkg_config_path "${_openssl_config_root}/lib/pkgconfig")
         if(DEFINED ENV{PKG_CONFIG_PATH} AND NOT "$ENV{PKG_CONFIG_PATH}" STREQUAL "")
            string(APPEND _pkg_config_path "${_path_separator}$ENV{PKG_CONFIG_PATH}")
         endif()
         list(APPEND _configure_env "PKG_CONFIG_PATH=${_pkg_config_path}")
      endif()

      message(STATUS "tobasa Configuring PostgreSQL libpq ${_pgsql_version} (${_configuration})")
      if(CMAKE_HOST_WIN32)
         execute_process(
            COMMAND "${CMAKE_COMMAND}" -E env ${_configure_env}
               "${_meson}" setup --backend ninja
               --native-file "${_native_file}"
               "${_build_dir}" "${_source_dir}"
               ${_configuration_options}
            RESULT_VARIABLE _configure_result)
      else()
         execute_process(
            COMMAND "${CMAKE_COMMAND}" -E env ${_configure_env}
               "${_meson}" setup --backend ninja
               "${_build_dir}" "${_source_dir}"
               ${_configuration_options}
            RESULT_VARIABLE _configure_result)
      endif()
      if(NOT "${_configure_result}" STREQUAL "0")
         message(FATAL_ERROR "PostgreSQL libpq ${_configuration} configure failed with result ${_configure_result}")
      endif()

      # Static libpq consumers also need PostgreSQL's common and port archives.
      set(_build_targets "./src/interfaces/libpq/libpq:${_library_type}_library")
      if(NOT _build_shared)
         list(APPEND _build_targets
            "./src/common/${_common_library_name}:static_library"
            "./src/common/libpgcommon_shlib:static_library"
            "./src/port/${_port_library_name}:static_library")
      endif()

      message(STATUS "tobasa Building PostgreSQL libpq ${_pgsql_version} (${_configuration})")
      execute_process(
         COMMAND "${_meson}" compile -C "${_build_dir}" ${_build_targets}
         RESULT_VARIABLE _build_result)
      if(NOT "${_build_result}" STREQUAL "0")
         message(FATAL_ERROR "PostgreSQL libpq ${_configuration} build failed with result ${_build_result}")
      endif()

      file(MAKE_DIRECTORY
         "${_install_dir}/bin"
         "${_install_dir}/include"
         "${_install_dir}/lib")
      # Use the generated headers from this configuration alongside libpq's
      # public headers.
      file(COPY
         "${_source_dir}/src/interfaces/libpq/libpq-fe.h"
         "${_source_dir}/src/interfaces/libpq/libpq-events.h"
         DESTINATION "${_install_dir}/include")
      file(COPY
         "${_source_dir}/src/include/postgres_ext.h"
         DESTINATION "${_install_dir}/include")
      file(COPY
         "${_build_dir}/src/include/pg_config.h"
         "${_build_dir}/src/include/pg_config_ext.h"
         "${_build_dir}/src/include/pg_config_os.h"
         "${_build_dir}/src/include/pg_config_paths.h"
         DESTINATION "${_install_dir}/include")

      # Meson gives Unix shared libpq a versioned filename; preserve it in the
      # install tree. Static Windows output is renamed from .a to the platform
      # library suffix.
      if(_build_shared AND NOT CMAKE_HOST_WIN32)
         set(_built_library_name       "${_libpq_installed_name}")
         set(_installed_library_name   "${_libpq_installed_name}")
      elseif(CMAKE_HOST_WIN32 AND NOT _build_shared)
         set(_built_library_name       "${_library_name}.a")
         set(_built_library_suffix     ".a")
         set(_installed_library_name   "${_library_name}${_library_suffix}")
      else()
         set(_built_library_suffix     "${_library_suffix}")
         set(_built_library_name       "${_library_name}${_built_library_suffix}")
         set(_installed_library_name   "${_library_name}${_library_suffix}")
      endif()
      file(COPY_FILE
         "${_build_dir}/src/interfaces/libpq/${_built_library_name}"
         "${_install_dir}/lib/${_installed_library_name}")

      if(_build_shared AND CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
         set(_libpq_soname_link "${_install_dir}/lib/libpq.so.5")
         if(IS_SYMLINK "${_libpq_soname_link}")
            file(READ_SYMLINK "${_libpq_soname_link}" _libpq_soname_target)
            if(NOT _libpq_soname_target STREQUAL _installed_library_name)
               message(FATAL_ERROR "Unexpected libpq SONAME link ${_libpq_soname_link} -> ${_libpq_soname_target}")
            endif()
         elseif(EXISTS "${_libpq_soname_link}")
            message(FATAL_ERROR "Cannot create libpq SONAME link because a non-symlink already exists: ${_libpq_soname_link}")
         else()
            file(CREATE_LINK
               "${_installed_library_name}"
               "${_libpq_soname_link}"
               SYMBOLIC
               RESULT _libpq_soname_link_result)
            if(NOT _libpq_soname_link_result STREQUAL "0")
               message(FATAL_ERROR "Failed to create libpq SONAME link ${_libpq_soname_link}: ${_libpq_soname_link_result}")
            endif()
         endif()
      endif()

      if(NOT _build_shared)
         file(COPY_FILE
            "${_build_dir}/src/common/${_common_library_name}${_built_library_suffix}"
            "${_install_dir}/lib/${_common_library_name}${_library_suffix}")
         file(COPY_FILE
            "${_build_dir}/src/common/libpgcommon_shlib${_built_library_suffix}"
            "${_install_dir}/lib/libpgcommon_shlib${_library_suffix}")
         file(COPY_FILE
            "${_build_dir}/src/port/${_port_library_name}${_built_library_suffix}"
            "${_install_dir}/lib/${_port_library_name}${_library_suffix}")
      endif()

      if(CMAKE_HOST_WIN32 AND _build_shared)
         file(COPY "${_build_dir}/src/interfaces/libpq/libpq.dll" DESTINATION "${_install_dir}/bin")
      endif()
   endforeach()

   set(_installed_outputs_valid TRUE)
   foreach(_header IN ITEMS
         libpq-fe.h libpq-events.h postgres_ext.h
         pg_config.h pg_config_ext.h pg_config_os.h pg_config_paths.h)
      if(NOT EXISTS "${_install_root}/include/${_header}")
         set(_installed_outputs_valid FALSE)
      endif()
   endforeach()
   if(CMAKE_HOST_WIN32)
      foreach(_header IN ITEMS
            libpq-fe.h libpq-events.h postgres_ext.h
            pg_config.h pg_config_ext.h pg_config_os.h pg_config_paths.h)
         if(NOT EXISTS "${_install_root}/debug/include/${_header}")
            set(_installed_outputs_valid FALSE)
         endif()
      endforeach()
   endif()
   foreach(_byproduct IN LISTS _libpq_build_byproducts)
      if(NOT EXISTS "${_byproduct}")
         set(_installed_outputs_valid FALSE)
      endif()
   endforeach()
   if(NOT _installed_outputs_valid)
      message(FATAL_ERROR "PostgreSQL libpq installation is incomplete under ${_install_root}")
   endif()

   # Write the marker only after every expected artifact has been verified.
   file(WRITE "${_build_marker}" "${_build_signature}")
   message(STATUS "tobasa PostgreSQL libpq ${_pgsql_version} installed under ${_install_root}")
endfunction()