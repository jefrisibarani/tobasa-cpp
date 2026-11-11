macro(tobasa_configure_libpq)
   set(TOBASA_LIBPQ_BUILT_FROM_SOURCE FALSE)

   if(TOBASA_SQL_USE_PREBUILT_LIBPQ)

      message(STATUS "tobasasql Using prebuilt Libpq")

      if(NOT DEFINED TOBASA_LIBPQ_DIR)
         set(TOBASA_LIBPQ_DIR ${TOBASA_LIBPQ_DIR_DEF} )
      endif()
      if(NOT DEFINED TOBASA_OPENSSL_DIR)
         set(TOBASA_OPENSSL_DIR ${TOBASA_OPENSSL_DIR_DEF} )
      endif()
      if(DEFINED TOBASA_OPENSSL_DIR)
         # use openssl custom folder
         set(ENV{OPENSSL_ROOT_DIR} ${TOBASA_OPENSSL_DIR} )
      endif()

      # Link with statically built libpq
      set(TOBASA_LIBPQ_LIBRARIES wldap32.lib 
         optimized ${TOBASA_LIBPQ_DIR}/lib/libpq.lib       debug ${TOBASA_LIBPQ_DIR}/debug/lib/libpq.lib 
         optimized ${TOBASA_LIBPQ_DIR}/lib/libpgport.lib   debug ${TOBASA_LIBPQ_DIR}/debug/lib/libpgport.lib
         optimized ${TOBASA_LIBPQ_DIR}/lib/libpgcommon.lib debug ${TOBASA_LIBPQ_DIR}/debug/lib/libpgcommon.lib
         optimized ${TOBASA_OPENSSL_DIR}/lib/libssl.lib    debug ${TOBASA_OPENSSL_DIR}/debug/lib/libssl.lib
         optimized ${TOBASA_OPENSSL_DIR}/lib/libcrypto.lib debug ${TOBASA_OPENSSL_DIR}/debug/lib/libcrypto.lib
      )

      set(TOBASA_LIBPQ_INCLUDE_DIRS ${TOBASA_LIBPQ_DIR}/include)
      set(TOBASA_LIBPQ_LIBRARY_DIRS ${TOBASA_LIBPQ_DIR}/lib)
      set(TOBASA_PGSQL_FOUND        TRUE)

   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG OR CMAKE_CXX_COMPILER_ID MATCHES "GNU")

      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasasql Finding Libpq with find_package VCPKG")

         find_package(PostgreSQL REQUIRED)
         set(TOBASA_LIBPQ_INCLUDE_DIRS "${PostgreSQL_INCLUDE_DIRS}")
         set(TOBASA_LIBPQ_LIBRARY_DIRS "${PostgreSQL_LIBRARY_DIRS}")
         set(TOBASA_LIBPQ_LIBRARIES    "PostgreSQL::PostgreSQL")
         set(TOBASA_PGSQL_FOUND        TRUE)
      else()
         message(STATUS "tobasasql Finding Libpq with find_package")

         find_package(PostgreSQL REQUIRED)
         set(TOBASA_LIBPQ_INCLUDE_DIRS "${PostgreSQL_INCLUDE_DIRS}")
         set(TOBASA_LIBPQ_LIBRARY_DIRS "${PostgreSQL_LIBRARY_DIRS}")
         set(TOBASA_LIBPQ_LIBRARIES    "PostgreSQL::PostgreSQL")
         set(TOBASA_PGSQL_FOUND        TRUE)
      endif()

   else()
      # Build libpq from source
      # -----------------------------------------------------------------
      set(TOBASA_PGSQL_VERSION_TAG "REL_17_11")
      set(TOBASA_PGSQL_SOURCE_DIR  "${TOBASA_EXTERNAL_DEPS_DIR}/postgresql")
      set(TOBASA_PGSQL_BUILD_DIR   "${CMAKE_BINARY_DIR}/_deps/postgresql-build")
      set(TOBASA_PGSQL_INSTALL_DIR "${CMAKE_BINARY_DIR}/_deps/postgresql-install")
      file(MAKE_DIRECTORY
         "${TOBASA_PGSQL_BUILD_DIR}"
         "${TOBASA_PGSQL_BUILD_DIR}/debug"
         "${TOBASA_PGSQL_BUILD_DIR}/release"
         "${TOBASA_PGSQL_INSTALL_DIR}/debug/bin"
         "${TOBASA_PGSQL_INSTALL_DIR}/debug/include"
         "${TOBASA_PGSQL_INSTALL_DIR}/debug/lib"
         "${TOBASA_PGSQL_INSTALL_DIR}/bin"
         "${TOBASA_PGSQL_INSTALL_DIR}/include"
         "${TOBASA_PGSQL_INSTALL_DIR}/lib")

      if(EXISTS "${TOBASA_PGSQL_SOURCE_DIR}/meson.build")
         message(STATUS "tobasasql Using bundled PostgreSQL ${TOBASA_PGSQL_VERSION_TAG}")
         set(_postgres_download_url)
      else()
         message(STATUS "tobasasql Downloading PostgreSQL ${TOBASA_PGSQL_VERSION_TAG} during build")
         set(TOBASA_PGSQL_SOURCE_DIR "${CMAKE_BINARY_DIR}/_deps/postgresql-src")
         set(_postgres_download_url
            "https://github.com/postgres/postgres/archive/refs/tags/${TOBASA_PGSQL_VERSION_TAG}.tar.gz")
      endif()

      find_package(Threads REQUIRED)
      if(NOT DEFINED TOBASA_MESON_EXECUTABLE OR NOT EXISTS "${TOBASA_MESON_EXECUTABLE}")
         find_program(TOBASA_MESON_EXECUTABLE NAMES meson REQUIRED)
      endif()
      if(NOT DEFINED TOBASA_POSTGRES_PYTHON_EXECUTABLE OR NOT EXISTS "${TOBASA_POSTGRES_PYTHON_EXECUTABLE}")
         find_program(TOBASA_POSTGRES_PYTHON_EXECUTABLE NAMES python3 python REQUIRED)
      endif()
      if(NOT DEFINED TOBASA_POSTGRES_PERL_EXECUTABLE OR NOT EXISTS "${TOBASA_POSTGRES_PERL_EXECUTABLE}")
         find_program(TOBASA_POSTGRES_PERL_EXECUTABLE NAMES perl REQUIRED)
      endif()
      if(NOT DEFINED TOBASA_POSTGRES_FLEX_EXECUTABLE OR NOT EXISTS "${TOBASA_POSTGRES_FLEX_EXECUTABLE}")
         find_program(TOBASA_POSTGRES_FLEX_EXECUTABLE NAMES flex win_flex REQUIRED)
      endif()
      if(NOT DEFINED TOBASA_POSTGRES_BISON_EXECUTABLE OR NOT EXISTS "${TOBASA_POSTGRES_BISON_EXECUTABLE}")
         find_program(TOBASA_POSTGRES_BISON_EXECUTABLE NAMES bison win_bison REQUIRED)
      endif()
      if(NOT DEFINED TOBASA_POSTGRES_NINJA_EXECUTABLE OR NOT EXISTS "${TOBASA_POSTGRES_NINJA_EXECUTABLE}")
         find_program(TOBASA_POSTGRES_NINJA_EXECUTABLE NAMES ninja REQUIRED)
      endif()

      set(_postgres_environment "NINJA=${TOBASA_POSTGRES_NINJA_EXECUTABLE}")

      include(ExternalProject)

      if(TOBASA_BUILD_SHARED_LIB)
         set(_postgres_shared_libpq TRUE)
      else()
         set(_postgres_shared_libpq FALSE)
      endif()

      if(TOBASA_OPENSSL_FOUND)
         set(_postgres_ssl_option    "openssl")
         set(_postgres_ssl_libraries "OpenSSL::SSL;OpenSSL::Crypto")
      else()
         find_package(OpenSSL QUIET)
      endif()

      if(OPENSSL_FOUND OR OpenSSL_FOUND OR TOBASA_OPENSSL_FOUND)
         set(_postgres_ssl_option    "openssl")
         set(_postgres_ssl_libraries "OpenSSL::SSL;OpenSSL::Crypto")
      else()
         set(_postgres_ssl_option    "none")
         set(_postgres_ssl_libraries "")
         message(STATUS "tobasasql OpenSSL not found; building libpq without SSL")
      endif()

      if(_postgres_shared_libpq)
         set(_postgres_library_target        "./src/interfaces/libpq/libpq:shared_library")
         set(_postgres_library_name          "libpq")
         set(_postgres_common_library_name   "libpgcommon_shlib")
         set(_postgres_port_library_name     "libpgport_shlib")
         set(_postgres_default_library       "shared")
         message(STATUS "tobasasql Building shared PostgreSQL libpq")
      else()
         set(_postgres_library_target        "./src/interfaces/libpq/libpq:static_library")
         set(_postgres_library_name          "libpq")
         set(_postgres_common_library_name   "libpgcommon")
         set(_postgres_port_library_name     "libpgport")
         set(_postgres_default_library       "static")
         message(STATUS "tobasasql Building static PostgreSQL libpq")
      endif()

      set(_postgres_meson_options
         "-Ddefault_library=${_postgres_default_library}"
         "-Dssl=${_postgres_ssl_option}"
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
         "-DPYTHON=${TOBASA_POSTGRES_PYTHON_EXECUTABLE}"
         "-DPERL=${TOBASA_POSTGRES_PERL_EXECUTABLE}"
         "-DFLEX=${TOBASA_POSTGRES_FLEX_EXECUTABLE}"
         "-DBISON=${TOBASA_POSTGRES_BISON_EXECUTABLE}")

      if(WIN32)
         set(POSTGRES_NATIVE_FILE "${TOBASA_PGSQL_BUILD_DIR}/tobasa-native.ini")
         file(WRITE "${POSTGRES_NATIVE_FILE}"
            "[built-in options]\n"
            "c_link_args = ['ws2_32.lib', 'crypt32.lib']\n")
         set(_postgres_meson_native_file
            --native-file "${POSTGRES_NATIVE_FILE}")
      else()
         set(_postgres_meson_native_file)
      endif()

      if(_postgres_download_url)
         ExternalProject_Add(tobasa_postgresql_source
            URL   "${_postgres_download_url}"
            DOWNLOAD_EXTRACT_TIMESTAMP TRUE
            SOURCE_DIR        "${TOBASA_PGSQL_SOURCE_DIR}"
            CONFIGURE_COMMAND ""
            BUILD_COMMAND     ""
            INSTALL_COMMAND   "")
      else()
         add_custom_target(tobasa_postgresql_source)
      endif()

      foreach(_postgres_config IN ITEMS Debug Release)
         string(TOLOWER "${_postgres_config}" _postgres_config_lower)
         string(TOUPPER "${_postgres_config}" _postgres_config_upper)
         set(_postgres_build_dir "${TOBASA_PGSQL_BUILD_DIR}/${_postgres_config_lower}")
         if(_postgres_config STREQUAL "Debug")
            set(_postgres_install_dir "${TOBASA_PGSQL_INSTALL_DIR}/debug")
         else()
            set(_postgres_install_dir "${TOBASA_PGSQL_INSTALL_DIR}")
         endif()
         set(_postgres_install_script "${_postgres_build_dir}/tobasa-install.cmake")

         if(_postgres_config STREQUAL "Debug")
            set(_postgres_meson_buildtype debug)
            if(TOBASA_BUILD_SHARED_LIB)
               set(_postgres_vscrt mdd)
            else()
               set(_postgres_vscrt mtd)
            endif()
         else()
            set(_postgres_meson_buildtype release)
            if(TOBASA_BUILD_SHARED_LIB)
               set(_postgres_vscrt md)
            else()
               set(_postgres_vscrt mt)
            endif()
         endif()

         if(WIN32)
            if(_postgres_shared_libpq)
               set(_postgres_library_suffix ".lib")
            else()
               set(_postgres_library_suffix ".a")
            endif()
         else()
            set(_postgres_library_suffix ".a")
         endif()

         if(_postgres_shared_libpq AND NOT WIN32)
            set(_postgres_library_file "${_postgres_install_dir}/lib/${_postgres_library_name}.so.5.17")
         else()
            set(_postgres_library_file "${_postgres_install_dir}/lib/${_postgres_library_name}${_postgres_library_suffix}")
         endif()

         set(_postgres_build_byproducts "${_postgres_library_file}")
         if(NOT _postgres_shared_libpq)
            set(_postgres_common_library_file
               "${_postgres_install_dir}/lib/${_postgres_common_library_name}${_postgres_library_suffix}")
            set(_postgres_common_shlib_library_file
               "${_postgres_install_dir}/lib/libpgcommon_shlib${_postgres_library_suffix}")
            set(_postgres_port_library_file
               "${_postgres_install_dir}/lib/${_postgres_port_library_name}${_postgres_library_suffix}")
            list(APPEND _postgres_build_byproducts
               "${_postgres_common_library_file}"
               "${_postgres_common_shlib_library_file}"
               "${_postgres_port_library_file}")
         endif()
         if(_postgres_shared_libpq AND WIN32)
            list(APPEND _postgres_build_byproducts "${_postgres_install_dir}/bin/libpq.dll")
         endif()

         file(WRITE "${_postgres_install_script}"
            "file(MAKE_DIRECTORY \"${_postgres_install_dir}/include\" \"${_postgres_install_dir}/lib\")\n"
            "file(COPY \"${TOBASA_PGSQL_SOURCE_DIR}/src/interfaces/libpq/libpq-fe.h\" \"${TOBASA_PGSQL_SOURCE_DIR}/src/interfaces/libpq/libpq-events.h\" DESTINATION \"${_postgres_install_dir}/include\")\n"
            "file(COPY \"${TOBASA_PGSQL_SOURCE_DIR}/src/include/postgres_ext.h\" DESTINATION \"${_postgres_install_dir}/include\")\n"
            "file(COPY \"${_postgres_build_dir}/src/include/pg_config.h\" \"${_postgres_build_dir}/src/include/pg_config_ext.h\" \"${_postgres_build_dir}/src/include/pg_config_os.h\" \"${_postgres_build_dir}/src/include/pg_config_paths.h\" DESTINATION \"${_postgres_install_dir}/include\")\n"
            "file(COPY \"${_postgres_build_dir}/src/interfaces/libpq/libpq${_postgres_library_suffix}\" DESTINATION \"${_postgres_install_dir}/lib\")\n")

         if(NOT _postgres_shared_libpq)
            file(APPEND "${_postgres_install_script}"
               "file(COPY \"${_postgres_build_dir}/src/common/${_postgres_common_library_name}${_postgres_library_suffix}\" \"${_postgres_build_dir}/src/common/libpgcommon_shlib${_postgres_library_suffix}\" \"${_postgres_build_dir}/src/port/${_postgres_port_library_name}${_postgres_library_suffix}\" DESTINATION \"${_postgres_install_dir}/lib\")\n")
         endif()
         
         if(WIN32 AND _postgres_shared_libpq)
            file(APPEND "${_postgres_install_script}"
               "file(COPY \"${_postgres_build_dir}/src/interfaces/libpq/libpq.dll\" DESTINATION \"${_postgres_install_dir}/bin\")\n")
         endif()

         set(_postgres_config_meson_options
            ${_postgres_meson_options}
            "-Dprefix=${_postgres_install_dir}"
            "-Dlibdir=lib"
            "-Dbindir=bin"
            "-Dincludedir=include"
            "-Dbuildtype=${_postgres_meson_buildtype}"
            "-Db_vscrt=${_postgres_vscrt}")

         if(DEFINED TOBASA_OPENSSL_DIR)
            if(_postgres_config STREQUAL "Debug" AND DEFINED TOBASA_OPENSSL_INSTALL_DIR_DEBUG)
               set(_postgres_openssl_dir "${TOBASA_OPENSSL_INSTALL_DIR_DEBUG}")
            elseif(_postgres_config STREQUAL "Release" AND DEFINED TOBASA_OPENSSL_INSTALL_DIR_RELEASE)
               set(_postgres_openssl_dir "${TOBASA_OPENSSL_INSTALL_DIR_RELEASE}")
            else()
               set(_postgres_openssl_dir "${TOBASA_OPENSSL_DIR}")
            endif()
            list(APPEND _postgres_config_meson_options
               "-Dextra_include_dirs=${_postgres_openssl_dir}/include"
               "-Dextra_lib_dirs=${_postgres_openssl_dir}/lib")
         endif()

         set(_postgres_config_dependencies tobasa_postgresql_source)
         if(_postgres_config STREQUAL "Debug" AND DEFINED TOBASA_OPENSSL_TARGET_DEBUG
            AND TARGET ${TOBASA_OPENSSL_TARGET_DEBUG})
            list(APPEND _postgres_config_dependencies ${TOBASA_OPENSSL_TARGET_DEBUG})
         elseif(_postgres_config STREQUAL "Release" AND DEFINED TOBASA_OPENSSL_TARGET_RELEASE
            AND TARGET ${TOBASA_OPENSSL_TARGET_RELEASE})
            list(APPEND _postgres_config_dependencies ${TOBASA_OPENSSL_TARGET_RELEASE})
         endif()

         set(_postgres_target "tobasa_postgresql_${_postgres_config_lower}")
         set(_postgres_build_targets "${_postgres_library_target}")
         if(NOT _postgres_shared_libpq)
            list(APPEND _postgres_build_targets
               "./src/common/${_postgres_common_library_name}:static_library"
               "./src/common/libpgcommon_shlib:static_library"
               "./src/port/${_postgres_port_library_name}:static_library")
         endif()

         ExternalProject_Add(${_postgres_target}
            SOURCE_DIR        "${TOBASA_PGSQL_SOURCE_DIR}"
            BINARY_DIR        "${_postgres_build_dir}"
            DOWNLOAD_COMMAND  ""
            UPDATE_COMMAND    ""
            DEPENDS           ${_postgres_config_dependencies}
            CONFIGURE_COMMAND
               "${CMAKE_COMMAND}" -E env
               "${_postgres_environment}"
               "${TOBASA_MESON_EXECUTABLE}" setup --backend ninja
               ${_postgres_meson_native_file}
               "${_postgres_build_dir}" "${TOBASA_PGSQL_SOURCE_DIR}"
               ${_postgres_config_meson_options}
            BUILD_COMMAND
               "${CMAKE_COMMAND}" -E env
               "${_postgres_environment}"
               "${TOBASA_MESON_EXECUTABLE}" compile
               -C "${_postgres_build_dir}" ${_postgres_build_targets}
            INSTALL_COMMAND         "${CMAKE_COMMAND}" -P "${_postgres_install_script}"
            BUILD_BYPRODUCTS        ${_postgres_build_byproducts}
            USES_TERMINAL_CONFIGURE TRUE
            USES_TERMINAL_BUILD     TRUE
            USES_TERMINAL_INSTALL   TRUE
            EXCLUDE_FROM_ALL        TRUE )

         if(_postgres_config STREQUAL "Debug")
            set(_postgres_debug_library_file   "${_postgres_library_file}")
            set(_postgres_debug_dll            "${_postgres_install_dir}/bin/libpq.dll")
         else()
            set(_postgres_release_library_file "${_postgres_library_file}")
            set(_postgres_release_dll          "${_postgres_install_dir}/bin/libpq.dll")
         endif()
         set(_postgres_imported_target "tobasa_libpq_${_postgres_config_lower}")
         if(_postgres_shared_libpq)
            add_library(${_postgres_imported_target} SHARED IMPORTED GLOBAL)
            if(WIN32)
               set_target_properties(${_postgres_imported_target} PROPERTIES
                  IMPORTED_LOCATION "${_postgres_install_dir}/bin/libpq.dll"
                  IMPORTED_IMPLIB "${_postgres_library_file}")
            else()
               set_target_properties(${_postgres_imported_target} PROPERTIES
                  IMPORTED_LOCATION "${_postgres_library_file}")
            endif()
         else()
            add_library(${_postgres_imported_target} STATIC IMPORTED GLOBAL)
            set_target_properties(${_postgres_imported_target} PROPERTIES
               IMPORTED_LOCATION "${_postgres_library_file}")
         endif()
         if(_postgres_shared_libpq)
            set(_postgres_imported_link_libraries "${_postgres_ssl_libraries};Threads::Threads")
         else()
            set(_postgres_imported_link_libraries
               "${_postgres_common_library_file};${_postgres_port_library_file};${_postgres_common_shlib_library_file};${_postgres_ssl_libraries};Threads::Threads")
         endif()
         set_target_properties(${_postgres_imported_target} PROPERTIES
            INTERFACE_LINK_LIBRARIES "${_postgres_imported_link_libraries}")
         if(WIN32)
            set_property(TARGET ${_postgres_imported_target} APPEND PROPERTY
               INTERFACE_LINK_LIBRARIES "ws2_32;secur32;crypt32")
         else()
            set_property(TARGET ${_postgres_imported_target} APPEND PROPERTY
               INTERFACE_LINK_LIBRARIES "${CMAKE_DL_LIBS}")
         endif()
         add_dependencies(${_postgres_imported_target} tobasa_postgresql)
      endforeach()

      add_custom_target(tobasa_postgresql
         COMMAND "${CMAKE_COMMAND}" --build "${CMAKE_BINARY_DIR}"
            --target "$<IF:$<CONFIG:Debug>,tobasa_postgresql_debug,tobasa_postgresql_release>"
            --config "$<IF:$<CONFIG:Debug>,Debug,Release>"
         USES_TERMINAL
         VERBATIM)

      add_library(tobasa_libpq INTERFACE IMPORTED GLOBAL)
      set_target_properties(tobasa_libpq PROPERTIES
         INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_PGSQL_INSTALL_DIR}/include"
         INTERFACE_LINK_LIBRARIES
            "$<$<CONFIG:Debug>:tobasa_libpq_debug>;$<$<NOT:$<CONFIG:Debug>>:tobasa_libpq_release>")

      set(TOBASA_LIBPQ_DIR          "${TOBASA_PGSQL_INSTALL_DIR}")
      set(TOBASA_LIBPQ_INCLUDE_DIRS "${TOBASA_PGSQL_INSTALL_DIR}/include")
      set(TOBASA_LIBPQ_LIBRARY_DIRS "${TOBASA_PGSQL_INSTALL_DIR}/lib")
      set(TOBASA_LIBPQ_LIBRARIES    tobasa_libpq)
      set(TOBASA_PGSQL_FOUND        TRUE)

      set(TOBASA_LIBPQ_BUILT_FROM_SOURCE TRUE)

   endif()

   message(STATUS "tobasasql Libpq include dirs    : ${TOBASA_LIBPQ_INCLUDE_DIRS}")
   message(STATUS "tobasasql Libpq library dirs    : ${TOBASA_LIBPQ_LIBRARY_DIRS}")
   message(STATUS "tobasasql Libpq libraries       : ${TOBASA_LIBPQ_LIBRARIES}")

endmacro()