#!/bin/bash

# AWS IoT Device SDK for C++ Setup Script
# Clones and builds the AWS IoT Device SDK v2 for C++

set -e  # Exit on error

SDK_DIR="aws-iot-device-sdk-cpp-v2"
BUILD_DIR="$SDK_DIR/build"

echo "=================================="
echo "AWS IoT Device SDK for C++ Setup"
echo "=================================="
echo ""

# Check if SDK already exists
if [ -d "$SDK_DIR" ]; then
    echo "⚠️  SDK directory already exists. Skipping clone."
    echo "To rebuild, delete the '$SDK_DIR' directory first."
else
    # Clone the SDK
    echo "📥 Cloning AWS IoT Device SDK for C++ v2..."
    git clone --recursive https://github.com/aws/aws-iot-device-sdk-cpp-v2.git
    echo "✅ SDK cloned successfully"
fi

# Build the SDK
echo ""
echo "🔨 Building SDK..."
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

echo "Running CMake..."
cmake -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_DEPS=ON \
      ..

echo "Compiling (this may take several minutes)..."
make -j$(nproc)

echo "✅ SDK built successfully"

cd ../..

echo ""
echo "=================================="
echo "✅ SDK Setup Complete!"
echo "=================================="
echo ""
echo "The AWS IoT Device SDK is now ready to use."
echo "You can now build your MQTT applications."
echo ""
echo "Next steps:"
echo "1. Build MQTT apps: mkdir -p build && cd build && cmake .. && make"
echo "2. Run subscriber: ./build/mqtt-subscriber"
echo "3. Run publisher: ./build/mqtt-publisher"
echo ""
