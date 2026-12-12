cmake_minimum_required(VERSION 3.24)
# Select before project() initializes CMAKE_CUDA_ARCHITECTURES.
if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES)
  set(CMAKE_CUDA_ARCHITECTURES 86 CACHE STRING "CUDA SM targets")
endif()
project(nr_cuda_core LANGUAGES CXX CUDA)
find_package(Python3 REQUIRED COMPONENTS Interpreter)
find_package(CUDAToolkit REQUIRED)
find_package(Threads REQUIRED)
set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(cpu "${CMAKE_CURRENT_SOURCE_DIR}/../native_core")
set(gen "${CMAKE_CURRENT_BINARY_DIR}/generated_combat.cuh")
set(validator "${CMAKE_CURRENT_BINARY_DIR}/generated_validation.cuh")
add_custom_command(OUTPUT "${gen}" "${validator}"
  COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/generate_combat.py" "${cpu}" "${gen}" "${validator}"
  DEPENDS generate_combat.py "${cpu}/native_round.cpp" "${cpu}/dm_combat.inc" "${cpu}/trace_validation.inc" VERBATIM)
add_library(nr_cuda_core SHARED cuda_core.cu hybrid_scheduler.cpp "${gen}" "${validator}")
target_include_directories(nr_cuda_core PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
target_compile_options(nr_cuda_core PRIVATE
  $<$<COMPILE_LANGUAGE:CUDA>:--fmad=false>
  $<$<COMPILE_LANGUAGE:CUDA>:--prec-div=true>
  $<$<COMPILE_LANGUAGE:CUDA>:--prec-sqrt=true>
  $<$<COMPILE_LANGUAGE:CUDA>:--expt-extended-lambda>)
target_link_libraries(nr_cuda_core PRIVATE Threads::Threads)
set_target_properties(nr_cuda_core PROPERTIES CUDA_RUNTIME_LIBRARY Static)

# Must remain OFF until an approved exact parity / performance qualification.
option(NR_CUDA_QUALIFIED "Allow explicitly opted-in GPU results after qualification" OFF)
if(NR_CUDA_QUALIFIED)
  target_compile_definitions(nr_cuda_core PRIVATE NR_CUDA_QUALIFIED=1)
endif()
