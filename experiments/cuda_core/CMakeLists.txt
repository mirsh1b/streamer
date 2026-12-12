cmake_minimum_required(VERSION 3.24)
# Select before project() initializes CMAKE_CUDA_ARCHITECTURES.
if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES)
  set(CMAKE_CUDA_ARCHITECTURES "75-real;80-real;86-real;89-real;90-real;90-virtual" CACHE STRING "CUDA SM targets")
endif()
project(nr_cuda_core LANGUAGES CXX CUDA)
find_package(Python3 REQUIRED COMPONENTS Interpreter)
find_package(CUDAToolkit REQUIRED)
find_package(Threads REQUIRED)
set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(MSVC)
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()
set(cpu "${CMAKE_CURRENT_SOURCE_DIR}/../native_core")
set(gen "${CMAKE_CURRENT_BINARY_DIR}/generated_combat.cuh")
set(validator "${CMAKE_CURRENT_BINARY_DIR}/generated_validation.cuh")
add_custom_command(OUTPUT "${gen}" "${validator}"
  COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/generate_combat.py" "${cpu}" "${gen}" "${validator}"
  DEPENDS generate_combat.py "${cpu}/native_round.cpp" "${cpu}/dm_combat.inc" "${cpu}/trace_validation.inc" VERBATIM)
add_custom_target(nr_cuda_generated DEPENDS "${gen}" "${validator}")

# Must remain OFF until an approved exact parity / performance qualification.
option(NR_CUDA_QUALIFIED "Allow explicitly opted-in GPU results after qualification" OFF)
set(NR_GODOT_ABI_INCLUDE_DIR "" CACHE PATH "Directory containing the exact Godot 4.8 gdextension_interface.h")

function(nr_configure_cuda target)
  add_dependencies(${target} nr_cuda_generated)
  target_include_directories(${target} PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
  target_compile_options(${target} PRIVATE
    $<$<COMPILE_LANGUAGE:CUDA>:--fmad=false>
    $<$<COMPILE_LANGUAGE:CUDA>:--prec-div=true>
    $<$<COMPILE_LANGUAGE:CUDA>:--prec-sqrt=true>
    $<$<COMPILE_LANGUAGE:CUDA>:--expt-extended-lambda>)
  if(MSVC)
    target_compile_options(${target} PRIVATE $<$<COMPILE_LANGUAGE:CXX>:/fp:strict>)
  else()
    target_compile_options(${target} PRIVATE
      $<$<COMPILE_LANGUAGE:CXX>:-fno-fast-math>
      $<$<COMPILE_LANGUAGE:CXX>:-ffp-contract=off>)
  endif()
  target_link_libraries(${target} PRIVATE Threads::Threads)
  set_target_properties(${target} PROPERTIES CUDA_RUNTIME_LIBRARY Static)
  if(NR_CUDA_QUALIFIED)
    target_compile_definitions(${target} PRIVATE NR_CUDA_QUALIFIED=1)
  endif()
endfunction()
add_library(nr_cuda_core SHARED cuda_core.cu hybrid_scheduler.cpp)
nr_configure_cuda(nr_cuda_core)

# Optional Godot payload. Both kernels and scheduler are linked into the same
# native round DLL/SO, so the existing verified PCK extraction needs no new
# runtime library search path. The ordinary g++ builder is unchanged.
if(NR_GODOT_ABI_INCLUDE_DIR)
  if(NOT EXISTS "${NR_GODOT_ABI_INCLUDE_DIR}/gdextension_interface.h")
    message(FATAL_ERROR "Generate the header with the pinned Godot 4.8 executable")
  endif()
  add_library(nr_round SHARED "${cpu}/native_round.cpp" cuda_core.cu hybrid_scheduler.cpp)
  nr_configure_cuda(nr_round)
  target_include_directories(nr_round PRIVATE "${NR_GODOT_ABI_INCLUDE_DIR}")
  target_compile_definitions(nr_round PRIVATE NR_CUDA_BRIDGE=1)
  set_target_properties(nr_round PROPERTIES PREFIX "" OUTPUT_NAME "nr_round")
endif()
