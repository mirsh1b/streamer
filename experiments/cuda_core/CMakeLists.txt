cmake_minimum_required(VERSION 3.24)
project(nr_cuda_core LANGUAGES CXX CUDA)
find_package(Python3 REQUIRED COMPONENTS Interpreter)
set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)
# RTX 3070 = sm_86. Override for other supported NVIDIA hardware.
if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES)
  set(CMAKE_CUDA_ARCHITECTURES 86)
endif()
set(cpu "${CMAKE_CURRENT_SOURCE_DIR}/../native_core")
set(gen "${CMAKE_CURRENT_BINARY_DIR}/generated_combat.cuh")
add_custom_command(OUTPUT "${gen}"
  COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/generate_combat.py" "${cpu}" "${gen}"
  DEPENDS generate_combat.py "${cpu}/native_round.cpp" "${cpu}/dm_combat.inc" VERBATIM)
add_library(nr_cuda_core SHARED cuda_core.cu "${gen}")
target_include_directories(nr_cuda_core PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
target_compile_options(nr_cuda_core PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--fmad=false;--prec-div=true;--prec-sqrt=true;--expt-extended-lambda>)
