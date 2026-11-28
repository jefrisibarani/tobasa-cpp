cmake_minimum_required(VERSION 3.24)
cmake_policy(SET CMP0091 NEW)
if(POLICY CMP0169)
   cmake_policy(SET CMP0169 OLD)
endif()

# The project
project(webservice LANGUAGES CXX)

option(TOBASA_BUILD_IN_MEMORY_RESOURCES "Whether to use compiled resources" OFF)

if(TOBASA_BUILD_IN_MEMORY_RESOURCES)
   message(STATUS "tobasa Using in-memory resources")
endif()

if(NOT TOBASA_USE_STD_CALENDAR_TZONE AND TOBASA_BUILD_IN_MEMORY_TZDB)
   message(STATUS "tobasa Using in-memory timezone data")
endif()

if(TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF OR TOBASA_BUILD_CHAT_MODULE)
   include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/tobasa_protobuf.cmake")
   tobasa_configure_protobuf()
endif()


# The executable
project(webservice)
add_executable(${PROJECT_NAME})
include(${PROJECT_SOURCE_DIR}/cmake/sources.cmake)

# Target Sources
# -------------------------------------------------------
target_sources( ${PROJECT_NAME}
   PRIVATE ${APP_SOURCES_LIST}
   PRIVATE ${APP_HEADERS_LIST}
   PRIVATE ${APP_HEADERS_RESOURCES_LIST}
   PRIVATE ${PROJECT_SOURCE_DIR}/src/build_info.cpp
   PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/resources/config_resources.cpp
   PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/resources/tls_asset_resources.cpp
   PRIVATE $<$<CXX_COMPILER_ID:MSVC>:${PROJECT_SOURCE_DIR}/src/tobasa_app.rc> )

if(TOBASA_BUILD_IN_MEMORY_RESOURCES)
   target_sources( ${PROJECT_NAME}
      PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/resources/template_resources.cpp
      PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/resources/wwwroot_resources.cpp )
endif()

if(TOBASA_BUILD_LIS_ENGINE)
   target_sources( ${PROJECT_NAME} 
      PRIVATE ${APP_LIS_SOURCES_LIST}
      PRIVATE ${APP_LIS_HEADERS_LIST} )
   
   if(TOBASA_BUILD_IN_MEMORY_RESOURCES)
      target_sources( ${PROJECT_NAME}
         PRIVATE ${APP_LIS_RESOURCES_HEADERS_LIST}
         PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/resources/template_lis_resources.cpp)
   endif()

endif()

if(TOBASA_BUILD_TESTS)
   target_sources( ${PROJECT_NAME} 
      PRIVATE ${APP_TEST_HEADERS_LIST}
      PRIVATE ${APP_TEST_SOURCES_LIST} )
   
   if (TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF)
      target_sources( ${PROJECT_NAME}
         PRIVATE ${APP_TEST_WSCHAT_PROBUF_HEADERS_LIST}
         PRIVATE ${APP_TEST_WSCHAT_PROBUF_SOURCES_LIST} )
   endif()
endif()

# Target link libraries, compile definitions, include dirs
# -------------------------------------------------------
target_link_libraries( ${PROJECT_NAME} PRIVATE tobasa tobasasql tobasahttp tobasaweb)
tobasa_stage_shared_runtime(${PROJECT_NAME} tobasa tobasasql tobasahttp tobasaweb tobasalis tobasadicom sqlite3_mc)

if (TOBASA_BUILD_LIS_ENGINE)   
   target_link_libraries( ${PROJECT_NAME} PRIVATE tobasalis)
   target_compile_definitions( ${PROJECT_NAME} PRIVATE TOBASA_USE_LIS_ENGINE)
endif()

target_include_directories( ${PROJECT_NAME}
   PRIVATE ${PROJECT_SOURCE_DIR}/src
   PRIVATE ${PROJECT_SOURCE_DIR}/src/core
   PRIVATE ${PROJECT_SOURCE_DIR}/src/resources 
)

if(TOBASA_BUILD_TESTS)
   target_include_directories( ${PROJECT_NAME} PRIVATE ${PROJECT_SOURCE_DIR}/src/test )
   target_include_directories( ${PROJECT_NAME} PRIVATE ${PROJECT_SOURCE_DIR}/src/test_ws )
   target_compile_definitions( ${PROJECT_NAME} PRIVATE TOBASA_USE_TESTS_MODULE)
endif()

if(TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF OR TOBASA_BUILD_CHAT_MODULE)
   target_link_libraries(${PROJECT_NAME} PRIVATE ${TOBASA_PROTOBUF_LIBRARIES})
   if(TOBASA_PROTOBUF_INCLUDE_DIRS)
      target_include_directories(${PROJECT_NAME} PRIVATE ${TOBASA_PROTOBUF_INCLUDE_DIRS})
   endif()

   if(TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF)
      target_compile_definitions( ${PROJECT_NAME} PRIVATE TOBASA_TEST_WSCHAT_USE_PROBUF )
   endif()
endif()

if(TOBASA_BUILD_IN_MEMORY_RESOURCES)
   target_compile_definitions( ${PROJECT_NAME} PRIVATE TOBASA_BUILD_IN_MEMORY_RESOURCES )
endif()

if(TOBASA_BUILD_IN_MEMORY_TZDB)
   target_compile_definitions( ${PROJECT_NAME} PRIVATE TOBASA_DATE_USE_IN_MEMORY_TZDB )
endif()

# -------------------------------------------------------
if(MSVC)
   target_link_libraries( ${PROJECT_NAME} PRIVATE ws2_32 mswsock )
   target_compile_options(${PROJECT_NAME} PRIVATE /bigobj /FS)
   target_link_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:/NODEFAULTLIB:LIBCMTD>)
endif()

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU")
   target_compile_options(${PROJECT_NAME} PRIVATE -Wno-narrowing )
endif()

if(CMAKE_CXX20_COMPILE_FEATURES)
   target_compile_features(${PROJECT_NAME} PUBLIC cxx_std_20)
else()
   target_compile_features(${PROJECT_NAME} PUBLIC cxx_std_17)
endif()

# IDE Support
# -------------------------------------------------------
# Show filtered headers in IDE
source_group(
   TREE ${PROJECT_SOURCE_DIR}/src
   PREFIX "Header Files"
   FILES ${APP_HEADERS_LIST}
         ${APP_HEADERS_RESOURCES_LIST}
         ${APP_LIS_HEADERS_LIST} 
         ${APP_LIS_RESOURCES_HEADERS_LIST}
         ${APP_DICOM_HEADERS_LIST}
         ${APP_DICOM_RESOURCES_HEADERS_LIST}
         ${APP_TEST_HEADERS_LIST}
         ${APP_TEST_WS_CHAT_PROTOBUF_HEADERS_LIST} )

# Show filtered sources in IDE
source_group(
   TREE ${PROJECT_SOURCE_DIR}/src
   PREFIX "Source Files"
   FILES ${APP_SOURCES_LIST}
         ${APP_LIS_SOURCES_LIST}
         ${APP_DICOM_SOURCES_LIST}
         ${APP_TEST_SOURCES_LIST}
         ${APP_TEST_WS_CHAT_PROTOBUF_SOURCES_LIST} )


include("${CMAKE_CURRENT_LIST_DIR}/cmake/output_rules.cmake")

include("${CMAKE_CURRENT_LIST_DIR}/cmake/install_rules.cmake")