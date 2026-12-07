cmake_minimum_required(VERSION 3.25)
project(grades VERSION 1.2.0 LANGUAGES C CXX)

option(GRADES_TESTS "Build the tests" ON)
set(CMAKE_CXX_STANDARD 20)

# One library for each directory named.
function(add_parts prefix)
  foreach(part IN LISTS ARGN)
    add_library(${prefix}_${part} STATIC ${part}/${part}.cpp)
    target_include_directories(
      ${prefix}_${part}
      PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    )
  endforeach()
endfunction()

add_parts(grades parse report)

add_executable(grades main.cpp)
target_link_libraries(grades PRIVATE grades_parse grades_report)

if(MSVC)
  target_compile_options(grades PRIVATE /W4)
elseif(CMAKE_CXX_COMPILER_ID MATCHES "Clang|GNU")
  target_compile_options(grades PRIVATE -Wall -Wextra)
else()
  message(STATUS "No warnings for ${CMAKE_CXX_COMPILER_ID}")
endif()

if(GRADES_TESTS)
  enable_testing()
  add_test(
    NAME smoke
    COMMAND grades --version
    WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}
  )
endif()
