macro(tobasa_configure_openssl)

   set(TOBASA_OPENSSL_FOUND          FALSE)
   set(TOBASA_OPENSSL_INCLUDE_DIRS   "")
   set(TOBASA_OPENSSL_LIBRARIES      "")
   set(TOBASA_OPENSSL_LIBRARY_DIRS   "")
   set(TOBASA_OPENSSL_SSL_LIBRARY    "")
   set(TOBASA_OPENSSL_CRYPTO_LIBRARY "")
   set(TOBASA_OPENSSL_TARGET         "")

   if(TOBASA_USE_PREBUILT_OPENSSL)

      if(NOT DEFINED TOBASA_OPENSSL_DIR)
         set(TOBASA_OPENSSL_DIR "${TOBASA_OPENSSL_DIR_DEF}")
      endif()

      message(STATUS "tobasa Using prebuilt OpenSSL from ${TOBASA_OPENSSL_DIR}")

      set(OPENSSL_ROOT_DIR "${TOBASA_OPENSSL_DIR}" CACHE PATH "OpenSSL root directory" FORCE)
      set(ENV{OPENSSL_ROOT_DIR} "${TOBASA_OPENSSL_DIR}")
      find_package(OpenSSL REQUIRED)

      set(TOBASA_OPENSSL_FOUND          ${OPENSSL_FOUND})
      set(TOBASA_OPENSSL_INCLUDE_DIRS   "${OPENSSL_INCLUDE_DIR}")
      set(TOBASA_OPENSSL_LIBRARIES      "${OPENSSL_LIBRARIES}")
      set(TOBASA_OPENSSL_LIBRARY_DIRS   "${TOBASA_OPENSSL_DIR}/lib")
      set(TOBASA_OPENSSL_SSL_LIBRARY    "${OPENSSL_SSL_LIBRARY}")
      set(TOBASA_OPENSSL_CRYPTO_LIBRARY "${OPENSSL_CRYPTO_LIBRARY}")

   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding OpenSSL with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding OpenSSL with find_package")
      endif()

      find_package(OpenSSL REQUIRED)

      set(TOBASA_OPENSSL_FOUND          ${OPENSSL_FOUND})
      set(TOBASA_OPENSSL_INCLUDE_DIRS   "${OPENSSL_INCLUDE_DIR}")
      set(TOBASA_OPENSSL_LIBRARIES      "${OPENSSL_LIBRARIES}")
      set(TOBASA_OPENSSL_LIBRARY_DIRS   "${OPENSSL_LIBRARY_DIRS}")
      set(TOBASA_OPENSSL_SSL_LIBRARY    "${OPENSSL_SSL_LIBRARY}")
      set(TOBASA_OPENSSL_CRYPTO_LIBRARY "${OPENSSL_CRYPTO_LIBRARY}")

   else()
      # Build openssl from source
      # -----------------------------------------------------------------
      set(TOBASA_OPENSSL_VERSION_TAG         "3.5.9")

      set(TOBASA_OPENSSL_INSTALL_DIR         "${CMAKE_BINARY_DIR}/_deps/openssl-install")
      set(TOBASA_OPENSSL_SOURCE_DIR          "${CMAKE_BINARY_DIR}/_deps/openssl-src")
      set(TOBASA_OPENSSL_BUILD_DIR           "${CMAKE_BINARY_DIR}/_deps/openssl-build")
      set(TOBASA_OPENSSL_TARGET              "tobasa_openssl")
      set(TOBASA_OPENSSL_INSTALL_DIR_DEBUG   "${TOBASA_OPENSSL_INSTALL_DIR}/debug")
      set(TOBASA_OPENSSL_INSTALL_DIR_RELEASE "${TOBASA_OPENSSL_INSTALL_DIR}")
      set(TOBASA_OPENSSL_SOURCE_DIR_DEBUG    "${TOBASA_OPENSSL_SOURCE_DIR}/debug")
      set(TOBASA_OPENSSL_SOURCE_DIR_RELEASE  "${TOBASA_OPENSSL_SOURCE_DIR}/release")
      set(TOBASA_OPENSSL_BUILD_DIR_DEBUG     "${TOBASA_OPENSSL_BUILD_DIR}/debug")
      set(TOBASA_OPENSSL_BUILD_DIR_RELEASE   "${TOBASA_OPENSSL_BUILD_DIR}/release")
      set(TOBASA_OPENSSL_DIR                 "${TOBASA_OPENSSL_INSTALL_DIR}")

      if(TOBASA_BUILD_SHARED_LIB)
         set(_tobasa_openssl_shared_flag "shared")
      else()
         set(_tobasa_openssl_shared_flag "no-shared")
      endif()

      set(TOBASA_OPENSSL_INCLUDE_DIRS "${TOBASA_OPENSSL_INSTALL_DIR}/include")
      set(TOBASA_OPENSSL_LIBRARY_DIRS "${TOBASA_OPENSSL_INSTALL_DIR}/lib")
      file(MAKE_DIRECTORY "${TOBASA_OPENSSL_INCLUDE_DIRS}" "${TOBASA_OPENSSL_LIBRARY_DIRS}")

      if(WIN32)
         set(_tobasa_openssl_ssl_import_library    "libssl.lib")
         set(_tobasa_openssl_crypto_import_library "libcrypto.lib")
         set(_tobasa_openssl_ssl_shared_library    "libssl-3-x64.dll")
         set(_tobasa_openssl_crypto_shared_library "libcrypto-3-x64.dll")
      else()
         if(APPLE)
            set(_tobasa_openssl_shared_suffix ".dylib")
         else()
            set(_tobasa_openssl_shared_suffix ".so")
         endif()
         set(_tobasa_openssl_static_suffix ".a")
      endif()

      include(ExternalProject)
      cmake_policy(SET CMP0135 NEW)

      if(NOT DEFINED TOBASA_PERL_EXECUTABLE OR NOT EXISTS "${TOBASA_PERL_EXECUTABLE}")
         find_program(TOBASA_PERL_EXECUTABLE NAMES perl REQUIRED)
      endif()
      if(NOT DEFINED TOBASA_NASM_EXECUTABLE OR NOT EXISTS "${TOBASA_NASM_EXECUTABLE}")
         find_program(TOBASA_NASM_EXECUTABLE NAMES nasm REQUIRED)
      endif()

      if(WIN32)
         get_filename_component(_tobasa_nasm_dir "${TOBASA_NASM_EXECUTABLE}" DIRECTORY)
      endif()

      set(_tobasa_openssl_external_targets)
      
      foreach(_tobasa_openssl_config IN ITEMS Debug Release)
         string(TOLOWER "${_tobasa_openssl_config}" _tobasa_openssl_config_lower)
         string(TOUPPER "${_tobasa_openssl_config}" _tobasa_openssl_config_upper)
         if(_tobasa_openssl_config STREQUAL "Debug")
            set(_tobasa_openssl_build_type_flag --debug)
            if(TOBASA_BUILD_SHARED_LIB)
               set(_tobasa_openssl_crt_flag "/MDd")
            else()
               set(_tobasa_openssl_crt_flag "/MTd")
            endif()
         else()
            set(_tobasa_openssl_build_type_flag --release)
            if(TOBASA_BUILD_SHARED_LIB)
               set(_tobasa_openssl_crt_flag "/MD")
            else()
               set(_tobasa_openssl_crt_flag "/MT")
            endif()
         endif()

         set(_tobasa_openssl_source_dir    "${TOBASA_OPENSSL_SOURCE_DIR_${_tobasa_openssl_config_upper}}")
         set(_tobasa_openssl_build_dir     "${TOBASA_OPENSSL_BUILD_DIR_${_tobasa_openssl_config_upper}}")
         set(_tobasa_openssl_install_dir   "${TOBASA_OPENSSL_INSTALL_DIR_${_tobasa_openssl_config_upper}}")
         set(_tobasa_openssl_target        "${TOBASA_OPENSSL_TARGET}_${_tobasa_openssl_config_lower}")
         set(_tobasa_openssl_ssl_import    "${_tobasa_openssl_install_dir}/lib/${_tobasa_openssl_ssl_import_library}")
         set(_tobasa_openssl_crypto_import "${_tobasa_openssl_install_dir}/lib/${_tobasa_openssl_crypto_import_library}")

         if(WIN32)
            set(_tobasa_openssl_ssl_byproducts     "${_tobasa_openssl_ssl_import}")
            set(_tobasa_openssl_crypto_byproducts  "${_tobasa_openssl_crypto_import}")
            if(TOBASA_BUILD_SHARED_LIB)
               list(APPEND _tobasa_openssl_ssl_byproducts    "${_tobasa_openssl_install_dir}/bin/${_tobasa_openssl_ssl_shared_library}")
               list(APPEND _tobasa_openssl_crypto_byproducts "${_tobasa_openssl_install_dir}/bin/${_tobasa_openssl_crypto_shared_library}")
               set(_tobasa_openssl_ssl_location    "${_tobasa_openssl_install_dir}/bin/${_tobasa_openssl_ssl_shared_library}")
               set(_tobasa_openssl_crypto_location "${_tobasa_openssl_install_dir}/bin/${_tobasa_openssl_crypto_shared_library}")
            else()
               set(_tobasa_openssl_ssl_location    "${_tobasa_openssl_ssl_import}")
               set(_tobasa_openssl_crypto_location "${_tobasa_openssl_crypto_import}")
            endif()
         else()
            if(TOBASA_BUILD_SHARED_LIB)
               set(_tobasa_openssl_ssl_location    "${_tobasa_openssl_install_dir}/lib/libssl${_tobasa_openssl_shared_suffix}")
               set(_tobasa_openssl_crypto_location "${_tobasa_openssl_install_dir}/lib/libcrypto${_tobasa_openssl_shared_suffix}")
            else()
               set(_tobasa_openssl_ssl_location    "${_tobasa_openssl_install_dir}/lib/libssl${_tobasa_openssl_static_suffix}")
               set(_tobasa_openssl_crypto_location "${_tobasa_openssl_install_dir}/lib/libcrypto${_tobasa_openssl_static_suffix}")
            endif()
            set(_tobasa_openssl_ssl_byproducts     "${_tobasa_openssl_ssl_location}")
            set(_tobasa_openssl_crypto_byproducts  "${_tobasa_openssl_crypto_location}")
         endif()

         if(WIN32)
            set(_tobasa_openssl_configure_command
               ${CMAKE_COMMAND} -E env --modify "PATH=path_list_prepend:${_tobasa_nasm_dir}"
               "${TOBASA_PERL_EXECUTABLE}"
               <SOURCE_DIR>/Configure
               VC-WIN64A
               enable-asm
               no-apps
               no-docs
               no-tests
               ${_tobasa_openssl_shared_flag}
               ${_tobasa_openssl_build_type_flag}
               "CFLAGS=${_tobasa_openssl_crt_flag}"
               --prefix=<INSTALL_DIR>
               --openssldir=<INSTALL_DIR>/ssl
            )
            set(_tobasa_openssl_build_command   ${CMAKE_COMMAND} -E env --modify "PATH=path_list_prepend:${_tobasa_nasm_dir}" nmake build_sw)
            set(_tobasa_openssl_install_command ${CMAKE_COMMAND} -E env --modify "PATH=path_list_prepend:${_tobasa_nasm_dir}" nmake install_sw)
         else()
            set(_tobasa_openssl_configure_command
               "${TOBASA_PERL_EXECUTABLE}" 
               <SOURCE_DIR>/Configure 
               enable-asm 
               no-apps 
               no-docs 
               no-tests 
               ${_tobasa_openssl_shared_flag} 
               ${_tobasa_openssl_build_type_flag} 
               --prefix=<INSTALL_DIR> 
               --openssldir=<INSTALL_DIR>/ssl
            )
            set(_tobasa_openssl_build_command make -j${CMAKE_BUILD_PARALLEL_LEVEL} build_sw)
            set(_tobasa_openssl_install_command make install_sw)
         endif()

         ExternalProject_Add(${_tobasa_openssl_target}
            #URL "https://github.com/openssl/openssl/archive/refs/tags/openssl-${TOBASA_OPENSSL_VERSION_TAG}.tar.gz"
            #URL_HASH SHA256=fb6b434a765783afe326c187e6b23e9b2de1300d7e5c588e5ba00fd6a5d05c76
            URL "https://github.com/openssl/openssl/releases/download/openssl-${TOBASA_OPENSSL_VERSION_TAG}/openssl-${TOBASA_OPENSSL_VERSION_TAG}.tar.gz"
            URL_HASH SHA256=603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a
            DOWNLOAD_EXTRACT_TIMESTAMP TRUE
            SOURCE_DIR        "${_tobasa_openssl_source_dir}"
            BINARY_DIR        "${_tobasa_openssl_build_dir}"
            INSTALL_DIR       "${_tobasa_openssl_install_dir}"
            EXCLUDE_FROM_ALL  TRUE
            CONFIGURE_COMMAND ${_tobasa_openssl_configure_command}
            BUILD_COMMAND     ${_tobasa_openssl_build_command}
            INSTALL_COMMAND   ${_tobasa_openssl_install_command}
            BUILD_BYPRODUCTS
               ${_tobasa_openssl_ssl_byproducts}
               ${_tobasa_openssl_crypto_byproducts}
            EXCLUDE_FROM_ALL  TRUE )

         list(APPEND _tobasa_openssl_external_targets ${_tobasa_openssl_target})

         if(_tobasa_openssl_config STREQUAL "Debug")
            set(TOBASA_OPENSSL_TARGET_DEBUG              "${_tobasa_openssl_target}")
            set(_tobasa_openssl_debug_ssl_import         "${_tobasa_openssl_ssl_import}")
            set(_tobasa_openssl_debug_crypto_import      "${_tobasa_openssl_crypto_import}")
            set(_tobasa_openssl_debug_ssl_location       "${_tobasa_openssl_ssl_location}")
            set(_tobasa_openssl_debug_crypto_location    "${_tobasa_openssl_crypto_location}")
         else()
            set(TOBASA_OPENSSL_TARGET_RELEASE            "${_tobasa_openssl_target}")
            set(_tobasa_openssl_release_ssl_import       "${_tobasa_openssl_ssl_import}")
            set(_tobasa_openssl_release_crypto_import    "${_tobasa_openssl_crypto_import}")
            set(_tobasa_openssl_release_ssl_location     "${_tobasa_openssl_ssl_location}")
            set(_tobasa_openssl_release_crypto_location  "${_tobasa_openssl_crypto_location}")
         endif()
      endforeach()

      add_custom_target(${TOBASA_OPENSSL_TARGET}
         COMMAND "${CMAKE_COMMAND}" 
            --build  "${CMAKE_BINARY_DIR}"
            --target "$<IF:$<CONFIG:Debug>,${TOBASA_OPENSSL_TARGET_DEBUG},${TOBASA_OPENSSL_TARGET_RELEASE}>"
            --config "$<IF:$<CONFIG:Debug>,Debug,Release>"
         USES_TERMINAL
         VERBATIM)

      foreach(_tobasa_openssl_config IN ITEMS Debug Release)
         string(TOLOWER "${_tobasa_openssl_config}" _tobasa_openssl_config_lower)
         if(_tobasa_openssl_config STREQUAL "Debug")
            set(_tobasa_openssl_external_target "${TOBASA_OPENSSL_TARGET_DEBUG}")
            set(_tobasa_openssl_ssl_import      "${_tobasa_openssl_debug_ssl_import}")
            set(_tobasa_openssl_crypto_import   "${_tobasa_openssl_debug_crypto_import}")
            set(_tobasa_openssl_ssl_location    "${_tobasa_openssl_debug_ssl_location}")
            set(_tobasa_openssl_crypto_location "${_tobasa_openssl_debug_crypto_location}")
         else()
            set(_tobasa_openssl_external_target "${TOBASA_OPENSSL_TARGET_RELEASE}")
            set(_tobasa_openssl_ssl_import      "${_tobasa_openssl_release_ssl_import}")
            set(_tobasa_openssl_crypto_import   "${_tobasa_openssl_release_crypto_import}")
            set(_tobasa_openssl_ssl_location    "${_tobasa_openssl_release_ssl_location}")
            set(_tobasa_openssl_crypto_location "${_tobasa_openssl_release_crypto_location}")
         endif()
         foreach(_tobasa_openssl_component IN ITEMS SSL Crypto)
            string(TOLOWER "${_tobasa_openssl_component}" _tobasa_openssl_component_lower)
            set(_tobasa_openssl_imported_target
               "tobasa_openssl_${_tobasa_openssl_component_lower}_${_tobasa_openssl_config_lower}")
            if(TOBASA_BUILD_SHARED_LIB)
               add_library(${_tobasa_openssl_imported_target} SHARED IMPORTED GLOBAL)
            else()
               add_library(${_tobasa_openssl_imported_target} STATIC IMPORTED GLOBAL)
            endif()

            if(_tobasa_openssl_component STREQUAL "SSL")
               set(_tobasa_openssl_imported_location  "${_tobasa_openssl_ssl_location}")
               set(_tobasa_openssl_imported_implib    "${_tobasa_openssl_ssl_import}")
            else()
               set(_tobasa_openssl_imported_location  "${_tobasa_openssl_crypto_location}")
               set(_tobasa_openssl_imported_implib    "${_tobasa_openssl_crypto_import}")
            endif()

            set_target_properties(${_tobasa_openssl_imported_target} PROPERTIES
               IMPORTED_LOCATION "${_tobasa_openssl_imported_location}")
            if(WIN32 AND TOBASA_BUILD_SHARED_LIB)
               set_target_properties(${_tobasa_openssl_imported_target} PROPERTIES
                  IMPORTED_IMPLIB "${_tobasa_openssl_imported_implib}")
            endif()
            add_dependencies(${_tobasa_openssl_imported_target}
               ${TOBASA_OPENSSL_TARGET})
         endforeach()
      endforeach()

      add_library(OpenSSL::SSL INTERFACE IMPORTED GLOBAL)
      add_library(OpenSSL::Crypto INTERFACE IMPORTED GLOBAL)
      set_target_properties(OpenSSL::SSL PROPERTIES
         INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_OPENSSL_INCLUDE_DIRS}"
         INTERFACE_LINK_LIBRARIES
            "$<$<CONFIG:Debug>:tobasa_openssl_ssl_debug>;$<$<NOT:$<CONFIG:Debug>>:tobasa_openssl_ssl_release>")
      set_target_properties(OpenSSL::Crypto PROPERTIES
         INTERFACE_INCLUDE_DIRECTORIES "${TOBASA_OPENSSL_INCLUDE_DIRS}"
         INTERFACE_LINK_LIBRARIES
            "$<$<CONFIG:Debug>:tobasa_openssl_crypto_debug>;$<$<NOT:$<CONFIG:Debug>>:tobasa_openssl_crypto_release>")

      set(TOBASA_OPENSSL_SSL_LIBRARY    "OpenSSL::SSL")
      set(TOBASA_OPENSSL_CRYPTO_LIBRARY "OpenSSL::Crypto")

      set(TOBASA_OPENSSL_FOUND      TRUE)
      set(TOBASA_OPENSSL_LIBRARIES  "OpenSSL::SSL;OpenSSL::Crypto")
      set(OPENSSL_FOUND             TRUE)
      set(OPENSSL_INCLUDE_DIR       "${TOBASA_OPENSSL_INCLUDE_DIRS}")
      set(OPENSSL_LIBRARIES         "OpenSSL::SSL;OpenSSL::Crypto")
      set(OPENSSL_SSL_LIBRARY       "${TOBASA_OPENSSL_SSL_LIBRARY}")
      set(OPENSSL_CRYPTO_LIBRARY    "${TOBASA_OPENSSL_CRYPTO_LIBRARY}")
      set(OPENSSL_LIBRARY_DIRS      "${TOBASA_OPENSSL_LIBRARY_DIRS}")

      message(STATUS "tobasa Building OpenSSL ${TOBASA_OPENSSL_VERSION_TAG} from source")
      message(STATUS "tobasa OpenSSL install dir      : ${TOBASA_OPENSSL_INSTALL_DIR}")
   endif()

   if(TOBASA_OPENSSL_FOUND)
      message(STATUS "tobasa OpenSSL include dirs     : ${TOBASA_OPENSSL_INCLUDE_DIRS}")
      message(STATUS "tobasa OpenSSL libraries        : ${TOBASA_OPENSSL_LIBRARIES}")
   else()
      message(FATAL_ERROR "tobasa OpenSSL configuration failed")
   endif()

endmacro()
