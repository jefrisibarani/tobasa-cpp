macro(tobasa_configure_mariadb_client)

   set(TOBASA_MARIADB_BUILT_FROM_SOURCE FALSE)
   set(_TOBASA_MARIADB_SYSTEM_FOUND FALSE)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         find_package(unofficial-libmariadb CONFIG QUIET)
         if(unofficial-libmariadb_FOUND)
            set(_TOBASA_MARIADB_SYSTEM_FOUND TRUE)
         endif()
      else()
         find_package(PkgConfig QUIET)
         if(PkgConfig_FOUND)
            pkg_check_modules(MARIADB QUIET IMPORTED_TARGET "libmariadb>=${TOBASA_MARIADB_VERSION_MIN}")
            if(MARIADB_FOUND)
               set(_TOBASA_MARIADB_SYSTEM_FOUND TRUE)
            endif()
         endif()
      endif()
      if(NOT _TOBASA_MARIADB_SYSTEM_FOUND)
         message(STATUS "tobasa MariaDB Connector/C ${TOBASA_MARIADB_VERSION_MIN} or newer not found; building ${TOBASA_MARIADB_VERSION} from source")
      endif()
   endif()

   if(TOBASA_SQL_USE_PREBUILT_MARIADB)
      message(STATUS "tobasa Using prebuilt MariaDB Connector/C library")
      set(TOBASA_MARIADB_INCLUDE_DIRS ${TOBASA_MARIADB_DIR}/include)
      if(TOBASA_SQL_USE_MARIADB_DLL)
         set(TOBASA_MARIADB_LIBRARIES optimized ${TOBASA_MARIADB_DIR}/lib/libmariadb.lib debug ${TOBASA_MARIADB_DIR}/debug/lib/libmariadb.lib ${TOBASA_ZLIB_LIBRARIES})
      else()
         set(TOBASA_MARIADB_LIBRARIES optimized ${TOBASA_MARIADB_DIR}/lib/mariadbclient.lib debug ${TOBASA_MARIADB_DIR}/debug/lib/mariadbclient.lib ${TOBASA_ZLIB_LIBRARIES})
      endif()
      set(TOBASA_MARIADB_FOUND TRUE)

   elseif(_TOBASA_MARIADB_SYSTEM_FOUND)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding MariaDB Connector/C with find_package VCPKG")
         set(TOBASA_MARIADB_INCLUDE_DIRS  "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/include")
         if(TOBASA_SQL_USE_MARIADB_DLL)
            set(TOBASA_MARIADB_LIBRARIES  "unofficial::libmariadb")    # dynamic lib
         else()
            set(TOBASA_MARIADB_LIBRARIES  "unofficial::mariadbclient") # static library
         endif()
         set(TOBASA_MARIADB_FOUND         TRUE)
      else()
         message(STATUS "tobasa Finding MariaDB Connector/C with find_package")
         set(TOBASA_MARIADB_INCLUDE_DIRS  "${MARIADB_INCLUDE_DIRS}")
         set(TOBASA_MARIADB_LIBRARIES     "PkgConfig::MARIADB")
         set(TOBASA_MARIADB_FOUND         TRUE)
      endif()

   else()
      # Build from source
      # ------------------------------------------------------------------------

      if(NOT TOBASA_OPENSSL_FOUND)
         include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/tobasa_openssl.cmake")
         tobasa_configure_openssl()
      endif()

      set_and_save_cmake_pic_state()

      if(MSVC AND DEFINED TOBASA_OPENSSL_DIR)
         set(ENV{OPENSSL_ROOT_DIR} ${TOBASA_OPENSSL_DIR})
      endif()

      # Build options
      set(WITH_CURL           OFF CACHE BOOL "" FORCE)
      set(WITH_UNIT_TESTS     OFF CACHE BOOL "" FORCE)
      set(WITH_TOOLS          OFF CACHE BOOL "" FORCE)
      set(WITH_DOCS           OFF CACHE BOOL "" FORCE)
      set(WITH_EXTERNAL_ZLIB  ON  CACHE BOOL "" FORCE)

      if(NOT WIN32 AND TOBASA_ZLIB_BUILT_FROM_SOURCE AND TARGET zlibstatic)
         # MariaDB passes this to try_compile(), where namespaced aliases are unavailable.
         set(ZLIB_LIBRARIES zlibstatic)
      else()
         set(ZLIB_LIBRARIES "${TOBASA_ZLIB_LIBRARIES}")
      endif()
      set(ZLIB_INCLUDE_DIR    "${TOBASA_ZLIB_INCLUDE_DIRS}")
      set(INSTALL_INCLUDEDIR  include/mysql)
      set(INSTALL_PLUGINDIR   plugins/libmariadb) # TO avoid error at src/ext/mariadb-connector-c/cmake/install_plugins.cmake:11
      #set(CLIENT_PLUGIN_mysql_clear_password DYNAMIC)

      if(TOBASA_OPENSSL_FOUND)
         set(OPENSSL_INCLUDE_DIR    "${TOBASA_OPENSSL_INCLUDE_DIRS}")
         set(OPENSSL_SSL_LIBRARY    "${TOBASA_OPENSSL_SSL_LIBRARY}")
         set(OPENSSL_CRYPTO_LIBRARY "${TOBASA_OPENSSL_CRYPTO_LIBRARY}")
      else()
         find_package(OpenSSL REQUIRED)  # Use OpenSSL for TLS.
      endif()
      set(WITH_SSL OPENSSL CACHE STRING "" FORCE)

      # -----------------------------------------------------------
      check_deps_lib_source_archive("mariadb-connector-c" "${TOBASA_MARIADB_VERSION}" _has_mariadb_archive _mariadb_archive)
      if(_has_mariadb_archive)
         message(STATUS "tobasa Using MariaDB Connector/C Archive ${_mariadb_archive}")
         extract_deps_lib_source_archive("${_mariadb_archive}" "${CMAKE_BINARY_DIR}/_deps/mariadb-connector-c-src" mariadb-connector-c_SOURCE_DIR)
         set(mariadb-connector-c_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/mariadb-connector-c-build")
         add_subdirectory("${mariadb-connector-c_SOURCE_DIR}" "${mariadb-connector-c_BINARY_DIR}" EXCLUDE_FROM_ALL)
      else()
         message(STATUS "tobasa Fetching MariaDB Connector/C library ${TOBASA_MARIADB_VERSION}")
         include(FetchContent)
         FetchContent_Declare(
            mariadb-connector-c
            #GIT_REPOSITORY https://github.com/mariadb-corporation/mariadb-connector-c.git
            #GIT_TAG        "${TOBASA_MARIADB_VERSION}"
            #GIT_SHALLOW    TRUE
            URL "https://github.com/mariadb-corporation/mariadb-connector-c/archive/refs/tags/v${TOBASA_MARIADB_VERSION}.tar.gz"
            DOWNLOAD_NAME "mariadb-connector-c-${TOBASA_MARIADB_VERSION}.tar.gz"
            DOWNLOAD_DIR "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            EXCLUDE_FROM_ALL
         )
         FetchContent_MakeAvailable(mariadb-connector-c)
      endif()

      if(NOT WIN32)
         find_package(Threads REQUIRED)
         foreach(_target IN ITEMS client_ed25519 caching_sha2_password sha256_password parsec)
            if(TARGET ${_target})
               target_link_libraries(${_target} Threads::Threads ${CMAKE_DL_LIBS})
            endif()
         endforeach()
      endif()

      if(TOBASA_OPENSSL_TARGET AND TARGET "${TOBASA_OPENSSL_TARGET}")
         if(TARGET mariadb_obj)
            add_dependencies(mariadb_obj ${TOBASA_OPENSSL_TARGET})
         endif()
      endif()

      if(WIN32)
         foreach(_target IN ITEMS mysql_native_password dialog client_ed25519 caching_sha2_password sha256_password parsec auth_gssapi_client mysql_old_password mysql_clear_password)
            if(TARGET ${_target})
               target_link_libraries(${_target} ws2_32 crypt32.lib)
            endif()
         endforeach()
      endif()

      set(MARIADB_INCLUDE_DIRS "${CMAKE_BINARY_DIR}/include")

      # Prepare mariadb client header files for dependent projects and building examples
      # ------------------------------------------------------------------------
      set(_MARIADB_INCLUDE_DIR       "${CMAKE_BINARY_DIR}/${INSTALL_INCLUDEDIR}")
      set(MARIADB_BINARY_INCLUDE_DIR "${mariadb-connector-c_BINARY_DIR}/include")
      set(MARIADB_SOURCE_INCLUDE_DIR "${mariadb-connector-c_SOURCE_DIR}/include")

      message(STATUS "tobasa MariaDB source include   : ${MARIADB_SOURCE_INCLUDE_DIR}")
      message(STATUS "tobasa MariaDB binary include   : ${MARIADB_BINARY_INCLUDE_DIR}")
      message(STATUS "tobasa MariaDB destination      : ${_MARIADB_INCLUDE_DIR}")

      file(MAKE_DIRECTORY "${_MARIADB_INCLUDE_DIR}/mysql" "${_MARIADB_INCLUDE_DIR}/mariadb")

      # Copy top-level public headers.
      file(GLOB MARIADB_PUBLIC_HEADERS CONFIGURE_DEPENDS "${MARIADB_SOURCE_INCLUDE_DIR}/*.h" "${MARIADB_BINARY_INCLUDE_DIR}/*.h" )
      file(COPY ${MARIADB_PUBLIC_HEADERS} DESTINATION "${_MARIADB_INCLUDE_DIR}" )

      # Copy MySQL compatibility headers.
      file(GLOB MYSQL_COMPAT_HEADERS CONFIGURE_DEPENDS "${MARIADB_SOURCE_INCLUDE_DIR}/mysql/*.h" )
      file(COPY ${MYSQL_COMPAT_HEADERS} DESTINATION "${_MARIADB_INCLUDE_DIR}/mysql" )

      # Copy MariaDB-specific headers.
      file(GLOB MARIADB_COMPAT_HEADERS CONFIGURE_DEPENDS "${MARIADB_SOURCE_INCLUDE_DIR}/mariadb/*.h" )
      file(COPY ${MARIADB_COMPAT_HEADERS} DESTINATION "${_MARIADB_INCLUDE_DIR}/mariadb" )
      
      # ------------------------------------------------------------------------
      set(TOBASA_MARIADB_INCLUDE_DIRS "${MARIADB_INCLUDE_DIRS}")
      if(TOBASA_SQL_USE_MARIADB_DLL)
         set(TOBASA_MARIADB_LIBRARIES "libmariadb")    # dynamic lib
      else()
         set(TOBASA_MARIADB_LIBRARIES "mariadbclient") # static library
      endif()
      set(TOBASA_MARIADB_FOUND TRUE)
      set(TOBASA_MARIADB_BUILT_FROM_SOURCE TRUE)

      restore_cmake_pic_state()
   endif()

   set(TOBASA_MARIADB_BUILT_FROM_SOURCE
      "${TOBASA_MARIADB_BUILT_FROM_SOURCE}" PARENT_SCOPE)
   message(STATUS "tobasasql MariaDB include dirs  : ${TOBASA_MARIADB_INCLUDE_DIRS}")
   message(STATUS "tobasasql MariaDB libraries     : ${TOBASA_MARIADB_LIBRARIES}")
   message(STATUS "tobasasql MariaDB DLL           : ${TOBASA_SQL_USE_MARIADB_DLL}")

   tbrecord_configure_dependency("MARIADB" "${TOBASA_MARIADB_VERSION}" "${MARIADB_VERSION}" "${_TOBASA_MARIADB_SYSTEM_FOUND}" "${TOBASA_MARIADB_BUILT_FROM_SOURCE}" "${TOBASA_SQL_USE_PREBUILT_MARIADB}" "")
endmacro()