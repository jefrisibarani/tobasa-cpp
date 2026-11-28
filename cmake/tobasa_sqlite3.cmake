# Convert SQLite version (3.54.1) to download filename format (3540100).
function(sqlite3_version_to_download_version VERSION OUTPUT)
   if(NOT VERSION MATCHES "^([0-9]+)\\.([0-9]+)\\.([0-9]+)$")
      message(FATAL_ERROR "Invalid SQLite version '${VERSION}'. Expected MAJOR.MINOR.PATCH")
   endif()
   set(_major "${CMAKE_MATCH_1}")
   set(_minor "${CMAKE_MATCH_2}")
   set(_patch "${CMAKE_MATCH_3}")
   math(EXPR _result "${_major} * 1000000 + ${_minor} * 10000 + ${_patch} * 100")
   set(${OUTPUT} "${_result}" PARENT_SCOPE)
endfunction()

# Convert SQLite version (3.54.1) to SQLITE_VERSION_NUMBER format (3054001).
function(sqlite3_version_to_version_number VERSION OUTPUT)
   if(NOT VERSION MATCHES "^([0-9]+)\\.([0-9]+)\\.([0-9]+)$")
      message(FATAL_ERROR "Invalid SQLite version '${VERSION}'. Expected MAJOR.MINOR.PATCH")
   endif()
   set(_major "${CMAKE_MATCH_1}")
   set(_minor "${CMAKE_MATCH_2}")
   set(_patch "${CMAKE_MATCH_3}")
   math(EXPR _result "${_major} * 1000000 + ${_minor} * 1000 + ${_patch}" )
   set(${OUTPUT} "${_result}" PARENT_SCOPE)
endfunction()


macro(tobasa_configure_sqlite3)
   set(TOBASA_SQLITE3_BUILT_FROM_SOURCE  FALSE)
   set(_TOBASA_SQLITE3_SYSTEM_FOUND      FALSE)
   set(TOBASA_BUILD_SQLITE3_MC           OFF)
   set(TOBASA_BUILD_SQLITE3_OFFICIAL     OFF)

   if(TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG)
      if(TOBASA_BUILD_WITH_VCPKG)
         find_package(SQLite3 ${TOBASA_SQLITE3_VERSION_MIN} QUIET)
         if(SQLite3_FOUND)
            find_package(unofficial-sqlite3 CONFIG)
            if(unofficial-sqlite3_FOUND)
               set(_TOBASA_SQLITE3_SYSTEM_FOUND TRUE)
            endif()
         endif()
      else()
         find_package(SQLite3 ${TOBASA_SQLITE3_VERSION_MIN})
         if(SQLite3_FOUND)
            set(_TOBASA_SQLITE3_SYSTEM_FOUND TRUE)
         endif()
      endif()
   endif()

   if(TOBASA_USE_PREBUILT_SQLITE3)
      message(STATUS "tobasa Using prebuilt SQLite3")
      set(TOBASA_USE_SQLITE3_MC          OFF)
      set(TOBASA_USE_SQLITE3_OFFICIAL    OFF)
      set(TOBASA_SQLITE3_LIBRARIES       optimized ${TOBASA_SQLITE3_DIR}/lib/sqlite3.lib debug ${TOBASA_SQLITE3_DIR}/debug/lib/sqlite3.lib )
      set(TOBASA_SQLITE3_INCLUDE_DIRS    ${TOBASA_SQLITE3_DIR}/include)
      set(TOBASA_SQLITE3_FOUND           TRUE)

   elseif(_TOBASA_SQLITE3_SYSTEM_FOUND)
      set(TOBASA_USE_SQLITE3_MC          OFF)
      set(TOBASA_USE_SQLITE3_OFFICIAL    OFF)
      if(TOBASA_BUILD_WITH_VCPKG)
         message(STATUS "tobasa Finding SQLite3 with find_package VCPKG")
         set(TOBASA_SQLITE3_LIBRARIES    "unofficial::sqlite3::sqlite3")
         set(TOBASA_SQLITE3_INCLUDE_DIRS "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/include")
         set(TOBASA_SQLITE3_FOUND        $unofficial-sqlite3_FOUND)
      else()
         message(STATUS "tobasa Finding SQLite3 with find_package")
         set(TOBASA_SQLITE3_INCLUDE_DIRS "${SQLite3_INCLUDE_DIRS}")
         set(TOBASA_SQLITE3_LIBRARIES    "${SQLite3_LIBRARIES}")
         set(TOBASA_SQLITE3_FOUND        TRUE)
      endif()

   else()
      if(TOBASA_USE_SQLITE3_MC)
         message(STATUS "tobasa SQLite3 ${TOBASA_SQLITE3_VERSION_MIN} or newer not found; building SQLite3MC ${TOBASA_SQLITE3MC_VERSION} from source")
         set(TOBASA_USE_SQLITE3_OFFICIAL  OFF)
      else()
         message(STATUS "tobasa SQLite3 ${TOBASA_SQLITE3_VERSION_MIN} or newer not found; building SQLite3 ${TOBASA_SQLITE3_VERSION} from source")
         set(TOBASA_USE_SQLITE3_OFFICIAL  ON)
      endif()

      set(TOBASA_SQLITE3_BUILT_FROM_SOURCE TRUE)

      # Build from source
      # ------------------------------------------------------------------------
      set_and_save_cmake_pic_state()

      if(TOBASA_BUILD_SHARED_LIB AND NOT TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
         set(_TOBASA_BUILD_SHARED_SQLITE3  ON)
      else()
         set(_TOBASA_BUILD_SHARED_SQLITE3  OFF)
      endif()

      if(TOBASA_USE_SQLITE3_MC)
         # Use SQLite3 MC
         set(TOBASA_BUILD_SQLITE3_MC       ON)
         set(TOBASA_BUILD_SQLITE3_OFFICIAL OFF)

         if(_TOBASA_BUILD_SHARED_SQLITE3)
            set(SQLITE3MC_STATIC    OFF CACHE BOOL "" FORCE)
            set(_SQLITE3_MC_LIB     "sqlite3mc")
         else()
            set(SQLITE3MC_STATIC    ON CACHE BOOL "" FORCE)
            set(_SQLITE3_MC_LIB     "sqlite3mc_static")
         endif()
         set(CODEC_TYPE             "SQLCIPHER" CACHE STRING "" FORCE)
         set(SQLITE3MC_BUILD_SHELL  OFF CACHE BOOL "" FORCE)
         set(SQLITE3MC_USE_MINIZ    OFF CACHE BOOL "" FORCE)
         # -----------------------------------------------------------

         check_deps_lib_source_archive("sqlite3mc" "${TOBASA_SQLITE3MC_VERSION}" _has_sqlite3mc_archive _sqlite3mc_archive)
         if(_has_sqlite3mc_archive)
            message(STATUS "tobasa Using SQLite3MC Archive ${_sqlite3mc_archive}")
            extract_deps_lib_source_archive("${_sqlite3mc_archive}" "${CMAKE_BINARY_DIR}/_deps/sqlite3mc-src" sqlite3mc_SOURCE_DIR)
            set(TOBASA_SQLITE3MC_SOURCE_DIR "${sqlite3mc_SOURCE_DIR}")
            set(sqlite3mc_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/sqlite3mc-build")
            include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/patches/apply_sqlite3mc_patch.cmake")
            add_subdirectory("${sqlite3mc_SOURCE_DIR}" "${sqlite3mc_BINARY_DIR}" EXCLUDE_FROM_ALL)
         else()
            message(STATUS "tobasa Fetching SQLite3MC ${TOBASA_SQLITE3MC_VERSION}")
            include(FetchContent)
            FetchContent_Declare(
               sqlite3mc
               URL           "https://github.com/utelle/SQLite3MultipleCiphers/archive/refs/tags/v${TOBASA_SQLITE3MC_VERSION}.tar.gz"
               DOWNLOAD_NAME "sqlite3mc-${TOBASA_SQLITE3MC_VERSION}.tar.gz"
               DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            )
            FetchContent_GetProperties(sqlite3mc)
            if(NOT sqlite3mc_POPULATED)
               FetchContent_Populate(sqlite3mc)
            endif()
            set(TOBASA_SQLITE3MC_SOURCE_DIR "${sqlite3mc_SOURCE_DIR}")
            # patch original CMakeLists.txt
            include("${TOBASA_FRAMEWORK_ROOTDIR}/cmake/patches/apply_sqlite3mc_patch.cmake")
            add_subdirectory("${sqlite3mc_SOURCE_DIR}" "${sqlite3mc_BINARY_DIR}" EXCLUDE_FROM_ALL)
         endif()

         if(TARGET sqlite3mc)
            set(_sqlite3mc_output_dir "${TOBASA_FRAMEWORK_BINARY_DIR}/bin/$<CONFIG>/sqlite3mc")
            set_target_properties(sqlite3mc PROPERTIES
               LIBRARY_OUTPUT_DIRECTORY "${_sqlite3mc_output_dir}"
               RUNTIME_OUTPUT_DIRECTORY "${_sqlite3mc_output_dir}")
         endif()

         set(TOBASA_SQLITE3_FOUND        TRUE)
         set(TOBASA_SQLITE3_LIBRARIES    "${_SQLITE3_MC_LIB}")
         set(TOBASA_SQLITE3_INCLUDE_DIRS "${sqlite3mc_SOURCE_DIR}/src")

      else()
         # Use official SQLite3
         set(TOBASA_BUILD_SQLITE3_MC         OFF)
         set(TOBASA_BUILD_SQLITE3_OFFICIAL   ON)

         set(_TOBASA_SQLITE3_CMAKE_SOURCE_DIR "${TOBASA_FRAMEWORK_ROOTDIR}/cmake/sqlite3")
         if(_TOBASA_BUILD_SHARED_SQLITE3)
            set(SQLITE3_BUILD_SHARED         ON CACHE BOOL "" FORCE)
            set(_SQLITE3_LIB                 "sqlite3")
         else()
            set(SQLITE3_BUILD_SHARED         OFF CACHE BOOL "" FORCE)
            set(_SQLITE3_LIB                 "sqlite3")
         endif()

         check_deps_lib_source_archive("sqlite3" "${TOBASA_SQLITE3_VERSION}" _has_sqlite3_archive _sqlite3_archive)
         if(_has_sqlite3_archive)
            message(STATUS "tobasa Using SQLite3 Archive ${_sqlite3_archive}")
            extract_deps_lib_source_archive("${_sqlite3_archive}" "${CMAKE_BINARY_DIR}/_deps/sqlite-src" TOBASA_SQLITE3_SOURCE_DIR)
            set(TOBASA_USE_BUNDLED_SQLITE3 ON)
         else()
            message(STATUS "tobasa Fetching SQLite3 ${TOBASA_SQLITE3_VERSION}")
            sqlite3_version_to_download_version("${TOBASA_SQLITE3_VERSION}" _sqlite3_download_version)
            include(FetchContent)
            FetchContent_Declare(
               sqlite3
               URL           "https://sqlite.org/2026/sqlite-amalgamation-${_sqlite3_download_version}.zip"
               URL_HASH      "SHA3_256=${TOBASA_SQLITE3_ARCHIVE_SHA3_256}"
               DOWNLOAD_NAME "sqlite-amalgamation-${_sqlite3_download_version}.zip"
               DOWNLOAD_DIR  "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}"
            )
            FetchContent_GetProperties(sqlite3)
            if(NOT sqlite3_POPULATED)
               FetchContent_Populate(sqlite3)
            endif()
            set(TOBASA_SQLITE3_SOURCE_DIR "${sqlite3_SOURCE_DIR}")
            set(TOBASA_USE_BUNDLED_SQLITE3 ON)
         endif()
         set(SQLite3_VERSION "${_sqlite3_version}")

         set(TOBASA_SQLITE3_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/sqlite3")
         add_subdirectory("${_TOBASA_SQLITE3_CMAKE_SOURCE_DIR}" "${TOBASA_SQLITE3_BINARY_DIR}" EXCLUDE_FROM_ALL)

         if(TARGET sqlite3)
            set(_sqlite3_output_dir "${TOBASA_FRAMEWORK_BINARY_DIR}/bin/$<CONFIG>/sqlite")
            set_target_properties(sqlite3 PROPERTIES
               LIBRARY_OUTPUT_DIRECTORY "${_sqlite3_output_dir}"
               RUNTIME_OUTPUT_DIRECTORY "${_sqlite3_output_dir}")
         endif()

         set(TOBASA_SQLITE3_FOUND        TRUE)
         set(TOBASA_SQLITE3_LIBRARIES    "${_SQLITE3_LIB}")
         set(TOBASA_SQLITE3_INCLUDE_DIRS "${TOBASA_SQLITE3_SOURCE_DIR}")
      endif()

      restore_cmake_pic_state()
   endif()

   message(STATUS "tobasa SQLite3 include dirs     : ${TOBASA_SQLITE3_INCLUDE_DIRS}")
   message(STATUS "tobasa SQLite3 libraries        : ${TOBASA_SQLITE3_LIBRARIES}")
   message(STATUS "tobasa SQLite3 version          : ${SQLite3_VERSION}")

   if(TOBASA_BUILD_SQLITE3_MC)
      tbrecord_configure_dependency("SQLITEMC" "${TOBASA_SQLITE3MC_VERSION}" "${TOBASA_SQLITE3MC_VERSION}" OFF "${TOBASA_BUILD_SQLITE3_MC}" OFF OFF)
   elseif(TOBASA_BUILD_SQLITE3_OFFICIAL)
      tbrecord_configure_dependency("SQLITE" "${TOBASA_SQLITE3_VERSION}" "${SQLite3_VERSION}" OFF ON OFF ON)
   else()
      tbrecord_configure_dependency("SQLITE" "${TOBASA_SQLITE3_VERSION}" "${SQLite3_VERSION}" "${_TOBASA_SQLITE3_SYSTEM_FOUND}" OFF "${TOBASA_USE_PREBUILT_SQLITE3}" OFF)
   endif()

endmacro()