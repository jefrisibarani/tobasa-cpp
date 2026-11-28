get_filename_component(_TOBASA_BUILD_OPENSSL_ROOT "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
if(NOT COMMAND check_deps_lib_source_archive)
   include("${_TOBASA_BUILD_OPENSSL_ROOT}/cmake/utils.cmake")
endif()

if(NOT DEFINED TOBASA_DEPENDENCIES_DOWNLOAD_DIR)
   set(TOBASA_DEPENDENCIES_DOWNLOAD_DIR "${_TOBASA_BUILD_OPENSSL_ROOT}/_downloads")
endif()

# Build the pinned OpenSSL release from source and install the libraries and
# headers used by Tobasa's prepared-dependency configuration.
function(tobasa_do_build_openssl)
   set(_openssl_version "${TOBASA_OPENSSL_VERSION}")
   set(_openssl_sha256  "${TOBASA_OPENSSL_ARCHIVE_SHA256}")
   set(_openssl_url     "https://github.com/openssl/openssl/releases/download/openssl-${_openssl_version}/openssl-${_openssl_version}.tar.gz")

   if(DEFINED TOBASA_OPENSSL_BUILD_INSTALL_DIR)
      set(_install_root "${TOBASA_OPENSSL_BUILD_INSTALL_DIR}")
   else()
      set(_install_root "${_TOBASA_BUILD_OPENSSL_ROOT}/_deps_bin/openssl")
   endif()

   if(DEFINED TOBASA_OPENSSL_BUILD_WORK_DIR)
      set(_work_root "${TOBASA_OPENSSL_BUILD_WORK_DIR}")
   else()
      set(_work_root "${_TOBASA_BUILD_OPENSSL_ROOT}/build/_deps/openssl-${_openssl_version}")
   endif()

   # Non-monolithic shared builds default to shared OpenSSL and may override
   # that choice; static and monolithic builds use static OpenSSL.
   if(TOBASA_BUILD_SHARED_LIB AND NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
      if(DEFINED TOBASA_OPENSSL_SHARED)
         set(_build_shared "${TOBASA_OPENSSL_SHARED}")
      else()
         set(_build_shared ON)
      endif()
   else()
      set(_build_shared OFF)
   endif()

   if(_build_shared)
      set(_shared_option shared)
   else()
      set(_shared_option no-shared)
   endif()

   # Reuse an installation only when its required outputs match this version,
   # linkage mode, and host platform.
   set(_build_options "${_build_shared}")
   if(_build_shared)
      string(APPEND _build_options "|no-zlib|no-zstd")
      if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
         string(APPEND _build_options "|origin-runpath")
      endif()
   endif()
   set(_build_signature "${_openssl_version}|${_build_options}|${CMAKE_HOST_SYSTEM_NAME}|${CMAKE_HOST_SYSTEM_PROCESSOR}")
   set(_build_marker "${_install_root}/.tobasa-openssl-build-info")
   set(_installed_outputs_valid TRUE)
   if(NOT EXISTS "${_install_root}/include/openssl/ssl.h")
      set(_installed_outputs_valid FALSE)
   endif()
   if(CMAKE_HOST_WIN32)
      foreach(_library IN ITEMS libssl.lib libcrypto.lib)
         if(NOT EXISTS "${_install_root}/lib/${_library}" OR
            NOT EXISTS "${_install_root}/debug/lib/${_library}")
            set(_installed_outputs_valid FALSE)
         endif()
      endforeach()
      if(_build_shared AND
         (NOT EXISTS "${_install_root}/bin/libssl-3-x64.dll" OR
          NOT EXISTS "${_install_root}/bin/libcrypto-3-x64.dll" OR
          NOT EXISTS "${_install_root}/debug/bin/libssl-3-x64.dll" OR
          NOT EXISTS "${_install_root}/debug/bin/libcrypto-3-x64.dll"))
         set(_installed_outputs_valid FALSE)
      endif()
   else()
      if(_build_shared)
         if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Darwin")
            set(_library_suffix ".dylib")
         else()
            set(_library_suffix ".so")
         endif()
      else()
         set(_library_suffix ".a")
      endif()
      foreach(_library IN ITEMS libssl libcrypto)
         if(NOT EXISTS "${_install_root}/lib/${_library}${_library_suffix}")
            set(_installed_outputs_valid FALSE)
         endif()
      endforeach()
   endif()
   # A matching marker alone is insufficient if an installed library or header
   # has been removed.
   if(EXISTS "${_build_marker}" AND _installed_outputs_valid)
      file(READ "${_build_marker}" _installed_build_signature)
      if(_installed_build_signature STREQUAL _build_signature)
         message(STATUS "tobasa OpenSSL ${_openssl_version} is already prepared under ${_install_root}")
         return()
      endif()
   endif()

   set(_download_dir "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}")
   file(MAKE_DIRECTORY "${_work_root}" "${_download_dir}")

   check_deps_lib_source_archive("openssl" "${_openssl_version}" _has_openssl_archive _archive)
   if(_has_openssl_archive)
      message(STATUS "tobasa Using OpenSSL Archive ${_archive}")
   else()
      set(_archive "${_download_dir}/openssl-${_openssl_version}.tar.gz")
      message(STATUS "tobasa Downloading OpenSSL ${_openssl_version}")
      file(DOWNLOAD
         "${_openssl_url}"
         "${_archive}"
         EXPECTED_HASH "SHA256=${_openssl_sha256}"
         SHOW_PROGRESS
         STATUS _download_status
         LOG _download_log)
      list(GET _download_status 0 _download_result)
      if(NOT _download_result EQUAL 0)
         message(FATAL_ERROR "OpenSSL download failed: ${_download_status}\n${_download_log}")
      endif()
   endif()

   # Verify the pinned source archive before extracting or building it.
   file(SHA256 "${_archive}" _actual_sha256)
   if(NOT _actual_sha256 STREQUAL _openssl_sha256)
      message(FATAL_ERROR "OpenSSL archive hash mismatch: expected ${_openssl_sha256}, got ${_actual_sha256}")
   endif()

   if(CMAKE_HOST_WIN32)
      if(DEFINED TOBASA_PERL_EXECUTABLE AND EXISTS "${TOBASA_PERL_EXECUTABLE}")
         set(_perl "${TOBASA_PERL_EXECUTABLE}")
      else()
         find_program(_perl NAMES perl REQUIRED)
      endif()
      if(DEFINED TOBASA_NASM_EXECUTABLE AND EXISTS "${TOBASA_NASM_EXECUTABLE}")
         set(_nasm "${TOBASA_NASM_EXECUTABLE}")
      else()
         find_program(_nasm NAMES nasm REQUIRED)
      endif()
      find_program(_nmake NAMES nmake REQUIRED)
      get_filename_component(_nasm_dir "${_nasm}" DIRECTORY)
      set(_openssl_target VC-WIN64A)
      set(_configurations Debug Release)
   else()
      find_program(_perl NAMES perl REQUIRED)
      find_program(_make NAMES gmake make REQUIRED)
      set(_configurations Release)
   endif()

   set(_source_parent "${_work_root}/source")
   extract_deps_lib_source_archive("${_archive}" "${_source_parent}" _source_dir)
   if(NOT EXISTS "${_source_dir}/Configure")
      message(FATAL_ERROR "OpenSSL Configure script not found in ${_source_dir}")
   endif()

   foreach(_configuration IN LISTS _configurations)
      string(TOLOWER "${_configuration}" _configuration_lower)
      set(_build_dir "${_work_root}/build-${_configuration_lower}")
      file(MAKE_DIRECTORY "${_build_dir}")

      if(_configuration STREQUAL "Debug")
         set(_install_dir "${_install_root}/debug")
         set(_configure_type --debug)
         if(_build_shared)
            set(_crt_flag "/MDd")
         else()
            set(_crt_flag "/MTd")
         endif()
      else()
         set(_install_dir "${_install_root}")
         set(_configure_type --release)
         if(_build_shared)
            set(_crt_flag "/MD")
         else()
            set(_crt_flag "/MT")
         endif()
      endif()

      file(MAKE_DIRECTORY "${_install_dir}")

      if(CMAKE_HOST_WIN32)
         # Build only the libraries, and put the NASM tools on PATH for OpenSSL.
         set(_configure_args
            "${_openssl_target}"
            enable-asm no-apps no-docs no-tests
            "${_shared_option}" "${_configure_type}"
            "CFLAGS=${_crt_flag}"
            "--prefix=${_install_dir}"
            "--openssldir=${_install_dir}/ssl")
         if(_build_shared)
            list(APPEND _configure_args no-zlib no-zstd)
         endif()

         message(STATUS "tobasa Configuring OpenSSL ${_openssl_version} (${_configuration})")
         execute_process(
            COMMAND "${CMAKE_COMMAND}" -E env "PATH=${_nasm_dir};$ENV{PATH}"
               "${_perl}" "${_source_dir}/Configure" ${_configure_args}
            WORKING_DIRECTORY "${_build_dir}"
            RESULT_VARIABLE _configure_result)
      else()
         # Tobasa's dependency lookup expects OpenSSL libraries under lib.
         set(_configure_args
            enable-asm no-apps no-docs no-tests
            "${_shared_option}" "${_configure_type}"
            "--prefix=${_install_dir}"
            "--libdir=lib"
            "--openssldir=${_install_dir}/ssl")
         if(_build_shared)
            list(APPEND _configure_args no-zlib no-zstd)
         endif()

         message(STATUS "tobasa Configuring OpenSSL ${_openssl_version}")
         execute_process(
            COMMAND "${_perl}" "${_source_dir}/Configure" ${_configure_args}
            WORKING_DIRECTORY "${_build_dir}"
            RESULT_VARIABLE _configure_result)
      endif()

      if(NOT "${_configure_result}" STREQUAL "0")
         message(FATAL_ERROR "OpenSSL ${_configuration} configure failed with result ${_configure_result}")
      endif()

      message(STATUS "tobasa Building OpenSSL ${_openssl_version} (${_configuration})")
      if(CMAKE_HOST_WIN32)
         execute_process(
            COMMAND "${CMAKE_COMMAND}" -E env "PATH=${_nasm_dir};$ENV{PATH}"
               "${_nmake}" build_sw
            WORKING_DIRECTORY "${_build_dir}"
            RESULT_VARIABLE _build_result)
      else()
         if(CMAKE_BUILD_PARALLEL_LEVEL)
            set(_make_parallel_args "-j${CMAKE_BUILD_PARALLEL_LEVEL}")
         else()
            set(_make_parallel_args -j)
         endif()
         if(_build_shared AND CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
            execute_process(
               COMMAND "${CMAKE_COMMAND}" -E env "LD_RUN_PATH=$ORIGIN"
                  "${_make}" ${_make_parallel_args} build_sw
               WORKING_DIRECTORY "${_build_dir}"
               RESULT_VARIABLE _build_result)
         else()
            execute_process(
               COMMAND "${_make}" ${_make_parallel_args} build_sw
               WORKING_DIRECTORY "${_build_dir}"
               RESULT_VARIABLE _build_result)
         endif()
      endif()

      if(NOT "${_build_result}" STREQUAL "0")
         message(FATAL_ERROR "OpenSSL ${_configuration} build failed with result ${_build_result}")
      endif()

      message(STATUS "tobasa Installing OpenSSL ${_openssl_version} (${_configuration})")
      if(CMAKE_HOST_WIN32)
         execute_process(
            COMMAND "${CMAKE_COMMAND}" -E env "PATH=${_nasm_dir};$ENV{PATH}"
               "${_nmake}" install_sw
            WORKING_DIRECTORY "${_build_dir}"
            RESULT_VARIABLE _install_result)
      else()
         execute_process(
            COMMAND "${_make}" install_sw
            WORKING_DIRECTORY "${_build_dir}"
            RESULT_VARIABLE _install_result)
      endif()

      if(NOT "${_install_result}" STREQUAL "0")
         message(FATAL_ERROR "OpenSSL ${_configuration} install failed with result ${_install_result}")
      endif()
   endforeach()

   # Confirm the installed headers and, on Windows, both configurations'
   # libraries before recording the successful build.
   if(NOT EXISTS "${_install_root}/include/openssl/ssl.h")
      message(FATAL_ERROR "OpenSSL headers were not installed under ${_install_root}")
   endif()

   if(CMAKE_HOST_WIN32)
      foreach(_library IN ITEMS libssl.lib libcrypto.lib)
         if(NOT EXISTS "${_install_root}/lib/${_library}" OR
            NOT EXISTS "${_install_root}/debug/lib/${_library}")
            message(FATAL_ERROR "OpenSSL library ${_library} was not installed for both configurations")
         endif()
      endforeach()
   endif()

   file(WRITE "${_build_marker}" "${_build_signature}")
   message(STATUS "tobasa OpenSSL ${_openssl_version} installed under ${_install_root}")
endfunction()