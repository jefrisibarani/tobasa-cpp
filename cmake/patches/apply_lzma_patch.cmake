set(TARGET_FILE "${TOBASA_LIBLZMA_SOURCE_DIR}/CMakeLists.txt")

if(NOT EXISTS "${TARGET_FILE}")
   message(FATAL_ERROR "LibLZMA CMakeLists.txt not found: ${TARGET_FILE}")
endif()

file(READ "${TARGET_FILE}" CONTENTS)

set(OLD_TEXT "include(tests/tests.cmake OPTIONAL)")
set(NEW_TEXT "#include(tests/tests.cmake OPTIONAL)")

string(FIND "${CONTENTS}" "${NEW_TEXT}" PATCH_SOURCE)
if(NOT PATCH_SOURCE EQUAL -1)
   message(STATUS "tobasa LibLZMA CMake patch already applied")
   return()
endif()

string(REGEX MATCHALL "include\\(tests/tests\\.cmake OPTIONAL\\)" MATCHES "${CONTENTS}")
list(LENGTH MATCHES MATCH_COUNT)
if(NOT MATCH_COUNT EQUAL 1)
   message(FATAL_ERROR
      "Expected exactly one LibLZMA test include in ${TARGET_FILE}, found ${MATCH_COUNT}")
endif()

string(REPLACE "${OLD_TEXT}" "${NEW_TEXT}" CONTENTS "${CONTENTS}")
file(WRITE "${TARGET_FILE}" "${CONTENTS}")

message(STATUS "tobasa Applied LibLZMA CMake patch")