# The simulation's native core (docs/humans-plan.md, "Scale"): C++ for the simulation's hot
# loops, built as a GDExtension with godot-cpp, into res://bin/ where the game loads it
# (bin/simcore.gdextension). The game runs without it, more slowly, on GDScript.
#
#   native/build.sh    builds it for this machine, debug and release
cmake_minimum_required(VERSION 3.17)
project(simcore LANGUAGES CXX)

set(GODOTCPP_API_VERSION "4.7" CACHE STRING "The Godot API to build against" FORCE)
add_subdirectory(godot-cpp)

add_library(simcore SHARED)
file(GLOB SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp" "${CMAKE_CURRENT_SOURCE_DIR}/src/*.h")
target_sources(simcore PRIVATE ${SOURCES})
target_link_libraries(simcore PRIVATE godot-cpp)
# The core must do its sums exactly as GDScript does, one step at a time: no fused
# multiply-adds, which round differently.
target_compile_options(simcore PRIVATE -ffp-contract=off)

get_target_property(GODOTCPP_SUFFIX godot-cpp GODOTCPP_SUFFIX)
set(OUTPUT_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../bin/")
set_target_properties(
    simcore
    PROPERTIES
        CXX_STANDARD 17
        CXX_EXTENSIONS OFF
        CXX_VISIBILITY_PRESET ${GODOTCPP_SYMBOL_VISIBILITY}
        POSITION_INDEPENDENT_CODE ON
        BUILD_RPATH_USE_ORIGIN ON
        LINK_SEARCH_START_STATIC ON
        LINK_SEARCH_END_STATIC ON
        LIBRARY_OUTPUT_DIRECTORY "$<1:${OUTPUT_DIR}>"
        RUNTIME_OUTPUT_DIRECTORY "$<1:${OUTPUT_DIR}>"
        PREFIX "lib"
        OUTPUT_NAME "simcore${GODOTCPP_SUFFIX}"
)
