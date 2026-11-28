cmake_minimum_required(VERSION 3.11)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
   project(tobasa_libiconv_wrapper LANGUAGES C)
endif()

file(TO_CMAKE_PATH "${TOBASA_LIBICONV_SOURCE_DIR}" TOBASA_LIBICONV_SOURCE_DIR)
if(NOT DEFINED TOBASA_LIBICONV_SOURCE_DIR OR
   NOT EXISTS "${TOBASA_LIBICONV_SOURCE_DIR}/lib/iconv.c")
   message(FATAL_ERROR
      "LibIconv source files not found under ${TOBASA_LIBICONV_SOURCE_DIR}")
endif()

include(CheckFunctionExists)
include(CheckIncludeFile)
include(CheckSymbolExists)
include(TestBigEndian)

check_function_exists(getc_unlocked HAVE_GETC_UNLOCKED)
check_function_exists(mbrtowc HAVE_MBRTOWC)
check_function_exists(setlocale HAVE_SETLOCALE)
check_function_exists(wcrtomb HAVE_WCRTOMB)
check_include_file(langinfo.h HAVE_LANGINFO_H)
if(HAVE_LANGINFO_H)
   check_symbol_exists(nl_langinfo "langinfo.h" HAVE_LANGINFO_CODESET)
else()
   set(HAVE_LANGINFO_CODESET 0)
endif()
check_symbol_exists(EILSEQ "errno.h" HAVE_EILSEQ)
test_big_endian(IS_BIG_ENDIAN)
if(IS_BIG_ENDIAN)
   set(WORDS_LITTLEENDIAN 0)
else()
   set(WORDS_LITTLEENDIAN 1)
endif()

set(ENABLE_EXTRA 0)
set(ENABLE_RELOCATABLE 0)
set(HAVE_ICONV 0)
set(HAVE_STDDEF_H 1)
set(HAVE_STDLIB_H 1)
set(HAVE_STRING_H 1)
set(HAVE_VISIBILITY 0)
set(HAVE_WORKING_O_NOFOLLOW 0)
foreach(_feature HAVE_GETC_UNLOCKED HAVE_LANGINFO_CODESET HAVE_MBRTOWC HAVE_SETLOCALE HAVE_WCRTOMB)
   if(${_feature})
      set(${_feature} 1)
   else()
      set(${_feature} 0)
   endif()
endforeach()

if(HAVE_EILSEQ)
   set(EILSEQ EILSEQ)
else()
   set(EILSEQ EINVAL)
endif()
set(DLL_VARIABLE "")
set(ICONV_CONST "")
set(USE_MBSTATE_T 0)
set(BROKEN_WCHAR_H 0)

file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/include")
configure_file(
   "${CMAKE_CURRENT_SOURCE_DIR}/config.h.in"
   "${CMAKE_CURRENT_BINARY_DIR}/config.h"
   @ONLY)
configure_file(
   "${TOBASA_LIBICONV_SOURCE_DIR}/include/iconv.h.in"
   "${CMAKE_CURRENT_BINARY_DIR}/include/iconv.h"
   @ONLY)
configure_file(
   "${TOBASA_LIBICONV_SOURCE_DIR}/libcharset/include/localcharset.h.in"
   "${CMAKE_CURRENT_BINARY_DIR}/include/localcharset.h"
   @ONLY)

add_library(
   tobasa_libiconv STATIC
   "${TOBASA_LIBICONV_SOURCE_DIR}/lib/iconv.c"
   "${TOBASA_LIBICONV_SOURCE_DIR}/lib/compat.c"
   "${TOBASA_LIBICONV_SOURCE_DIR}/libcharset/lib/localcharset.c")
target_include_directories(
   tobasa_libiconv
   PUBLIC "${CMAKE_CURRENT_BINARY_DIR}/include"
   PRIVATE
      "${CMAKE_CURRENT_BINARY_DIR}"
      "${TOBASA_LIBICONV_SOURCE_DIR}/lib"
      "${TOBASA_LIBICONV_SOURCE_DIR}/libcharset/include")
target_compile_definitions(tobasa_libiconv PRIVATE BUILDING_LIBICONV)
