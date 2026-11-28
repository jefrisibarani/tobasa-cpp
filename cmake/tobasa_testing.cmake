include(FetchContent)
include(CTest)
include(GoogleTest)

if(NOT TARGET tobasa_test_support)
   add_subdirectory(${CMAKE_SOURCE_DIR}/src/test_support ${CMAKE_BINARY_DIR}/src/test_support EXCLUDE_FROM_ALL)
endif()

if(NOT TARGET GTest::gtest_main)
   set(gtest_force_shared_crt ON  CACHE BOOL "" FORCE)
   set(BUILD_GMOCK            OFF CACHE BOOL "" FORCE)
   set(INSTALL_GTEST          OFF CACHE BOOL "" FORCE)

   check_deps_lib_source_archive("googletest" "${TOBASA_GOOGLETEST_VERSION}" _has_googletest_archive _googletest_archive)
   if(_has_googletest_archive)
      message(STATUS "tobasa Using GoogleTest Archive ${_googletest_archive}")
      extract_deps_lib_source_archive("${_googletest_archive}" "${CMAKE_BINARY_DIR}/_deps/googletest-src" googletest_SOURCE_DIR)
      set(googletest_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/googletest-build")
      add_subdirectory("${googletest_SOURCE_DIR}" "${googletest_BINARY_DIR}" EXCLUDE_FROM_ALL)
   else()
      message(STATUS "tobasa Fetching GoogleTest ${TOBASA_GOOGLETEST_VERSION}")
      FetchContent_Declare(
         googletest
         URL "https://github.com/google/googletest/archive/refs/tags/v${TOBASA_GOOGLETEST_VERSION}.tar.gz"
         DOWNLOAD_NAME "googletest-${TOBASA_GOOGLETEST_VERSION}.tar.gz"
         DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
         DOWNLOAD_EXTRACT_TIMESTAMP TRUE
      )
      FetchContent_MakeAvailable(googletest)
   endif()
endif()

function(tobasa_add_google_test target_name)
   set(options)
   set(oneValueArgs)
   set(multiValueArgs SOURCES)
   cmake_parse_arguments(TOBASA_GT "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

   if(NOT TOBASA_GT_SOURCES)
      message(FATAL_ERROR "tobasa_add_google_test requires SOURCES argument")
   endif()

   add_executable(${target_name} ${TOBASA_GT_SOURCES})
   target_link_libraries(${target_name} PRIVATE GTest::gtest_main)

   set_target_properties(${target_name} PROPERTIES
      RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/$<CONFIG>"
      LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/$<CONFIG>"
      ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib/$<CONFIG>"
   )

   gtest_discover_tests(${target_name} DISCOVERY_MODE PRE_TEST)
endfunction()