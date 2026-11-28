# -------------------------------------------------------
# Tobasa install rules
# -------------------------------------------------------
# On macOS and Unix, shared libraries use a relative runtime path to find
# other packaged libraries beside themselves after installation.
if(APPLE)
   set(_TOBASA_INSTALL_RPATH "@loader_path")
elseif(UNIX)
   set(_TOBASA_INSTALL_RPATH "$ORIGIN")
endif()

function(_tobasa_set_install_rpath target)
   if(NOT DEFINED _TOBASA_INSTALL_RPATH OR NOT TARGET "${target}")
      return()
   endif()

   get_target_property(_target_type "${target}" TYPE)
   if(_target_type MATCHES "^(SHARED_LIBRARY|MODULE_LIBRARY)$")
      # Seed an RPATH so CMake can rewrite it when installing leaf libraries.
      set_target_properties("${target}" PROPERTIES
         BUILD_RPATH "${_TOBASA_INSTALL_RPATH}"
         INSTALL_RPATH "${_TOBASA_INSTALL_RPATH}"
         INSTALL_RPATH_USE_LINK_PATH OFF)
   endif()
endfunction()

# Install the public Tobasa library targets in the SDK component and export
# them for use by downstream CMake projects.
set(TOBASA_INSTALL_TARGETS tobasa tobasasql tobasahttp tobasaweb)
if(TOBASA_BUILD_DICOM_ENGINE)
   list(APPEND TOBASA_INSTALL_TARGETS tobasadicom)
endif()
if(TOBASA_BUILD_LIS_ENGINE)
   list(APPEND TOBASA_INSTALL_TARGETS tobasalis)
endif()
if(TOBASA_BUILD_MONOLITHIC_SHARED_LIB)
   list(APPEND TOBASA_INSTALL_TARGETS tobasa_monolithic)
endif()
foreach(_target IN LISTS TOBASA_INSTALL_TARGETS)
   _tobasa_set_install_rpath("${_target}")
endforeach()

install(TARGETS ${TOBASA_INSTALL_TARGETS}
   EXPORT TobasaTargets
   ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaSDK
   LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaSDK
   RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} COMPONENT TobasaSDK)

set_property(GLOBAL PROPERTY "TOBASA_INSTALL_TARGET_LIST" "${TOBASA_INSTALL_TARGETS}")

# Install the bundled timezone library as a dependency, separate from the SDK
# targets.
if(TARGET timezone)
   _tobasa_set_install_rpath(timezone)
   install(TARGETS timezone
      EXPORT TobasaTargets
      ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaDependencies
      LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaDependencies
      RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} COMPONENT TobasaDependencies)
endif()

# On Windows shared builds, collect DLLs required by the installed Tobasa
# libraries. API-set DLLs and DLLs in standard system directories are excluded.
if(TOBASA_INSTALL_RUNTIME_DEPENDENCIES AND WIN32 AND TOBASA_BUILD_SHARED_LIB)
   set(TOBASA_RUNTIME_INSTALL_FILES "")
   foreach(_target IN LISTS TOBASA_INSTALL_TARGETS)
      if(TARGET ${_target})
         get_target_property(_target_type ${_target} TYPE)
         if(_target_type STREQUAL "SHARED_LIBRARY" OR _target_type STREQUAL "MODULE_LIBRARY")
            list(APPEND TOBASA_RUNTIME_INSTALL_FILES "$<TARGET_FILE:${_target}>")
         endif()
      endif()
   endforeach()

   if(TOBASA_RUNTIME_INSTALL_FILES)
      install(CODE [[
         set(_runtime_bindir "${CMAKE_INSTALL_PREFIX}/${CMAKE_INSTALL_BINDIR}")
         foreach(_runtime_target IN LISTS TOBASA_RUNTIME_INSTALL_FILES)
            if(POLICY CMP0207)
               cmake_policy(SET CMP0207 NEW)
            endif()

            file(GET_RUNTIME_DEPENDENCIES
               EXECUTABLES "${_runtime_target}"
               DIRECTORIES "${_runtime_bindir}"
               RESOLVED_DEPENDENCIES_VAR _resolved_dependencies
               UNRESOLVED_DEPENDENCIES_VAR _unresolved_dependencies
               CONFLICTING_DEPENDENCIES_PREFIX _conflicting_dependencies
               PRE_EXCLUDE_REGEXES
                  "^api-ms-win-.*"
                  "^ext-ms-.*"
               POST_EXCLUDE_REGEXES
                  ".*[Ww]indows[/\\][Ss]ystem32[/\\].*"
                  ".*[Ww]indows[/\\][Ss]ysWOW64[/\\].*")

            foreach(_runtime_dependency IN LISTS _resolved_dependencies)
               execute_process(
                  COMMAND "${CMAKE_COMMAND}" -E copy_if_different
                     "${_runtime_dependency}"
                     "${_runtime_bindir}"
                  RESULT_VARIABLE _copy_result)
               if(NOT _copy_result EQUAL 0)
                  message(FATAL_ERROR "Failed to install runtime dependency: ${_runtime_dependency}")
               endif()
            endforeach()

            if(_unresolved_dependencies)
               message(WARNING
                  "Unresolved runtime dependencies for ${_runtime_target}: ${_unresolved_dependencies}")
            endif()
         endforeach()
      ]] COMPONENT TobasaDependencies)
   endif()
endif()

# Package dependency libraries and headers when requested. Only non-imported
# build targets are installed here; imported targets remain external packages.
if(TOBASA_INSTALL_DEPENDENCIES)
   function(_tobasa_is_build_dependency_target target output_var)
      set(_is_build_target FALSE)
      if(TARGET "${target}")
         get_target_property(_alias "${target}" ALIASED_TARGET)
         if(_alias)
            set(target "${_alias}")
         endif()
         get_target_property(_is_imported "${target}" IMPORTED)
         if(NOT _is_imported)
            set(_is_build_target TRUE)
         endif()
      endif()
      set(${output_var} "${_is_build_target}" PARENT_SCOPE)
   endfunction()

   set(_tobasa_dependency_targets
      ${TOBASA_ZLIB_LIBRARIES}
      ${TOBASA_PNG_LIBRARIES}
      ${TOBASA_PROTOBUF_LIBRARIES}
      ${TOBASA_SQLITE3_LIBRARIES}
      ${TOBASA_NGHTTP2_LIBRARIES}
      ${TOBASA_LIBXLSXWRITER_LIBRARIES}
      ZLIB::ZLIBSTATIC png_static
      protobuf::libprotobuf libprotobuf
      sqlite3mc_static sqlite3mc_shared
      nghttp2_static
      xlsxwriter)

   if(TOBASA_BUILD_DICOM_ENGINE OR TOBASA_BUILD_LIS_ENGINE)
      list(APPEND _tobasa_dependency_targets
         ${TOBASA_MINIZIP_LIBRARIES}
         MINIZIP::minizipstatic MINIZIP::minizip minizip libminizipstatic)
   endif()

   if(TOBASA_BUILD_DICOM_ENGINE)
      list(APPEND _tobasa_dependency_targets
         ${TOBASA_LIBICONV_LIBRARIES}
         ${TOBASA_LIBLZMA_LIBRARIES}
         ${TOBASA_JPEG_TURBO_LIBRARIES}
         ${TOBASA_OPENJPEG_LIBRARIES}
         ${TOBASA_LIBTIFF_LIBRARIES}
         ${TOBASA_LIBXML2_LIBRARIES}
         ${TOBASA_DCMTK_LIBRARIES}
         LibXml2::LibXml2
         tobasa_libiconv liblzma openjp2 tiff TIFF::tiff TIFF::TIFF
         ofstd oflog oficonv dcmdata dcmimage dcmjpeg dcmjpls dcmnet dcmimgle dcmtls
         tbs_pdfdoc hpdf)
   endif()

   list(APPEND _tobasa_dependency_targets fmt::fmt)

   if(TOBASA_SQL_USE_MYSQL)
      if(TOBASA_SQL_USE_MARIADB_DLL)
         list(APPEND _tobasa_dependency_targets libmariadb)
      else()
         list(APPEND _tobasa_dependency_targets mariadbclient)
      endif()
   endif()

   set(_tobasa_installable_dependency_targets)

   foreach(_target IN LISTS _tobasa_dependency_targets)
      if(TARGET "${_target}")
         get_target_property(_aliased_target "${_target}" ALIASED_TARGET)
         if(_aliased_target)
            set(_target "${_aliased_target}")
         endif()
         get_target_property(_target_imported "${_target}" IMPORTED)
         get_target_property(_target_type "${_target}" TYPE)
         if(NOT _target_imported AND
            _target_type MATCHES "^(STATIC|SHARED|MODULE)_LIBRARY$")
            list(APPEND _tobasa_installable_dependency_targets "${_target}")
         endif()
      endif()
   endforeach()
   list(REMOVE_DUPLICATES _tobasa_installable_dependency_targets)
   foreach(_target IN LISTS _tobasa_installable_dependency_targets)
      _tobasa_set_install_rpath("${_target}")
   endforeach()

   if(_tobasa_installable_dependency_targets)
      list(REMOVE_ITEM _tobasa_installable_dependency_targets fmt)
   endif()

   if(TARGET fmt)
      get_target_property(_fmt_imported fmt IMPORTED)
      if(NOT _fmt_imported)
         get_target_property(_fmt_source_dir fmt SOURCE_DIR)
         get_target_property(_fmt_public_headers fmt PUBLIC_HEADER)
         set(_fmt_install_public_headers)
         foreach(_fmt_header IN LISTS _fmt_public_headers)
            if(NOT IS_ABSOLUTE "${_fmt_header}")
               set(_fmt_header "${_fmt_source_dir}/${_fmt_header}")
            endif()
            list(APPEND _fmt_install_public_headers "${_fmt_header}")
         endforeach()
         set_property(TARGET fmt PROPERTY PUBLIC_HEADER
            "${_fmt_install_public_headers}")

         install(TARGETS fmt
            ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaDependencies
            LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaDependencies
            RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} COMPONENT TobasaDependencies
            PUBLIC_HEADER DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/fmt COMPONENT TobasaDependencies)
      endif()
   endif()

   if(_tobasa_installable_dependency_targets)
      install(TARGETS ${_tobasa_installable_dependency_targets}
         ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaDependencies
         LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT TobasaDependencies
         RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} COMPONENT TobasaDependencies)
   endif()

   # Some dependencies need generated or prebuilt headers that are not
   # attached to installable CMake targets.
   if(TARGET jpeg-static AND TARGET tobasa_libjpeg_turbo_external)
      get_target_property(_jpeg_turbo_include_dirs jpeg-static INTERFACE_INCLUDE_DIRECTORIES)
      list(GET _jpeg_turbo_include_dirs 0 _jpeg_turbo_source_dir)
      list(GET _jpeg_turbo_include_dirs 1 _jpeg_turbo_binary_dir)
      install(FILES "$<TARGET_FILE:jpeg-static>"
         DESTINATION ${CMAKE_INSTALL_LIBDIR}
         COMPONENT TobasaDependencies)
      install(FILES
         "${_jpeg_turbo_source_dir}/jpeglib.h"
         "${_jpeg_turbo_source_dir}/jmorecfg.h"
         "${_jpeg_turbo_source_dir}/jerror.h"
         "${_jpeg_turbo_binary_dir}/jconfig.h"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
   endif()

   if(TOBASA_ODBC_BUILT_FROM_SOURCE)
      install(DIRECTORY "${TOBASA_ODBC_INSTALL_DIR}/include/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
      install(DIRECTORY "${TOBASA_ODBC_INSTALL_DIR}/lib/"
         DESTINATION ${CMAKE_INSTALL_LIBDIR}
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "libodbc*")
   endif()

   if(TOBASA_ZLIB_BUILT_FROM_SOURCE)
      install(FILES
         "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}/zlib.h"
         "${TOBASA_ZLIB_INCLUDE_OUTPUT_DIR}/zconf.h"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
      if(TOBASA_ZLIB_SOURCE_DIR)
         install(DIRECTORY "${TOBASA_ZLIB_SOURCE_DIR}/contrib/minizip/"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/minizip
            COMPONENT TobasaDependencies
            FILES_MATCHING PATTERN "*.h")
      endif()
   endif()

   if(EXISTS "${CMAKE_BINARY_DIR}/include/png.h" AND
      EXISTS "${CMAKE_BINARY_DIR}/include/pngconf.h" AND
      EXISTS "${CMAKE_BINARY_DIR}/include/pnglibconf.h")
      install(FILES
         "${CMAKE_BINARY_DIR}/include/png.h"
         "${CMAKE_BINARY_DIR}/include/pngconf.h"
         "${CMAKE_BINARY_DIR}/include/pnglibconf.h"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
   endif()

   if(TARGET tobasa_libiconv AND
      EXISTS "${CMAKE_BINARY_DIR}/_deps/libiconv/include/iconv.h")
      install(FILES "${CMAKE_BINARY_DIR}/_deps/libiconv/include/iconv.h"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
   endif()

   foreach(_liblzma_include_dir IN ITEMS
      "${TOBASA_EXTERNAL_DEPS_DIR}/liblzma/src/liblzma/api"
      "${CMAKE_BINARY_DIR}/_deps/liblzma-src/src/liblzma/api")
      _tobasa_is_build_dependency_target(liblzma _liblzma_is_build_target)
      if(_liblzma_is_build_target AND EXISTS "${_liblzma_include_dir}/lzma.h")
         install(FILES "${_liblzma_include_dir}/lzma.h"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
            COMPONENT TobasaDependencies)
         install(DIRECTORY "${_liblzma_include_dir}/lzma"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
            COMPONENT TobasaDependencies
            FILES_MATCHING PATTERN "*.h")
         break()
      endif()
   endforeach()

   foreach(_openjpeg_source_dir IN ITEMS
      "${TOBASA_EXTERNAL_DEPS_DIR}/openjpeg/src/lib/openjp2"
      "${CMAKE_BINARY_DIR}/_deps/openjpeg-src/src/lib/openjp2")
      _tobasa_is_build_dependency_target(openjp2 _openjpeg_is_build_target)
      if(_openjpeg_is_build_target AND EXISTS "${_openjpeg_source_dir}/openjpeg.h")
         set(_openjpeg_binary_dir "${CMAKE_BINARY_DIR}/_exts/openjpeg/src/lib/openjp2")
         if(EXISTS "${CMAKE_BINARY_DIR}/_deps/openjpeg-build/src/lib/openjp2/opj_config.h")
            set(_openjpeg_binary_dir "${CMAKE_BINARY_DIR}/_deps/openjpeg-build/src/lib/openjp2")
         endif()
         install(FILES
            "${_openjpeg_source_dir}/openjpeg.h"
            "${_openjpeg_binary_dir}/opj_config.h"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
            COMPONENT TobasaDependencies)
         break()
      endif()
   endforeach()

   foreach(_tiff_source_dir IN ITEMS
      "${TOBASA_EXTERNAL_DEPS_DIR}/libtiff/libtiff"
      "${CMAKE_BINARY_DIR}/_deps/libtiff-src/libtiff")
      _tobasa_is_build_dependency_target(tiff _tiff_is_build_target)
      if(_tiff_is_build_target AND EXISTS "${_tiff_source_dir}/tiff.h")
         set(_tiff_binary_dir "${CMAKE_BINARY_DIR}/_exts/libtiff/libtiff")
         if(EXISTS "${CMAKE_BINARY_DIR}/_deps/libtiff-build/libtiff/tiffconf.h")
            set(_tiff_binary_dir "${CMAKE_BINARY_DIR}/_deps/libtiff-build/libtiff")
         endif()
         install(FILES
            "${_tiff_source_dir}/tiff.h"
            "${_tiff_source_dir}/tiffio.h"
            "${_tiff_source_dir}/tiffvers.h"
            "${_tiff_binary_dir}/tiffconf.h"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
            COMPONENT TobasaDependencies)
         break()
      endif()
   endforeach()

   foreach(_libxml_source_dir IN ITEMS
      "${TOBASA_EXTERNAL_DEPS_DIR}/libxml2"
      "${CMAKE_BINARY_DIR}/_deps/libxml2-src")
      _tobasa_is_build_dependency_target(LibXml2::LibXml2 _libxml_is_build_target)
      if(_libxml_is_build_target AND
         EXISTS "${_libxml_source_dir}/include/libxml")
         set(_libxml_binary_dir "${CMAKE_BINARY_DIR}/_exts/libxml2")
         if(EXISTS "${CMAKE_BINARY_DIR}/_deps/libxml2-build/libxml/xmlversion.h")
            set(_libxml_binary_dir "${CMAKE_BINARY_DIR}/_deps/libxml2-build")
         endif()
         install(DIRECTORY "${_libxml_source_dir}/include/libxml/"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/libxml
            COMPONENT TobasaDependencies
            FILES_MATCHING PATTERN "*.h")
         install(FILES "${_libxml_binary_dir}/libxml/xmlversion.h"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/libxml
            COMPONENT TobasaDependencies)
         break()
      endif()
   endforeach()

   foreach(_protobuf_source_root IN ITEMS
      "${TOBASA_EXTERNAL_DEPS_DIR}/protobuf"
      "${CMAKE_BINARY_DIR}/_deps/protobuf-src")
      _tobasa_is_build_dependency_target(protobuf::libprotobuf _protobuf_is_build_target)
      if(_protobuf_is_build_target AND
         EXISTS "${_protobuf_source_root}/src/google/protobuf")
         install(DIRECTORY "${_protobuf_source_root}/src/google/protobuf/"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/google/protobuf
            COMPONENT TobasaDependencies
            FILES_MATCHING
            PATTERN "*.h"
            PATTERN "*.inc")
         break()
      endif()
   endforeach()

   if(TOBASA_SQLITE3MC_SOURCE_DIR)
      install(FILES
         "${TOBASA_SQLITE3_INCLUDE_DIRS}/sqlite3.h"
         "${TOBASA_SQLITE3_INCLUDE_DIRS}/sqlite3ext.h"
         "${TOBASA_SQLITE3_INCLUDE_DIRS}/sqlite3mc.h"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
   elseif(TOBASA_BUILD_SQLITE3_OFFICIAL)
      install(FILES
         "${TOBASA_SQLITE3_INCLUDE_DIRS}/sqlite3.h"
         "${TOBASA_SQLITE3_INCLUDE_DIRS}/sqlite3ext.h"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
   endif()

   if(TOBASA_OPENSSL_PREBUILT_BY_SCRIPT AND TOBASA_OPENSSL_DIR)
      install(DIRECTORY "${TOBASA_OPENSSL_DIR}/include/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
      if(WIN32)
         install(DIRECTORY "${TOBASA_OPENSSL_DIR}/lib/"
            DESTINATION ${CMAKE_INSTALL_LIBDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Release RelWithDebInfo MinSizeRel
            FILES_MATCHING
            PATTERN "*.lib")
         install(DIRECTORY "${TOBASA_OPENSSL_DIR}/debug/lib/"
            DESTINATION ${CMAKE_INSTALL_LIBDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Debug
            FILES_MATCHING
            PATTERN "*.lib")
         install(DIRECTORY "${TOBASA_OPENSSL_DIR}/bin/"
            DESTINATION ${CMAKE_INSTALL_BINDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Release RelWithDebInfo MinSizeRel
            FILES_MATCHING PATTERN "*.dll")
         install(DIRECTORY "${TOBASA_OPENSSL_DIR}/debug/bin/"
            DESTINATION ${CMAKE_INSTALL_BINDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Debug
            FILES_MATCHING PATTERN "*.dll")
      else()
         install(DIRECTORY "${TOBASA_OPENSSL_DIR}/lib/"
            DESTINATION ${CMAKE_INSTALL_LIBDIR}
            COMPONENT TobasaDependencies
            FILES_MATCHING
            PATTERN "*.a"
            PATTERN "*.so*"
            PATTERN "*.dylib")
      endif()
   endif()

   if(TOBASA_LIBPQ_PREBUILT_BY_SCRIPT AND TOBASA_LIBPQ_DIR)
      install(DIRECTORY "${TOBASA_LIBPQ_DIR}/include/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies)
      if(WIN32)
         install(DIRECTORY "${TOBASA_LIBPQ_DIR}/lib/"
            DESTINATION ${CMAKE_INSTALL_LIBDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Release RelWithDebInfo MinSizeRel
            FILES_MATCHING
            PATTERN "*.lib")
         install(DIRECTORY "${TOBASA_LIBPQ_DIR}/debug/lib/"
            DESTINATION ${CMAKE_INSTALL_LIBDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Debug
            FILES_MATCHING
            PATTERN "*.lib")
         install(DIRECTORY "${TOBASA_LIBPQ_DIR}/bin/"
            DESTINATION ${CMAKE_INSTALL_BINDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Release RelWithDebInfo MinSizeRel
            FILES_MATCHING PATTERN "*.dll")
         install(DIRECTORY "${TOBASA_LIBPQ_DIR}/debug/bin/"
            DESTINATION ${CMAKE_INSTALL_BINDIR}
            COMPONENT TobasaDependencies
            CONFIGURATIONS Debug
            FILES_MATCHING PATTERN "*.dll")
      else()
         install(DIRECTORY "${TOBASA_LIBPQ_DIR}/lib/"
            DESTINATION ${CMAKE_INSTALL_LIBDIR}
            COMPONENT TobasaDependencies
            FILES_MATCHING
            PATTERN "*.a"
            PATTERN "*.so*"
            PATTERN "*.dylib")

         if(UNIX AND NOT APPLE AND
            EXISTS "${TOBASA_LIBPQ_DIR}/lib/libpq.so.5.17")
            if(CMAKE_READELF)
               set(_tobasa_readelf "${CMAKE_READELF}")
            else()
               find_program(_tobasa_readelf NAMES readelf llvm-readelf)
            endif()
            if(NOT _tobasa_readelf)
               message(FATAL_ERROR
                  "readelf is required to make the installed libpq RPATH relocatable")
            endif()

            execute_process(
               COMMAND "${_tobasa_readelf}" -d "${TOBASA_LIBPQ_DIR}/lib/libpq.so.5.17"
               RESULT_VARIABLE _tobasa_readelf_result
               OUTPUT_VARIABLE _tobasa_libpq_dynamic_info
               ERROR_VARIABLE  _tobasa_readelf_error)
            if(NOT _tobasa_readelf_result EQUAL 0)
               message(FATAL_ERROR "Failed to inspect libpq RPATH: ${_tobasa_readelf_error}")
            endif()

            string(REPLACE "\n" ";" _tobasa_libpq_dynamic_lines "${_tobasa_libpq_dynamic_info}")
            set(_tobasa_libpq_old_rpath "")
            foreach(_line IN LISTS _tobasa_libpq_dynamic_lines)
               if(_line MATCHES "\\((RUNPATH|RPATH)\\).*\\[([^]]*)\\]")
                  set(_tobasa_libpq_old_rpath "${CMAKE_MATCH_2}")
                  break()
               endif()
            endforeach()

            if(_tobasa_libpq_old_rpath)
               set(_tobasa_libpq_install_code [=[
file(RPATH_CHANGE
   FILE "$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/@CMAKE_INSTALL_LIBDIR@/libpq.so.5.17"
   OLD_RPATH "@_tobasa_libpq_old_rpath@"
   NEW_RPATH "$ORIGIN")
]=])
               string(CONFIGURE "${_tobasa_libpq_install_code}" _tobasa_libpq_install_code @ONLY)
               install(CODE "${_tobasa_libpq_install_code}" COMPONENT TobasaDependencies)
            elseif(TOBASA_LIBPQ_BUILT_WITH_SSL AND
               TOBASA_OPENSSL_PREBUILT_BY_SCRIPT)
               message(FATAL_ERROR "libpq uses the source-built OpenSSL but has no RPATH to rewrite")
            endif()
         endif()
      endif()
   endif()

   _tobasa_is_build_dependency_target(mariadbclient _mariadb_static_is_build_target)
   _tobasa_is_build_dependency_target(libmariadb _mariadb_shared_is_build_target)
   if((_mariadb_static_is_build_target OR _mariadb_shared_is_build_target) AND
      EXISTS "${CMAKE_BINARY_DIR}/include/mysql")
      install(DIRECTORY "${CMAKE_BINARY_DIR}/include/mysql/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/mysql
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "*.h")
   endif()

   _tobasa_is_build_dependency_target(nghttp2_static _nghttp2_is_build_target)
   if(_nghttp2_is_build_target)
      foreach(_nghttp2_source_root IN ITEMS
         "${TOBASA_EXTERNAL_DEPS_DIR}/nghttp2"
         "${CMAKE_BINARY_DIR}/_deps/nghttp2-src")
         if(EXISTS "${_nghttp2_source_root}/lib/includes/nghttp2/nghttp2.h")
            install(DIRECTORY "${_nghttp2_source_root}/lib/includes/nghttp2/"
               DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/nghttp2
               COMPONENT TobasaDependencies
               FILES_MATCHING PATTERN "*.h")
            break()
         endif()
      endforeach()
      foreach(_nghttp2_binary_root IN ITEMS
         "${CMAKE_BINARY_DIR}/_exts/nghttp2"
         "${CMAKE_BINARY_DIR}/_deps/nghttp2-build")
         if(EXISTS "${_nghttp2_binary_root}/lib/includes/nghttp2")
            install(DIRECTORY "${_nghttp2_binary_root}/lib/includes/nghttp2/"
               DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/nghttp2
               COMPONENT TobasaDependencies
               FILES_MATCHING PATTERN "*.h")
            break()
         endif()
      endforeach()
   endif()

   _tobasa_is_build_dependency_target(ofstd _dcmtk_is_build_target)
   if(_dcmtk_is_build_target)
      foreach(_dcmtk_source_root IN ITEMS
         "${TOBASA_EXTERNAL_DEPS_DIR}/dcmtk"
         "${CMAKE_BINARY_DIR}/_deps/dcmtk-src")
         file(GLOB _dcmtk_source_include_dirs
            LIST_DIRECTORIES TRUE
            "${_dcmtk_source_root}/*/include/dcmtk")
         foreach(_dcmtk_include_dir IN LISTS _dcmtk_source_include_dirs)
            install(DIRECTORY "${_dcmtk_include_dir}/"
               DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/dcmtk
               COMPONENT TobasaDependencies
               FILES_MATCHING PATTERN "*.h")
         endforeach()
      endforeach()
      foreach(_dcmtk_binary_root IN ITEMS
         "${CMAKE_BINARY_DIR}/_exts/dcmtk"
         "${CMAKE_BINARY_DIR}/_deps/dcmtk-build")
         file(GLOB _dcmtk_binary_include_dirs
            LIST_DIRECTORIES TRUE
            "${_dcmtk_binary_root}/*/include/dcmtk"
            "${_dcmtk_binary_root}/config/include/dcmtk")
         foreach(_dcmtk_include_dir IN LISTS _dcmtk_binary_include_dirs)
            install(DIRECTORY "${_dcmtk_include_dir}/"
               DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/dcmtk
               COMPONENT TobasaDependencies
               FILES_MATCHING PATTERN "*.h")
         endforeach()
      endforeach()
   endif()

   _tobasa_is_build_dependency_target(xlsxwriter _xlsxwriter_is_build_target)
   if(_xlsxwriter_is_build_target)
      foreach(_xlsxwriter_source_root IN ITEMS
         "${TOBASA_EXTERNAL_DEPS_DIR}/libxlsxwriter"
         "${CMAKE_BINARY_DIR}/_deps/libxlsxwriter-src")
         if(EXISTS "${_xlsxwriter_source_root}/src/include/xlsxwriter.h")
            install(DIRECTORY "${_xlsxwriter_source_root}/src/include/"
               DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
               COMPONENT TobasaDependencies
               FILES_MATCHING PATTERN "*.h")
            break()
         endif()
      endforeach()
   endif()

   _tobasa_is_build_dependency_target(hpdf _libharu_is_build_target)
   if(_libharu_is_build_target)
      get_target_property(_libharu_source_dir hpdf SOURCE_DIR)
      get_target_property(_libharu_binary_dir hpdf BINARY_DIR)
      install(DIRECTORY "${_libharu_source_dir}/include/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "*.h")
      if(EXISTS "${_libharu_binary_dir}/include")
         install(DIRECTORY "${_libharu_binary_dir}/include/"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
            COMPONENT TobasaDependencies
            FILES_MATCHING PATTERN "*.h")
      endif()
   endif()

   if(TOBASA_USE_BUNDLED_TZ_LIB)
      install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/date/include/date/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/date
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "*.h")
   endif()

   install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/asio/include/"
      DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
      COMPONENT TobasaDependencies
      FILES_MATCHING
         PATTERN "*.hpp"
         PATTERN "*.ipp")

   install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/jwt-cpp/include/"
      DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
      COMPONENT TobasaDependencies
      FILES_MATCHING PATTERN "*.h")

   install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/nlohmann/include/"
      DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
      COMPONENT TobasaDependencies
      FILES_MATCHING PATTERN "*.hpp")

   if(TOBASA_USE_BUNDLED_SPDLOG)
      install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/spdlog/include/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "*.h")
   endif()

   if(TOBASA_USE_BUNDLED_FMTLIB)
      install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/fmt/include/fmt/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/fmt
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "*.h")
   endif()

   install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/utf8cpp/include/"
      DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
      COMPONENT TobasaDependencies
      FILES_MATCHING PATTERN "*.h")

   if(TOBASA_BUILD_DICOM_ENGINE)
      install(DIRECTORY "${TOBASA_EXTERNAL_DEPS_DIR}/tobasa_pdfdoc/include/"
         DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
         COMPONENT TobasaDependencies
         FILES_MATCHING PATTERN "*.h")
   endif()

endif()

# Install Tobasa's public headers and generated configuration header in the
# SDK component.
install(DIRECTORY src/tobasa/include/
   DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}     COMPONENT TobasaSDK)
install(DIRECTORY src/tobasasql/include/
   DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}     COMPONENT TobasaSDK)
install(DIRECTORY src/tobasahttp/include/
   DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}     COMPONENT TobasaSDK)
install(DIRECTORY src/tobasaweb/include/
   DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}     COMPONENT TobasaSDK)

if(TOBASA_BUILD_LIS_ENGINE)
   install(DIRECTORY src/tobasalis/include/
      DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}  COMPONENT TobasaSDK)
endif()

if(TOBASA_BUILD_DICOM_ENGINE)
   install(DIRECTORY src/tobasadicom/include/
      DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}  COMPONENT TobasaSDK)
endif()

install(FILES "${CMAKE_CURRENT_BINARY_DIR}/include/tobasa/tobasa_config.h"
   DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/tobasa COMPONENT TobasaSDK)

# These package flags tell TobasaConfig.cmake which dependencies a consumer
# must locate and which dependency files are already bundled with the package.
set(TOBASA_PACKAGE_NEEDS_FMT                 OFF)
if(NOT TOBASA_USE_STD_TEXT_FORMATTING)
   set(TOBASA_PACKAGE_NEEDS_FMT              ON)
endif()
set(TOBASA_PACKAGE_USE_BUNDLED_FMT           OFF)
if(TOBASA_PACKAGE_NEEDS_FMT
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_USE_BUNDLED_FMTLIB)
   set(TOBASA_PACKAGE_USE_BUNDLED_FMT        ON)
endif()
set(TOBASA_PACKAGE_FMT_HEADER_ONLY           ${TOBASA_PACKAGE_USE_BUNDLED_FMT})

set(TOBASA_PACKAGE_NEEDS_DATE                OFF)
set(TOBASA_PACKAGE_NEEDS_DATE_HEADERS        OFF)
if(NOT TOBASA_USE_STD_CALENDAR_TZONE)
   if(TOBASA_USE_BUNDLED_TZ_LIB)
      set(TOBASA_PACKAGE_NEEDS_DATE_HEADERS  ON)
   else()
      set(TOBASA_PACKAGE_NEEDS_DATE          ON)
   endif()
endif()

set(TOBASA_PACKAGE_NEEDS_OPENSSL             ON)
set(TOBASA_PACKAGE_USE_BUNDLED_OPENSSL       OFF)
if(TOBASA_INSTALL_DEPENDENCIES AND TOBASA_OPENSSL_PREBUILT_BY_SCRIPT)
   set(TOBASA_PACKAGE_USE_BUNDLED_OPENSSL    ON)
endif()

set(TOBASA_PACKAGE_NEEDS_ZLIB                ON)
set(TOBASA_PACKAGE_USE_BUNDLED_ZLIB          OFF)
if(TOBASA_INSTALL_DEPENDENCIES AND TOBASA_ZLIB_BUILT_FROM_SOURCE)
   set(TOBASA_PACKAGE_USE_BUNDLED_ZLIB       ON)
endif()
set(TOBASA_PACKAGE_USE_BUNDLED_MINIZIP       OFF)
if(TOBASA_INSTALL_DEPENDENCIES AND TOBASA_ZLIB_BUILT_FROM_SOURCE)
   set(TOBASA_PACKAGE_USE_BUNDLED_MINIZIP    ON)
endif()

set(TOBASA_PACKAGE_NEEDS_DICOM               ${TOBASA_BUILD_DICOM_ENGINE})
set(TOBASA_PACKAGE_DICOM_SOURCE_DEPS_INSTALLED OFF)
if(TOBASA_BUILD_DICOM_ENGINE
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_DICOM_BUILD_FROM_SOURCE)
   set(TOBASA_PACKAGE_DICOM_SOURCE_DEPS_INSTALLED ON)
endif()
set(TOBASA_PACKAGE_NEEDS_NGHTTP2             ${TOBASA_HTTP_USE_HTTP2})
set(TOBASA_PACKAGE_USE_BUNDLED_NGHTTP2       OFF)
set(TOBASA_PACKAGE_USE_NGHTTP2_MODULE        OFF)

if(TOBASA_BUILD_WITH_VCPKG AND TOBASA_HTTP_USE_HTTP2)
   set(TOBASA_PACKAGE_USE_NGHTTP2_MODULE     ON)
endif()
if(TOBASA_PACKAGE_NEEDS_NGHTTP2
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_NGHTTP2_BUILT_FROM_SOURCE)
   set(TOBASA_PACKAGE_USE_BUNDLED_NGHTTP2    ON)
endif()

set(TOBASA_PACKAGE_NEEDS_POSTGRESQL          ${TOBASA_SQL_USE_PGSQL})
set(TOBASA_PACKAGE_USE_BUNDLED_POSTGRESQL    OFF)
set(TOBASA_PACKAGE_LIBPQ_SHARED              OFF)
set(TOBASA_PACKAGE_LIBPQ_WITH_SSL            OFF)
if(TOBASA_PACKAGE_NEEDS_POSTGRESQL
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_LIBPQ_PREBUILT_BY_SCRIPT)
   set(TOBASA_PACKAGE_USE_BUNDLED_POSTGRESQL ON)
   if(TOBASA_LIBPQ_BUILT_SHARED)
      set(TOBASA_PACKAGE_LIBPQ_SHARED        ON)
   endif()
   if(TOBASA_LIBPQ_BUILT_WITH_SSL)
      set(TOBASA_PACKAGE_LIBPQ_WITH_SSL      ON)
   endif()
endif()
set(TOBASA_PACKAGE_NEEDS_ODBC                ${TOBASA_SQL_USE_ODBC})
set(TOBASA_PACKAGE_USE_BUNDLED_ODBC          OFF)
if(TOBASA_PACKAGE_NEEDS_ODBC
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_ODBC_BUILT_FROM_SOURCE)
   set(TOBASA_PACKAGE_USE_BUNDLED_ODBC       ON)
endif()
set(TOBASA_PACKAGE_NEEDS_MARIADB             ${TOBASA_SQL_USE_MYSQL})
set(TOBASA_PACKAGE_NEEDS_VCPKG_MARIADB       OFF)

if(TOBASA_BUILD_WITH_VCPKG AND TOBASA_SQL_USE_MYSQL
   AND NOT TOBASA_MARIADB_BUILT_FROM_SOURCE)
   set(TOBASA_PACKAGE_NEEDS_VCPKG_MARIADB    ON)
   set(TOBASA_PACKAGE_NEEDS_MARIADB          OFF)
endif()

set(TOBASA_PACKAGE_MARIADB_DLL               ${TOBASA_SQL_USE_MARIADB_DLL})
set(TOBASA_PACKAGE_USE_BUNDLED_MARIADB       OFF)
if(TOBASA_PACKAGE_NEEDS_MARIADB
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_MARIADB_BUILT_FROM_SOURCE)
   set(TOBASA_PACKAGE_USE_BUNDLED_MARIADB    ON)
endif()
set(TOBASA_PACKAGE_NEEDS_SQLITE3             OFF)
set(TOBASA_PACKAGE_NEEDS_SQLITE3MC           OFF)
set(TOBASA_PACKAGE_USE_BUNDLED_SQLITE3MC     OFF)
set(TOBASA_PACKAGE_USE_BUNDLED_SQLITE3       OFF)
set(TOBASA_PACKAGE_NEEDS_VCPKG_SQLITE        OFF)

if(TOBASA_SQL_USE_SQLITE)
   if(TOBASA_BUILD_SQLITE3_MC)
      set(TOBASA_PACKAGE_NEEDS_SQLITE3MC     ON)
      set(TOBASA_PACKAGE_SQLITE3MC_TARGET    "${_SQLITE3_MC_LIB}")
      if(TOBASA_INSTALL_DEPENDENCIES)
         set(TOBASA_PACKAGE_USE_BUNDLED_SQLITE3MC ON)
      endif()
   elseif(TOBASA_BUILD_WITH_VCPKG)
      set(TOBASA_PACKAGE_NEEDS_VCPKG_SQLITE  ON)
   else()
      set(TOBASA_PACKAGE_NEEDS_SQLITE3       ON)
      if(TOBASA_BUILD_SQLITE3_OFFICIAL
         AND TOBASA_INSTALL_DEPENDENCIES
         AND TOBASA_USE_BUNDLED_SQLITE3)
         set(TOBASA_PACKAGE_USE_BUNDLED_SQLITE3 ON)
      endif()
   endif()
endif()

set(TOBASA_PACKAGE_NEEDS_SPDLOG              OFF)
if(NOT TOBASA_BUILD_SHARED_LIB
   AND (TOBASA_FIND_DEPS OR TOBASA_BUILD_WITH_VCPKG))
   set(TOBASA_PACKAGE_NEEDS_SPDLOG           ON)
endif()
set(TOBASA_PACKAGE_USE_BUNDLED_SPDLOG       OFF)
if(TOBASA_PACKAGE_NEEDS_SPDLOG
   AND TOBASA_INSTALL_DEPENDENCIES
   AND TOBASA_USE_BUNDLED_SPDLOG)
   set(TOBASA_PACKAGE_USE_BUNDLED_SPDLOG    ON)
endif()

# Generate and install the CMake package config, version file, and exported
# SDK targets so downstream projects can use find_package(Tobasa).
configure_package_config_file(
   "${CMAKE_CURRENT_SOURCE_DIR}/cmake/TobasaConfig.cmake.in"
   "${CMAKE_CURRENT_BINARY_DIR}/TobasaConfig.cmake"
   INSTALL_DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Tobasa")

write_basic_package_version_file(
   "${CMAKE_CURRENT_BINARY_DIR}/TobasaConfigVersion.cmake"
   VERSION "${PROJECT_VERSION}"
   COMPATIBILITY SameMajorVersion)

install(EXPORT TobasaTargets
   FILE TobasaTargets.cmake
   NAMESPACE Tobasa::
   DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Tobasa"
   COMPONENT TobasaSDK)

install(FILES
   "${CMAKE_CURRENT_BINARY_DIR}/TobasaConfig.cmake"
   "${CMAKE_CURRENT_BINARY_DIR}/TobasaConfigVersion.cmake"
   DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Tobasa"
   COMPONENT TobasaSDK)

if(TOBASA_PACKAGE_USE_NGHTTP2_MODULE)
   install(FILES src/tobasahttp/cmake/modules/FindNGHTTP2.cmake
      DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Tobasa/modules"
      COMPONENT TobasaSDK)
endif()


if(EXISTS "${CMAKE_CURRENT_BINARY_DIR}/tobasa_build_info.txt")
   install(FILES "${CMAKE_CURRENT_BINARY_DIR}/tobasa_build_info.txt"
      DESTINATION "." COMPONENT TobasaDependencies)

   install(FILES "${CMAKE_CURRENT_BINARY_DIR}/tobasa_build_info.txt"
      DESTINATION "." COMPONENT TobasaSDK)
endif()