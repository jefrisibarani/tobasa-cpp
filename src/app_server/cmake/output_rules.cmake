# Application resources
# -------------------------------------------------------

# Copy appsettings.json and appsettings_header_rules.json to binary dir
if(EXISTS "${PROJECT_SOURCE_DIR}/configuration/appsettings.json" AND EXISTS "${PROJECT_SOURCE_DIR}/configuration/appsettings_header_rules.json")
   add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_FILE_DIR:${PROJECT_NAME}>/configuration"
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
         ${PROJECT_SOURCE_DIR}/configuration/appsettings.json $<TARGET_FILE_DIR:${PROJECT_NAME}>/configuration/
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
         ${PROJECT_SOURCE_DIR}/configuration/appsettings_header_rules.json $<TARGET_FILE_DIR:${PROJECT_NAME}>/configuration/)   
endif()

# Copy web root (static resource) content to binary dir
add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
   COMMAND ${CMAKE_COMMAND} -E copy_directory
      ${PROJECT_SOURCE_DIR}/wwwroot/ $<TARGET_FILE_DIR:${PROJECT_NAME}>/wwwroot/)


# Copy template views content to binary dir
add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
   COMMAND ${CMAKE_COMMAND} -E copy_directory
      ${PROJECT_SOURCE_DIR}/views/ $<TARGET_FILE_DIR:${PROJECT_NAME}>/views/)


# Copy TLS certificates 
add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
   COMMAND ${CMAKE_COMMAND} -E copy_directory
   ${PROJECT_SOURCE_DIR}/tls_asset/ $<TARGET_FILE_DIR:${PROJECT_NAME}>/tls_asset/)


# Copy web data content to binary dir
add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
   COMMAND ${CMAKE_COMMAND} -E copy_directory
      ${PROJECT_SOURCE_DIR}/appdata/ $<TARGET_FILE_DIR:${PROJECT_NAME}>/appdata/)


# LIS Engine resources
# -------------------------------------------------------
if(TOBASA_BUILD_LIS_ENGINE)
   # Copy appsettings_lis.json to binary dir
   if(EXISTS "${PROJECT_SOURCE_DIR}/configuration/appsettings_lis.json")
      add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
         COMMAND ${CMAKE_COMMAND} -E copy
            ${PROJECT_SOURCE_DIR}/configuration/appsettings_lis.json $<TARGET_FILE_DIR:${PROJECT_NAME}>/configuration/)
   endif()

   # Copy template views content to binary dir
   add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E copy_directory
         ${PROJECT_SOURCE_DIR}/views_lis/lis/ $<TARGET_FILE_DIR:${PROJECT_NAME}>/views/lis/)
endif()


# Copy Timezone database
# -------------------------------------------------------
if(NOT TOBASA_USE_STD_CALENDAR_TZONE)
   if(NOT TOBASA_BUILD_IN_MEMORY_TZDB)
      add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
         COMMAND ${CMAKE_COMMAND} -E copy_directory
         ${TOBASA_FRAMEWORK_ROOTDIR}/res/tzdata/ $<TARGET_FILE_DIR:${PROJECT_NAME}>/tzdata/)
   endif()
endif()


# Copy Plugins
# -------------------------------------------------------
if (TOBASA_BUILD_SHARED_LIB)
   add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E make_directory $<TARGET_FILE_DIR:${PROJECT_NAME}>/plugins
      COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_FILE:session_store_sqlite_plugin> $<TARGET_FILE_DIR:${PROJECT_NAME}>/plugins/
   )
endif()


# Copy binary dir to _output dir
# -------------------------------------------------------
if(TOBASA_CREATE_PACKAGE_OUTPUT_DIR)
   tobasa_stage_package_directory(${PROJECT_NAME}
      "${TOBASA_PACKAGE_OUTPUT_DIR}/${PROJECT_NAME}/$<$<CONFIG:Debug>:debug>$<$<CONFIG:Release>:release>")

   # Remove unnecessary files/folders
   add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E rm -rf ${TOBASA_PACKAGE_OUTPUT_DIR}/${PROJECT_NAME}/$<$<CONFIG:Debug>:debug>$<$<CONFIG:Release>:release>/resources
      COMMAND ${CMAKE_COMMAND} -E rm -rf ${TOBASA_PACKAGE_OUTPUT_DIR}/${PROJECT_NAME}/$<$<CONFIG:Debug>:debug>$<$<CONFIG:Release>:release>/CMakeFiles
      COMMAND ${CMAKE_COMMAND} -E rm -f ${TOBASA_PACKAGE_OUTPUT_DIR}/${PROJECT_NAME}/$<$<CONFIG:Debug>:debug>$<$<CONFIG:Release>:release>/cmake_install.cmake
      COMMAND ${CMAKE_COMMAND} -E rm -f ${TOBASA_PACKAGE_OUTPUT_DIR}/${PROJECT_NAME}/$<$<CONFIG:Debug>:debug>$<$<CONFIG:Release>:release>/Makefile )
endif()