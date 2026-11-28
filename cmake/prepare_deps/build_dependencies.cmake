set(_TOBASA_SOURCE_ROOT "${CMAKE_SOURCE_DIR}")

function(tobasa_build_openssl)
   set(_openssl_install_dir      "${_TOBASA_SOURCE_ROOT}/_deps_bin/openssl")
   set(_openssl_old_install_dir  "${CMAKE_CURRENT_LIST_DIR}/_deps_bin/openssl")
   
   if(NOT DEFINED TOBASA_OPENSSL_BUILD_INSTALL_DIR OR  "${TOBASA_OPENSSL_BUILD_INSTALL_DIR}" STREQUAL "${_openssl_old_install_dir}")
      set(TOBASA_OPENSSL_BUILD_INSTALL_DIR "${_openssl_install_dir}" CACHE PATH "Install directory for the prepared OpenSSL build" FORCE)
   endif()

   include("${_TOBASA_SOURCE_ROOT}/cmake/prepare_deps/build_openssl.cmake")
   tobasa_do_build_openssl()

   set(TOBASA_OPENSSL_PREBUILT_BY_SCRIPT ON CACHE BOOL "" FORCE)
   set(TOBASA_USE_PREBUILT_OPENSSL       ON CACHE BOOL "" FORCE)
   set(TOBASA_OPENSSL_DIR                "${TOBASA_OPENSSL_BUILD_INSTALL_DIR}" PARENT_SCOPE)
endfunction()


function(tobasa_build_libpq)
   set(_libpq_install_dir     "${_TOBASA_SOURCE_ROOT}/_deps_bin/libpq")
   set(_libpq_old_install_dir "${CMAKE_CURRENT_LIST_DIR}/_deps_bin/libpq")

   if(NOT DEFINED TOBASA_LIBPQ_BUILD_INSTALL_DIR OR "${TOBASA_LIBPQ_BUILD_INSTALL_DIR}" STREQUAL "${_libpq_old_install_dir}")
      set(TOBASA_LIBPQ_BUILD_INSTALL_DIR "${_libpq_install_dir}"  CACHE PATH "Install directory for the prepared Libpq build" FORCE)
   endif()

   include("${_TOBASA_SOURCE_ROOT}/cmake/prepare_deps/build_libpq.cmake")
   tobasa_do_build_libpq()

   set(TOBASA_LIBPQ_PREBUILT_BY_SCRIPT ON CACHE BOOL "" FORCE)
   set(TOBASA_SQL_USE_PREBUILT_LIBPQ   ON CACHE BOOL "" FORCE)
   set(TOBASA_LIBPQ_DIR                "${TOBASA_LIBPQ_BUILD_INSTALL_DIR}" PARENT_SCOPE)
   set(TOBASA_LIBPQ_BUILT_SHARED       "${TOBASA_LIBPQ_BUILT_SHARED}" PARENT_SCOPE)
   set(TOBASA_LIBPQ_BUILT_WITH_SSL     "${TOBASA_LIBPQ_BUILT_WITH_SSL}" PARENT_SCOPE)
endfunction()


if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG OR NOT TOBASA_FRAMEWORK_MASTER_PROJECT)
   return()
endif()

if(NOT TOBASA_USE_PREBUILT_OPENSSL OR TOBASA_OPENSSL_PREBUILT_BY_SCRIPT )
   tobasa_build_openssl()
endif()

if(TOBASA_SQL_USE_PGSQL AND  (NOT TOBASA_SQL_USE_PREBUILT_LIBPQ OR TOBASA_LIBPQ_PREBUILT_BY_SCRIPT) )
   tobasa_build_libpq()
endif()