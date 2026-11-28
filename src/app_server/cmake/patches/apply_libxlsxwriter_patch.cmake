set(TARGET_FILE "${TOBASA_LIBXLSXWRITER_SOURCE_DIR}/CMakeLists.txt")

if(NOT EXISTS "${TARGET_FILE}")
   message(FATAL_ERROR
      "Libxlsxwriter CMakeLists.txt not found: ${TARGET_FILE}"
   )
endif()

file(READ "${TARGET_FILE}" CONTENTS)

set(OLD_FIND_ZLIB [=[find_package(ZLIB "1.2.8" REQUIRED)]=])
set(NEW_FIND_ZLIB [=[#find_package(ZLIB "1.2.8" REQUIRED)]=])

set(
   OLD_MINIZIP_INCLUDES
   [=[list(APPEND LXW_PRIVATE_INCLUDE_DIRS ${ZLIB_INCLUDE_DIRS})

# Set the minizip includes.]=]
)
set(
   NEW_MINIZIP_INCLUDES
   [=[list(APPEND LXW_PRIVATE_INCLUDE_DIRS ${ZLIB_INCLUDE_DIRS})
list(APPEND LXW_PRIVATE_INCLUDE_DIRS ${TOBASA_MINIZIP_INCLUDE_DIRS})

# Set the minizip includes.]=]
)

set(
   OLD_SYSTEM_MINIZIP
   [=[if(USE_SYSTEM_MINIZIP)
    if(MSVC)
        find_package(MINIZIP NAMES unofficial-minizip REQUIRED)
        set(MINIZIP_LIBRARIES unofficial::minizip::minizip)
    else()
        find_package(PkgConfig REQUIRED)
        pkg_check_modules(MINIZIP minizip)
        list(APPEND LXW_PRIVATE_INCLUDE_DIRS ${MINIZIP_INCLUDE_DIRS}/..)
    endif()
endif()]=]
)
set(
   NEW_SYSTEM_MINIZIP
   [=[if(USE_SYSTEM_MINIZIP)
    # if(MSVC)
    #     find_package(MINIZIP NAMES unofficial-minizip REQUIRED)
    #     set(MINIZIP_LIBRARIES unofficial::minizip::minizip)
    # else()
    #     find_package(PkgConfig REQUIRED)
    #     pkg_check_modules(MINIZIP minizip)
    #     list(APPEND LXW_PRIVATE_INCLUDE_DIRS ${MINIZIP_INCLUDE_DIRS}/..)
    # endif()
endif()]=]
)

set(OLD_LINK_ZLIB [=[target_link_libraries(${PROJECT_NAME} PRIVATE ZLIB::ZLIB)]=])
set(NEW_LINK_ZLIB [=[target_link_libraries(${PROJECT_NAME} PRIVATE ${ZLIB_LIBRARIES})]=])

set(
   OLD_LINK_MINIZIP
   [=[target_link_libraries(${PROJECT_NAME} PRIVATE ${MINIZIP_LIBRARIES})]=]
)
set(
   NEW_LINK_MINIZIP
   [=[target_link_libraries(${PROJECT_NAME} PRIVATE ${TOBASA_MINIZIP_LIBRARIES})]=]
)

set(
   OLD_OPENSSL_INCLUDES
   [=[if(USE_OPENSSL_MD5)
    find_package(OpenSSL REQUIRED)
    include_directories(${OPENSSL_INCLUDE_DIR})
endif()]=]
)
set(
   NEW_OPENSSL_INCLUDES
   [=[if(USE_OPENSSL_MD5)
    # OpenSSL is configured by the parent project.
    include_directories(${OPENSSL_INCLUDE_DIR})
endif()]=]
)

string(FIND "${CONTENTS}" "${NEW_FIND_ZLIB}" FIND_ZLIB_PATCH)
string(FIND "${CONTENTS}" "${NEW_LINK_ZLIB}" LINK_ZLIB_PATCH)
string(FIND "${CONTENTS}" "${NEW_MINIZIP_INCLUDES}" MINIZIP_INCLUDES_PATCH)
string(FIND "${CONTENTS}" "${NEW_SYSTEM_MINIZIP}" SYSTEM_MINIZIP_PATCH)
string(FIND "${CONTENTS}" "${NEW_LINK_MINIZIP}" LINK_MINIZIP_PATCH)
string(FIND "${CONTENTS}" "${NEW_OPENSSL_INCLUDES}" OPENSSL_INCLUDES_PATCH)

if(NOT FIND_ZLIB_PATCH EQUAL -1 AND
   NOT LINK_ZLIB_PATCH EQUAL -1 AND
   NOT MINIZIP_INCLUDES_PATCH EQUAL -1 AND
   NOT SYSTEM_MINIZIP_PATCH EQUAL -1 AND
   NOT LINK_MINIZIP_PATCH EQUAL -1 AND
   NOT OPENSSL_INCLUDES_PATCH EQUAL -1)
   message(STATUS "tobasa libxlsxwriter CMake patch already applied")
   return()
endif()

if(FIND_ZLIB_PATCH EQUAL -1)
   string(FIND "${CONTENTS}" "${OLD_FIND_ZLIB}" FIND_ZLIB_SOURCE)
   if(FIND_ZLIB_SOURCE EQUAL -1)
      message(FATAL_ERROR
         "Expected zlib find_package statement was not found in ${TARGET_FILE}"
      )
   endif()
   string(REPLACE "${OLD_FIND_ZLIB}" "${NEW_FIND_ZLIB}" CONTENTS "${CONTENTS}")
endif()

if(MINIZIP_INCLUDES_PATCH EQUAL -1)
   string(FIND "${CONTENTS}" "${OLD_MINIZIP_INCLUDES}" MINIZIP_INCLUDES_SOURCE)
   if(MINIZIP_INCLUDES_SOURCE EQUAL -1)
      message(FATAL_ERROR
         "Expected libxlsxwriter Minizip include section was not found in ${TARGET_FILE}"
      )
   endif()
   string(REPLACE "${OLD_MINIZIP_INCLUDES}" "${NEW_MINIZIP_INCLUDES}" CONTENTS "${CONTENTS}")
endif()

if(SYSTEM_MINIZIP_PATCH EQUAL -1)
   string(FIND "${CONTENTS}" "${OLD_SYSTEM_MINIZIP}" SYSTEM_MINIZIP_SOURCE)
   if(SYSTEM_MINIZIP_SOURCE EQUAL -1)
      message(FATAL_ERROR
         "Expected libxlsxwriter system Minizip section was not found in ${TARGET_FILE}"
      )
   endif()
   string(REPLACE "${OLD_SYSTEM_MINIZIP}" "${NEW_SYSTEM_MINIZIP}" CONTENTS "${CONTENTS}")
endif()

if(LINK_ZLIB_PATCH EQUAL -1)
   string(FIND "${CONTENTS}" "${OLD_LINK_ZLIB}" LINK_ZLIB_SOURCE)
   if(LINK_ZLIB_SOURCE EQUAL -1)
      message(FATAL_ERROR
         "Expected zlib target_link_libraries statement was not found in ${TARGET_FILE}"
      )
   endif()
   string(REPLACE "${OLD_LINK_ZLIB}" "${NEW_LINK_ZLIB}" CONTENTS "${CONTENTS}")
endif()

if(LINK_MINIZIP_PATCH EQUAL -1)
   string(FIND "${CONTENTS}" "${OLD_LINK_MINIZIP}" LINK_MINIZIP_SOURCE)
   if(LINK_MINIZIP_SOURCE EQUAL -1)
      message(FATAL_ERROR
         "Expected Minizip target_link_libraries statement was not found in ${TARGET_FILE}"
      )
   endif()
   string(REPLACE "${OLD_LINK_MINIZIP}" "${NEW_LINK_MINIZIP}" CONTENTS "${CONTENTS}")
endif()

if(OPENSSL_INCLUDES_PATCH EQUAL -1)
   string(FIND "${CONTENTS}" "${OLD_OPENSSL_INCLUDES}" OPENSSL_INCLUDES_SOURCE)
   if(OPENSSL_INCLUDES_SOURCE EQUAL -1)
      message(FATAL_ERROR
         "Expected libxlsxwriter OpenSSL section was not found in ${TARGET_FILE}"
      )
   endif()
   string(REPLACE "${OLD_OPENSSL_INCLUDES}" "${NEW_OPENSSL_INCLUDES}" CONTENTS "${CONTENTS}")
endif()

file(WRITE "${TARGET_FILE}" "${CONTENTS}")
message(STATUS "tobasa Applied libxlsxwriter CMake patch")