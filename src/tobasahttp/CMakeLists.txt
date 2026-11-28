cmake_minimum_required(VERSION 3.24)
cmake_policy(SET CMP0091 NEW)
if(POLICY CMP0169)
   cmake_policy(SET CMP0169 OLD)
endif()
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   cmake_policy(SET CMP0079 NEW)
endif()

# The project
project(tobasahttp VERSION 1.0 LANGUAGES CXX)

option(TOBASA_HTTP_USE_HTTP2            "Enable HTTP/2 support" ON)
option(TOBASA_HTTP_USE_PREBUILT_NGHTTP2 "Use prebuilt nghttp2"  OFF)

# Use bundled asio, nlohmann and jwt-cpp package
set(ASIO_INCLUDE_DIR     ${TOBASA_EXTERNAL_DEPS_DIR}/asio/include)
message(STATUS "tobasahttp Asio include dir     : ${ASIO_INCLUDE_DIR}")


# Use the central OpenSSL provider so source-built and prebuilt installations share one configuration.
if(TOBASA_OPENSSL_FOUND)
   message(STATUS "tobasahttp OpenSSL include dir  : ${TOBASA_OPENSSL_INCLUDE_DIRS}")
   message(STATUS "tobasahttp OpenSSL libraries    : ${TOBASA_OPENSSL_LIBRARIES}")
else()
   include(${TOBASA_FRAMEWORK_ROOTDIR}/cmake/tobasa_openssl.cmake)
   tobasa_configure_openssl()
endif()


if(TOBASA_ZLIB_FOUND) # only for windows build
   message(STATUS "tobasahttp uses tobasa's zlib   : ${TOBASA_ZLIB_LIBRARIES}")
else()
   include(${TOBASA_FRAMEWORK_ROOTDIR}/cmake/tobasa_zlib.cmake)
   tobasa_configure_zlib()
endif()


if(TOBASA_HTTP_USE_HTTP2)
   include(cmake/tobasa_nghttp2.cmake)
   tobasa_configure_nghttp2()
endif()


## no more dependecies dir settings here
# The library
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   set(TOBASA_MODULE_TARGET tobasa_monolithic)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PRIVATE TBS_HTTP_SHARED)
elseif(TOBASA_BUILD_SHARED_LIB)
   set(TOBASA_MODULE_TARGET ${PROJECT_NAME})
   add_library(${PROJECT_NAME} SHARED)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PRIVATE TBS_HTTP_SHARED)
else()
   set(TOBASA_MODULE_TARGET ${PROJECT_NAME})
   add_library(${PROJECT_NAME} STATIC)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PUBLIC TBS_HTTP_STATIC)
endif()

include(${PROJECT_SOURCE_DIR}/cmake/sources.cmake)

target_sources(${TOBASA_MODULE_TARGET}
   PRIVATE ${MY_SOURCES_LIST}
   PRIVATE ${MY_HEADERS_LIST} )

if(NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC
      "$<BUILD_INTERFACE:tobasa>"
      "$<INSTALL_INTERFACE:Tobasa::tobasa>")
endif()

if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   target_link_libraries(${TOBASA_MODULE_TARGET}
      PRIVATE "$<BUILD_INTERFACE:${TOBASA_OPENSSL_LIBRARIES}>"
      PUBLIC "$<INSTALL_INTERFACE:TobasaDeps::openssl>")
   if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND
      TOBASA_OPENSSL_SSL_LIBRARY MATCHES "\\.a$")
      target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC
         "$<BUILD_INTERFACE:$<LINK_GROUP:RESCAN,${TOBASA_OPENSSL_SSL_LIBRARY},${TOBASA_OPENSSL_CRYPTO_LIBRARY},${CMAKE_DL_LIBS}>>")
   else()
      target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC
         "$<BUILD_INTERFACE:${TOBASA_OPENSSL_LIBRARIES}>")
   endif()
else()
   target_link_libraries(${TOBASA_MODULE_TARGET}
      PUBLIC "$<BUILD_INTERFACE:${TOBASA_OPENSSL_LIBRARIES}>"
      PUBLIC "$<INSTALL_INTERFACE:TobasaDeps::openssl>")
endif()

target_link_libraries(${TOBASA_MODULE_TARGET}
   PRIVATE "$<BUILD_INTERFACE:${TOBASA_ZLIB_LIBRARIES}>"
   PRIVATE "$<INSTALL_INTERFACE:TobasaDeps::zlib>")

if(DEFINED TOBASA_OPENSSL_TARGET AND TARGET ${TOBASA_OPENSSL_TARGET})
   add_dependencies(${TOBASA_MODULE_TARGET} ${TOBASA_OPENSSL_TARGET})
endif()

if(MSVC)
   target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC crypt32.lib)
endif()

if(TOBASA_HTTP_USE_HTTP2)
   target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC
      "$<BUILD_INTERFACE:${TOBASA_NGHTTP2_LIBRARIES}>"
      "$<INSTALL_INTERFACE:TobasaDeps::nghttp2>")
   target_include_directories(${TOBASA_MODULE_TARGET} PUBLIC
      "$<BUILD_INTERFACE:${TOBASA_NGHTTP2_INCLUDE_DIRS}>")
endif()

target_include_directories(${TOBASA_MODULE_TARGET}
   PUBLIC "$<BUILD_INTERFACE:${TOBASA_ZLIB_INCLUDE_DIRS}>"
   PUBLIC "$<BUILD_INTERFACE:${TOBASA_OPENSSL_INCLUDE_DIRS}>"
   PUBLIC "$<BUILD_INTERFACE:${ASIO_INCLUDE_DIR}>"
   PUBLIC "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>"
   PUBLIC "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/src>"
   PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/../tobasa/include>"
   PUBLIC "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")

target_link_libraries(${TOBASA_MODULE_TARGET} PUBLIC
   "$<INSTALL_INTERFACE:TobasaDeps::asio>")

target_compile_definitions(${TOBASA_MODULE_TARGET}
   PUBLIC ASIO_STANDALONE
   PUBLIC ASIO_USE_TS_EXECUTOR_AS_DEFAULT )

if (TOBASA_HTTP_USE_HTTP2)
   target_compile_definitions(${TOBASA_MODULE_TARGET}
      PUBLIC TOBASA_HTTP_USE_HTTP2
      PUBLIC TOBASA_HTTP2_WRITE_RESPONSE_NO_COPY_DATA
      PUBLIC NGHTTP2_NO_SSIZE_T)
endif()

if (MSVC)
   target_compile_definitions(${TOBASA_MODULE_TARGET} PUBLIC _WIN32_WINNT=0x0601 _SILENCE_CXX17_ALLOCATOR_VOID_DEPRECATION_WARNING NOMINMAX)
endif()

if("cxx_std_20" IN_LIST CMAKE_CXX_COMPILE_FEATURES)
   message(STATUS "${PROJECT_NAME} C++20 compile features are supported")
   target_compile_features(${TOBASA_MODULE_TARGET} PUBLIC cxx_std_20)
else()
   message(STATUS "${PROJECT_NAME} C++17 compile features are supported")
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
   PREFIX "Header Files tobasahttp"
   FILES ${MY_HEADERS_LIST} )

# Show filtered sources in IDE
source_group(
   TREE ${PROJECT_SOURCE_DIR}/src
   PREFIX "Source Files"
   FILES ${MY_SOURCES_LIST} )

   
if(TOBASA_BUILD_TESTS)
   add_subdirectory(tests)
endif()