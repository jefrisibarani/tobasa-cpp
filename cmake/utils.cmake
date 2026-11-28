function(check_deps_lib_source_archive package_name version result_var archive_file_name)
   set(_archive
      "${TOBASA_DEPENDENCIES_DOWNLOAD_DIR}/${package_name}-${version}.tar.gz")
   if(EXISTS "${_archive}")
      set(${result_var} TRUE PARENT_SCOPE)
      set(${archive_file_name} "${_archive}" PARENT_SCOPE)
   else()
      set(${result_var} FALSE PARENT_SCOPE)
      set(${archive_file_name} "" PARENT_SCOPE)
   endif()
endfunction()


function(extract_deps_lib_source_archive archive destination result_var)
   if(NOT EXISTS "${archive}")
      message(FATAL_ERROR "Dependency source archive not found: ${archive}")
   endif()

   file(MAKE_DIRECTORY "${destination}")
   file(GLOB _destination_entries LIST_DIRECTORIES TRUE
      "${destination}/*"
      "${destination}/.[!.]*"
      "${destination}/..?*")
   if(NOT _destination_entries)
      file(ARCHIVE_EXTRACT INPUT "${archive}" DESTINATION "${destination}")
      file(GLOB _destination_entries LIST_DIRECTORIES TRUE
         "${destination}/*"
         "${destination}/.[!.]*"
         "${destination}/..?*")
   endif()
   if(NOT _destination_entries)
      message(FATAL_ERROR "Dependency archive did not extract any files: ${archive}")
   endif()

   list(LENGTH _destination_entries _destination_entry_count)
   if(_destination_entry_count EQUAL 1)
      list(GET _destination_entries 0 _archive_root)
      if(IS_DIRECTORY "${_archive_root}")
         file(GLOB _source_entries LIST_DIRECTORIES TRUE
            "${_archive_root}/*"
            "${_archive_root}/.[!.]*"
            "${_archive_root}/..?*")
         if(NOT _source_entries)
            message(FATAL_ERROR "Dependency archive is empty: ${archive}")
         endif()

         foreach(_source_entry IN LISTS _source_entries)
            get_filename_component(_source_entry_name "${_source_entry}" NAME)
            set(_destination_entry "${destination}/${_source_entry_name}")
            if(EXISTS "${_destination_entry}")
               message(FATAL_ERROR
                  "Cannot extract ${archive} directly under ${destination}: ${_destination_entry} already exists")
            endif()
            file(RENAME "${_source_entry}" "${_destination_entry}" RESULT _rename_result)
            if(NOT _rename_result STREQUAL "0")
               message(FATAL_ERROR
                  "Failed to move extracted dependency entry ${_source_entry}: ${_rename_result}")
            endif()
         endforeach()
         file(REMOVE_RECURSE "${_archive_root}")
      endif()
   endif()

   set(${result_var} "${destination}" PARENT_SCOPE)
endfunction()


function(tobasa_stage_package_directory target package_directory)
   add_custom_command(TARGET ${target} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E rm -rf "${package_directory}"
      COMMAND ${CMAKE_COMMAND} -E copy_directory
         "$<TARGET_FILE_DIR:${target}>" "${package_directory}"
      VERBATIM)
endfunction()


macro(set_and_save_cmake_pic_state)
   # Ensure the static library can be linked into a shared library.
   set(_saved_cmake_pic "${CMAKE_POSITION_INDEPENDENT_CODE}")
   set(CMAKE_POSITION_INDEPENDENT_CODE ON)
endmacro()


macro(restore_cmake_pic_state)
   # Restore the previous PIC setting.
   if(DEFINED _saved_cmake_pic AND NOT "${_saved_cmake_pic}" STREQUAL "")
      set(CMAKE_POSITION_INDEPENDENT_CODE "${_saved_cmake_pic}")
   else()
      unset(CMAKE_POSITION_INDEPENDENT_CODE)
   endif()
endmacro()


function(prepend_cmake_module_path path)
   list(PREPEND CMAKE_MODULE_PATH "${path}")
   set(CMAKE_MODULE_PATH "${CMAKE_MODULE_PATH}" PARENT_SCOPE)
endfunction()


function(remove_cmake_module_path path)
   list(FIND CMAKE_MODULE_PATH "${path}" _module_path_index)
   if(NOT _module_path_index EQUAL -1)
      list(REMOVE_AT CMAKE_MODULE_PATH "${_module_path_index}")
   endif()
   set(CMAKE_MODULE_PATH "${CMAKE_MODULE_PATH}" PARENT_SCOPE)
endfunction()

macro(disable_build_testing_and_save_state)
   set(_saved_build_testing "${BUILD_TESTING}")
   set(BUILD_TESTING OFF)
endmacro()

macro(restore_build_testing_state)
   set(BUILD_TESTING "${_saved_build_testing}")
endmacro()