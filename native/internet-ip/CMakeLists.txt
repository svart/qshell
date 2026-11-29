cmake_minimum_required(VERSION 3.21)
project(QShellInternetIp LANGUAGES CXX)

find_package(Qt6 REQUIRED COMPONENTS Qml Concurrent)
find_program(CARGO cargo REQUIRED)
qt_standard_project_setup(REQUIRES 6.5)
set(CMAKE_CXX_STANDARD 17)

set(rust_lib "${CMAKE_CURRENT_BINARY_DIR}/cargo/release/libqshell_internet_ip.a")
add_custom_command(
    OUTPUT "${rust_lib}"
    COMMAND "${CARGO}" build --locked --release
        --manifest-path "${CMAKE_CURRENT_SOURCE_DIR}/Cargo.toml"
        --target-dir "${CMAKE_CURRENT_BINARY_DIR}/cargo"
    DEPENDS src/lib.rs Cargo.toml Cargo.lock
    VERBATIM
)
add_custom_target(internet_ip_rust DEPENDS "${rust_lib}")

set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/qml")
qt_add_qml_module(qshell_internet_ip
    URI qs.QShellInternetIp
    SOURCES IpLookup.h
    NO_CACHEGEN
)
add_dependencies(qshell_internet_ip internet_ip_rust)
target_link_libraries(qshell_internet_ip PRIVATE
    Qt6::Concurrent "${rust_lib}" ${CMAKE_DL_LIBS} pthread m)
set_property(TARGET qshell_internet_ip APPEND PROPERTY LINK_DEPENDS "${rust_lib}")
configure_file(Backend.qml.in "${QT_QML_OUTPUT_DIRECTORY}/Backend.qml" COPYONLY)
