cmake_minimum_required(VERSION 3.1)
project(aws-iot-mqtt-test CXX)

set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Find the AWS IoT Device SDK
set(AWS_IOT_SDK_DIR "${CMAKE_SOURCE_DIR}/aws-iot-device-sdk-cpp-v2")

if(NOT EXISTS ${AWS_IOT_SDK_DIR})
    message(FATAL_ERROR "AWS IoT SDK not found at ${AWS_IOT_SDK_DIR}. Please run ./setup-cpp-sdk.sh first")
endif()

# Add AWS IoT SDK subdirectory
add_subdirectory(${AWS_IOT_SDK_DIR} aws-iot-sdk-build)

# Include nlohmann/json (header-only library)
include(FetchContent)
FetchContent_Declare(
    json
    URL https://github.com/nlohmann/json/releases/download/v3.11.2/json.tar.xz
)
FetchContent_MakeAvailable(json)

# Publisher executable
add_executable(mqtt-publisher mqtt-publisher.cpp)
target_link_libraries(mqtt-publisher 
    aws-crt-cpp 
    aws-c-mqtt 
    aws-c-auth 
    aws-c-io
    IotIdentity-cpp
    IotShadow-cpp
    nlohmann_json::nlohmann_json
)

# Subscriber executable
add_executable(mqtt-subscriber mqtt-subscriber.cpp)
target_link_libraries(mqtt-subscriber 
    aws-crt-cpp 
    aws-c-mqtt 
    aws-c-auth 
    aws-c-io
    IotIdentity-cpp
    IotShadow-cpp
    nlohmann_json::nlohmann_json
)

# Installation
install(TARGETS mqtt-publisher mqtt-subscriber DESTINATION bin)

message(STATUS "")
message(STATUS "===========================================")
message(STATUS "AWS IoT MQTT Test Applications")
message(STATUS "===========================================")
message(STATUS "Build configured successfully")
message(STATUS "To build: make")
message(STATUS "Executables will be in: ${CMAKE_BINARY_DIR}/")
message(STATUS "===========================================")
message(STATUS "")
