cmake_minimum_required(VERSION 3.24)
cmake_policy(SET CMP0091 NEW)
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   cmake_policy(SET CMP0079 NEW)
endif()

# The project
project(tobasaweb VERSION 1.0 LANGUAGES CXX)

if(NOT DEFINED TOBASA_EXTERNAL_DEPS_DIR)
   set(TOBASA_EXTERNAL_DEPS_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../ext")
endif()

option(TOBASA_FIND_DEPS "Use `find_package()` for including Tobasa Web dependencies." OFF)

# Use bundled nlohmann and jwt-cpp package
set(JWTCPP_INCLUDE_DIR   ${TOBASA_EXTERNAL_DEPS_DIR}/jwt-cpp/include)
message(STATUS "tobasaweb jwt-cpp include dir   : ${JWTCPP_INCLUDE_DIR}")

# The library
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   set(TOBASA_MODULE_TARGET tobasa_monolithic)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PRIVATE TBS_WEB_SHARED)
elseif(TOBASA_BUILD_SHARED_LIB)
   set(TOBASA_MODULE_TARGET tobasaweb)
   add_library(tobasaweb SHARED)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PRIVATE TBS_WEB_SHARED)
else()
   set(TOBASA_MODULE_TARGET tobasaweb)
   add_library(tobasaweb STATIC)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PUBLIC TBS_WEB_STATIC)
endif()

include(${PROJECT_SOURCE_DIR}/cmake/sources.cmake)

target_sources(${TOBASA_MODULE_TARGET}
   PRIVATE ${MY_SOURCES_LIST}
   PRIVATE ${MY_HEADERS_LIST} )

if(NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   target_link_libraries(${TOBASA_MODULE_TARGET}
      PUBLIC "$<BUILD_INTERFACE:tobasa>"
      PUBLIC "$<BUILD_INTERFACE:tobasasql>"
      PUBLIC "$<BUILD_INTERFACE:tobasahttp>"
      PUBLIC "$<INSTALL_INTERFACE:Tobasa::tobasa>"
      PUBLIC "$<INSTALL_INTERFACE:Tobasa::tobasasql>"
      PUBLIC "$<INSTALL_INTERFACE:Tobasa::tobasahttp>")
endif()

target_include_directories(${TOBASA_MODULE_TARGET}
   PUBLIC "$<BUILD_INTERFACE:${JWTCPP_INCLUDE_DIR}>"
   PUBLIC "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>"
   PUBLIC "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/src>"
   PUBLIC "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")

target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC
   "$<INSTALL_INTERFACE:TobasaDeps::jwt_cpp>"
   "$<INSTALL_INTERFACE:TobasaDeps::nlohmann>")


if(CMAKE_CXX20_COMPILE_FEATURES)
   message(STATUS "${PROJECT_NAME} use cxx_std_20")
   target_compile_features(${TOBASA_MODULE_TARGET} PUBLIC cxx_std_20)
else()
   message(STATUS "${PROJECT_NAME} use cxx_std_17")
   target_compile_features(${TOBASA_MODULE_TARGET} PUBLIC cxx_std_17)
endif()

if(MSVC)
   target_compile_options(${TOBASA_MODULE_TARGET} PRIVATE /bigobj /FS )
endif()

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU")
   target_compile_options(${TOBASA_MODULE_TARGET} PRIVATE -fpic -Wall)
endif()

# Show filtered headers in IDE
source_group(
   TREE ${PROJECT_SOURCE_DIR}/include
   PREFIX "Header Files"
   FILES ${MY_HEADERS_LIST} )

# Show filtered sources in IDE
source_group(
   TREE ${PROJECT_SOURCE_DIR}/src
   PREFIX "Source Files"
   FILES ${MY_SOURCES_LIST} )


if(TOBASA_BUILD_TESTS)
   add_subdirectory(tests)
endif()