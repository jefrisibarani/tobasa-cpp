macro(tobasa_configure_openssl)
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

      if(TOBASA_OPENSSL_PREBUILT_BY_SCRIPT AND WIN32)
         foreach(_library IN ITEMS libssl.lib libcrypto.lib)
            if(NOT EXISTS "${TOBASA_OPENSSL_DIR}/lib/${_library}" OR
               NOT EXISTS "${TOBASA_OPENSSL_DIR}/debug/lib/${_library}")
               message(FATAL_ERROR "Prepared OpenSSL library ${_library} is missing for Debug or Release")
            endif()
         endforeach()
         set(OPENSSL_LIBRARIES
            "$<$<CONFIG:Debug>:${TOBASA_OPENSSL_DIR}/debug/lib/libssl.lib>"
            "$<$<CONFIG:Debug>:${TOBASA_OPENSSL_DIR}/debug/lib/libcrypto.lib>"
            "$<$<NOT:$<CONFIG:Debug>>:${TOBASA_OPENSSL_DIR}/lib/libssl.lib>"
            "$<$<NOT:$<CONFIG:Debug>>:${TOBASA_OPENSSL_DIR}/lib/libcrypto.lib>")
         set(TOBASA_OPENSSL_LIBRARIES "${OPENSSL_LIBRARIES}")
      endif()

   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding OpenSSL with find_package VCPKG")
      else()
         message(STATUS "tobasa Finding OpenSSL with find_package")
      endif()

      find_package(OpenSSL ${TOBASA_OPENSSL_VERSION_MIN} QUIET)
      if(NOT OPENSSL_FOUND)
         message(STATUS "tobasa OpenSSL ${TOBASA_OPENSSL_VERSION_MIN} or newer not found; building ${TOBASA_OPENSSL_VERSION} from source")
         tobasa_build_openssl()
         set(OPENSSL_ROOT_DIR                  "${TOBASA_OPENSSL_DIR}" CACHE PATH "OpenSSL root directory" FORCE)
         set(ENV{OPENSSL_ROOT_DIR}             "${TOBASA_OPENSSL_DIR}")

         foreach(_openssl_variable IN ITEMS
            OPENSSL_INCLUDE_DIR
            OPENSSL_SSL_LIBRARY
            OPENSSL_CRYPTO_LIBRARY
            OPENSSL_LIBRARIES
            OPENSSL_VERSION)
            unset(${_openssl_variable} CACHE)
            unset(${_openssl_variable})
         endforeach()
         find_package(OpenSSL ${TOBASA_OPENSSL_VERSION_MIN} REQUIRED)
      endif()

      set(TOBASA_OPENSSL_FOUND          ${OPENSSL_FOUND})
      set(TOBASA_OPENSSL_INCLUDE_DIRS   "${OPENSSL_INCLUDE_DIR}")
      set(TOBASA_OPENSSL_LIBRARIES      OpenSSL::SSL OpenSSL::Crypto)
      set(TOBASA_OPENSSL_LIBRARY_DIRS   "${OPENSSL_LIBRARY_DIRS}")
      set(TOBASA_OPENSSL_SSL_LIBRARY    "${OPENSSL_SSL_LIBRARY}")
      set(TOBASA_OPENSSL_CRYPTO_LIBRARY "${OPENSSL_CRYPTO_LIBRARY}")
   endif()

   if(TOBASA_OPENSSL_FOUND)
      if(CMAKE_DL_LIBS AND TOBASA_OPENSSL_CRYPTO_LIBRARY MATCHES "\\.a$")
         list(REMOVE_ITEM TOBASA_OPENSSL_LIBRARIES ${CMAKE_DL_LIBS})
         list(APPEND TOBASA_OPENSSL_LIBRARIES
            "$<LINK_GROUP:RESCAN,${TOBASA_OPENSSL_CRYPTO_LIBRARY},${CMAKE_DL_LIBS}>")
      endif()
      message(STATUS "tobasa OpenSSL include dirs     : ${TOBASA_OPENSSL_INCLUDE_DIRS}")
      message(STATUS "tobasa OpenSSL libraries        : ${TOBASA_OPENSSL_LIBRARIES}")
   else()
      message(FATAL_ERROR "tobasa OpenSSL configuration failed")
   endif()

   tbrecord_configure_dependency("OPENSSL" "${TOBASA_OPENSSL_VERSION}" "${OPENSSL_VERSION}" "${OPENSSL_FOUND}" "${TOBASA_OPENSSL_PREBUILT_BY_SCRIPT}" "${TOBASA_USE_PREBUILT_OPENSSL}" "")
endmacro()
