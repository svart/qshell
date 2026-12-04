cmake_minimum_required(VERSION 3.21)
project(QShellGpuMonitor LANGUAGES CXX)

find_package(Qt6 REQUIRED COMPONENTS Qml)
qt_standard_project_setup(REQUIRES 6.5)
set(CMAKE_CXX_STANDARD 17)

set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/qml")
qt_add_qml_module(qshell_gpu_monitor
    URI qs.QShellGpuMonitor
    PLUGIN_TARGET qshell_gpu_monitor
    SOURCES GpuCounter.h GpuCounter.cpp
    NO_CACHEGEN
)
configure_file(Backend.qml.in "${QT_QML_OUTPUT_DIRECTORY}/Backend.qml" COPYONLY)
