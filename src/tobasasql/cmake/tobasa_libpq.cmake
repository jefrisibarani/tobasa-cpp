macro(tobasa_configure_libpq)
   if(TOBASA_SQL_USE_PREBUILT_LIBPQ)

      if(TOBASA_LIBPQ_PREBUILT_BY_SCRIPT)
         message(STATUS "tobasasql Using source-built Libpq from ${TOBASA_LIBPQ_DIR}")

         if(TOBASA_BUILD_SHARED_LIB AND NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
            if(DEFINED TOBASA_LIBPQ_BUILT_SHARED)
               set(_libpq_shared    "${TOBASA_LIBPQ_BUILT_SHARED}")
            elseif(DEFINED TOBASA_LIBPQ_SHARED)
               set(_libpq_shared    "${TOBASA_LIBPQ_SHARED}")
            else()
               set(_libpq_shared    ON)
            endif()
         else()
            set(_libpq_shared       OFF)
         endif()

         if(WIN32)
            set(TOBASA_LIBPQ_INCLUDE_DIRS "$<IF:$<CONFIG:Debug>,${TOBASA_LIBPQ_DIR}/debug/include,${TOBASA_LIBPQ_DIR}/include>")
            set(TOBASA_LIBPQ_LIBRARY_DIRS "$<IF:$<CONFIG:Debug>,${TOBASA_LIBPQ_DIR}/debug/lib,${TOBASA_LIBPQ_DIR}/lib>")
         else()
            set(TOBASA_LIBPQ_INCLUDE_DIRS "${TOBASA_LIBPQ_DIR}/include")
            set(TOBASA_LIBPQ_LIBRARY_DIRS "${TOBASA_LIBPQ_DIR}/lib")
         endif()
         set(TOBASA_LIBPQ_LIBRARIES)

         if(WIN32)
            if(_libpq_shared)
               set(TOBASA_LIBPQ_LIBRARIES
                  "$<$<NOT:$<CONFIG:Debug>>:${TOBASA_LIBPQ_DIR}/lib/libpq.lib>"
                  "$<$<CONFIG:Debug>:${TOBASA_LIBPQ_DIR}/debug/lib/libpq.lib>")
            else()
               set(TOBASA_LIBPQ_LIBRARIES wldap32.lib)
               foreach(_library IN ITEMS libpq libpgcommon libpgport libpgcommon_shlib)
                  list(APPEND TOBASA_LIBPQ_LIBRARIES
                     "$<$<NOT:$<CONFIG:Debug>>:${TOBASA_LIBPQ_DIR}/lib/${_library}.lib>"
                     "$<$<CONFIG:Debug>:${TOBASA_LIBPQ_DIR}/debug/lib/${_library}.lib>")
               endforeach()
            endif()
         elseif(_libpq_shared)
            if(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
               set(_libpq_filename  "libpq.5.17.dylib")
            else()
               set(_libpq_filename  "libpq.so.5.17")
            endif()
            set(TOBASA_LIBPQ_LIBRARIES "${TOBASA_LIBPQ_DIR}/lib/${_libpq_filename}")
         else()
            set(TOBASA_LIBPQ_LIBRARIES
               "${TOBASA_LIBPQ_DIR}/lib/libpq.a"
               "${TOBASA_LIBPQ_DIR}/lib/libpgcommon.a"
               "${TOBASA_LIBPQ_DIR}/lib/libpgport.a"
               "${TOBASA_LIBPQ_DIR}/lib/libpgcommon_shlib.a")
            find_package(Threads REQUIRED)
            list(APPEND TOBASA_LIBPQ_LIBRARIES Threads::Threads ${CMAKE_DL_LIBS})
         endif()

         if(NOT _libpq_shared)
            if(DEFINED TOBASA_LIBPQ_BUILT_WITH_SSL)
               set(_libpq_built_with_ssl "${TOBASA_LIBPQ_BUILT_WITH_SSL}")
            elseif(DEFINED TOBASA_LIBPQ_WITH_SSL)
               set(_libpq_built_with_ssl "${TOBASA_LIBPQ_WITH_SSL}")
            else()
               set(_libpq_built_with_ssl "${OPENSSL_FOUND}")
            endif()
            if(_libpq_built_with_ssl)
               if(NOT TOBASA_OPENSSL_LIBRARIES)
                  message(FATAL_ERROR "Prepared static libpq uses OpenSSL, but no OpenSSL libraries were configured")
               endif()
               list(APPEND TOBASA_LIBPQ_LIBRARIES ${TOBASA_OPENSSL_LIBRARIES})
            endif()
         endif()
      else()
         message(STATUS "tobasasql Using prebuilt Libpq")

         if(NOT DEFINED TOBASA_LIBPQ_DIR)
            set(TOBASA_LIBPQ_DIR        "${TOBASA_LIBPQ_DIR_DEF}")
         endif()

         if(NOT DEFINED TOBASA_OPENSSL_DIR)
            set(TOBASA_OPENSSL_DIR     "${TOBASA_OPENSSL_DIR_DEF}")
         endif()
         if(DEFINED TOBASA_OPENSSL_DIR)
            set(ENV{OPENSSL_ROOT_DIR}  "${TOBASA_OPENSSL_DIR}")
         endif()

         set(TOBASA_LIBPQ_LIBRARIES wldap32.lib)
         foreach(_library IN ITEMS libpq libpgport libpgcommon)
            list(APPEND TOBASA_LIBPQ_LIBRARIES
               "$<$<NOT:$<CONFIG:Debug>>:${TOBASA_LIBPQ_DIR}/lib/${_library}.lib>"
               "$<$<CONFIG:Debug>:${TOBASA_LIBPQ_DIR}/debug/lib/${_library}.lib>")
         endforeach()
         list(APPEND TOBASA_LIBPQ_LIBRARIES ${TOBASA_OPENSSL_LIBRARIES})
         set(TOBASA_LIBPQ_INCLUDE_DIRS "${TOBASA_LIBPQ_DIR}/include")
         set(TOBASA_LIBPQ_LIBRARY_DIRS "${TOBASA_LIBPQ_DIR}/lib")
      endif()

      set(TOBASA_PGSQL_FOUND           TRUE)

   elseif(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasasql Finding Libpq with find_package VCPKG")
      else()
         message(STATUS "tobasasql Finding Libpq with find_package")
      endif()

      find_package(PostgreSQL ${TOBASA_LIBPQ_VERSION_MIN} QUIET)
      if(PostgreSQL_FOUND)
         set(TOBASA_LIBPQ_INCLUDE_DIRS "${PostgreSQL_INCLUDE_DIRS}")
         set(TOBASA_LIBPQ_LIBRARY_DIRS "${PostgreSQL_LIBRARY_DIRS}")
         set(TOBASA_LIBPQ_LIBRARIES    "PostgreSQL::PostgreSQL")
         set(TOBASA_PGSQL_FOUND        TRUE)

      else()
         message(STATUS "tobasasql Libpq ${TOBASA_LIBPQ_VERSION_MIN} or newer not found; building ${TOBASA_LIBPQ_VERSION} from source")
         
         # ---------------------------------------------------------
         # OpenSSL for libpq
         # ---------------------------------------------------------
         set(TOBASA_LIBPQ_USE_SYSTEM_OPENSSL FALSE)
         if(DEFINED TOBASA_LIBPQ_WITH_SSL AND NOT TOBASA_LIBPQ_WITH_SSL)
            # Preserve an explicit request to build libpq without TLS.
         elseif(TOBASA_OPENSSL_FOUND 
                AND NOT TOBASA_OPENSSL_PREBUILT_BY_SCRIPT 
                AND NOT TOBASA_BUILD_WITH_VCPKG
                AND NOT WIN32)
            set(TOBASA_LIBPQ_USE_SYSTEM_OPENSSL  TRUE)
            set(TOBASA_LIBPQ_WITH_SSL            ON)

         elseif(NOT TOBASA_OPENSSL_PREBUILT_BY_SCRIPT)
            include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/tobasa_openssl.cmake")
            tobasa_configure_openssl()
         endif()
         # ---------------------------------------------------------

         tobasa_build_libpq()

         tobasa_configure_libpq()

         set(TOBASA_LIBPQ_USE_SYSTEM_OPENSSL    FALSE)
         set(TOBASA_LIBPQ_BUILT_SHARED         "${TOBASA_LIBPQ_BUILT_SHARED}"   PARENT_SCOPE)
         set(TOBASA_LIBPQ_BUILT_WITH_SSL       "${TOBASA_LIBPQ_BUILT_WITH_SSL}" PARENT_SCOPE)
         set(TOBASA_LIBPQ_DIR                  "${TOBASA_LIBPQ_DIR}"            PARENT_SCOPE)
      endif()

   endif()

   message(STATUS "tobasasql Libpq include dirs    : ${TOBASA_LIBPQ_INCLUDE_DIRS}")
   message(STATUS "tobasasql Libpq library dirs    : ${TOBASA_LIBPQ_LIBRARY_DIRS}")
   message(STATUS "tobasasql Libpq libraries       : ${TOBASA_LIBPQ_LIBRARIES}")

   tbrecord_configure_dependency("LIBPQ" "${TOBASA_LIBPQ_VERSION}" "${PostgreSQL_VERSION_STRING}" "${TOBASA_PGSQL_FOUND}" "${TOBASA_LIBPQ_PREBUILT_BY_SCRIPT}" "${TOBASA_SQL_USE_PREBUILT_LIBPQ}" "")
endmacro()