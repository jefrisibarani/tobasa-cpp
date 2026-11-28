cmake_minimum_required(VERSION 3.24)
cmake_policy(SET CMP0091 NEW)

option(SQLITE3_BUILD_SHARED "" OFF)

project(sqlite3 C)

if(NOT DEFINED TOBASA_SQLITE3_SOURCE_DIR OR NOT EXISTS "${TOBASA_SQLITE3_SOURCE_DIR}/sqlite3.c")
   message(FATAL_ERROR "Official SQLite3 amalgamation files were not fetched")
endif()

if(NOT EXISTS "${TOBASA_SQLITE3_SOURCE_DIR}/sqlite3.h")
   message(FATAL_ERROR "Official SQLite3 header not found under ${TOBASA_SQLITE3_SOURCE_DIR}")
endif()

sqlite3_version_to_version_number("${TOBASA_SQLITE3_VERSION_MIN}" _sqlite3_version_number_minimal)

# Detect SQLITE_VERSION_NUMBER
file(STRINGS "${TOBASA_SQLITE3_SOURCE_DIR}/sqlite3.h"
   _sqlite3_version_number_line
   LIMIT_COUNT 1
   REGEX "^#[ \t]*define[ \t]+SQLITE_VERSION_NUMBER[ \t]+")
if(NOT _sqlite3_version_number_line)
   message(FATAL_ERROR "Cannot determine the SQLite3 version number")
endif()

string(REGEX MATCH "[0-9]+" _sqlite3_version_number "${_sqlite3_version_number_line}")

if(NOT _sqlite3_version_number OR _sqlite3_version_number LESS _sqlite3_version_number_minimal)
   message(FATAL_ERROR "SQLite3 version ${TOBASA_SQLITE3_VERSION_MIN} or newer is required. (found SQLITE_VERSION_NUMBER=${_sqlite3_version_number})")
endif()

# Detect SQLITE_VERSION
file(STRINGS "${TOBASA_SQLITE3_SOURCE_DIR}/sqlite3.h"
   _sqlite3_version_line
   LIMIT_COUNT 1
   REGEX "^#[ \t]*define[ \t]+SQLITE_VERSION[ \t]+")
if(NOT _sqlite3_version_line)
   message(FATAL_ERROR "Cannot determine the SQLite3 version")
endif()
string(REGEX MATCH
   "^#[ \t]*define[ \t]+SQLITE_VERSION[ \t]+\"([0-9]+\\.[0-9]+\\.[0-9]+)\""
   _sqlite3_version_match
   "${_sqlite3_version_line}")
if(NOT _sqlite3_version_match)
   message(FATAL_ERROR "Cannot parse SQLITE_VERSION from ${TOBASA_SQLITE3_SOURCE_DIR}/sqlite3.h")
endif()
set(_sqlite3_version "${CMAKE_MATCH_1}")


if(SQLITE3_BUILD_SHARED)
   add_library(${PROJECT_NAME} SHARED)

   if(WIN32)
      target_compile_definitions(${PROJECT_NAME}
         PRIVATE "SQLITE_API=__declspec(dllexport)"
         INTERFACE "SQLITE_API=__declspec(dllimport)")
   endif()

   # if(UNIX)
   #    target_compile_definitions(${PROJECT_NAME}
   #       PRIVATE "SQLITE_API=__attribute__((visibility(\"default\")))" )
   # endif()
else()
   add_library(${PROJECT_NAME} STATIC)
endif()

target_sources(${PROJECT_NAME}
   PRIVATE ${TOBASA_SQLITE3_SOURCE_DIR}/sqlite3.c
)

target_include_directories(${PROJECT_NAME}
   PUBLIC ${TOBASA_SQLITE3_SOURCE_DIR}
)

if(MSVC)
   target_compile_definitions(${PROJECT_NAME}
      PRIVATE _CRT_SECURE_NO_WARNINGS
              _CRT_SECURE_NO_DEPRECATE
              _CRT_NONSTDC_NO_WARNINGS
              _CRT_NONSTDC_NO_DEPRECATE)
endif()

target_compile_definitions(${PROJECT_NAME}
   PRIVATE
      SQLITE_THREADSAFE=1
      SQLITE_DQS=0
      SQLITE_MAX_ATTACHED=10
      SQLITE_SOUNDEX=1
      SQLITE_SECURE_DELETE=1
      SQLITE_ENABLE_FTS3=1
      SQLITE_ENABLE_FTS3_PARENTHESIS=1
      SQLITE_ENABLE_FTS4=1
      SQLITE_ENABLE_FTS5=1
      SQLITE_ENABLE_RTREE=1
      SQLITE_ENABLE_GEOPOLY=1
      SQLITE_ENABLE_MATH_FUNCTIONS=1
      SQLITE_TEMP_STORE=2
      SQLITE_USE_URI=1
      SQLITE_OMIT_SHARED_CACHE=0
      SQLITE_DEFAULT_FOREIGN_KEYS=1
      SQLITE_LIKE_DOESNT_MATCH_BLOBS=1
   )

target_compile_definitions(${PROJECT_NAME}
   PUBLIC
      SQLITE_ENABLE_COLUMN_METADATA=1
      SQLITE_ENABLE_PREUPDATE_HOOK=1
      #SQLITE_ENABLE_SESSION=1
      #SQLITE_ENABLE_SNAPSHOT=1
   )


find_package(Threads REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE Threads::Threads)

if(CMAKE_DL_LIBS)
   target_link_libraries(${PROJECT_NAME} PRIVATE ${CMAKE_DL_LIBS})
endif()

if(UNIX)
   target_link_libraries(${PROJECT_NAME} PRIVATE m)
endif()


add_library(Tobasa::SQLite3 ALIAS ${PROJECT_NAME})