#!/bin/bash

# AWS IoT Prerequisites Installation Script for WSL
# This script installs all required tools for AWS IoT C++ development

set -e  # Exit on error

echo "=================================="
echo "AWS IoT Prerequisites Installation"
echo "=================================="
echo ""

# Update package lists
echo "📦 Updating package lists..."
sudo apt update

# Install build essentials
echo "🔧 Installing build tools..."
sudo apt install -y build-essential cmake git wget curl unzip libssl-dev

# Install AWS CLI v2
echo "☁️  Installing AWS CLI v2..."
if command -v aws &> /dev/null; then
    echo "AWS CLI is already installed: $(aws --version)"
else
    echo "Downloading AWS CLI v2..."
    cd /tmp
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip -q awscliv2.zip
    sudo ./aws/install
    rm -rf aws awscliv2.zip
    echo "AWS CLI v2 installed successfully"
fi

# Verify installations
echo ""
echo "=================================="
echo "✅ Verification"
echo "=================================="
echo ""

echo "GCC version:"
gcc --version | head -n1

echo ""
echo "G++ version:"
g++ --version | head -n1

echo ""
echo "CMake version:"
cmake --version | head -n1

echo ""
echo "Git version:"
git --version

echo ""
echo "AWS CLI version:"
aws --version

echo ""
echo "OpenSSL version:"
openssl version

echo ""
echo "=================================="
echo "✅ All prerequisites installed!"
echo "=================================="
echo ""
echo "Next steps:"
echo "1. Configure AWS credentials: aws configure"
echo "   - Set region to: ap-southeast-1"
echo "   - Set output format to: json"
echo "2. Run the IoT setup script: ./setup-iot.sh"
echo ""
