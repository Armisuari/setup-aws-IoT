#!/bin/bash

# AWS IoT Setup Script
# Creates IoT Thing, certificates, and policies in ap-southeast-1

set -e  # Exit on error

REGION="ap-southeast-1"
THING_NAME="TestMqttThing"
POLICY_NAME="TestMqttPolicy"
CERT_DIR="./certs"

echo "=================================="
echo "AWS IoT Core Setup"
echo "=================================="
echo ""
echo "Region: $REGION"
echo "Thing Name: $THING_NAME"
echo "Policy Name: $POLICY_NAME"
echo ""

# Create certificates directory
echo "📁 Creating certificates directory..."
mkdir -p "$CERT_DIR"

# Create IoT Thing
echo "🔧 Creating IoT Thing: $THING_NAME..."
if aws iot describe-thing --thing-name "$THING_NAME" --region "$REGION" &> /dev/null; then
    echo "Thing '$THING_NAME' already exists"
else
    aws iot create-thing --thing-name "$THING_NAME" --region "$REGION"
    echo "✅ Thing created successfully"
fi

# Create and download certificates
echo "🔐 Creating certificates and keys..."
CERT_OUTPUT=$(aws iot create-keys-and-certificate \
    --set-as-active \
    --certificate-pem-outfile "$CERT_DIR/device-cert.pem.crt" \
    --public-key-outfile "$CERT_DIR/public-key.pem.key" \
    --private-key-outfile "$CERT_DIR/private-key.pem.key" \
    --region "$REGION")

CERTIFICATE_ARN=$(echo "$CERT_OUTPUT" | grep -o '"certificateArn": "[^"]*"' | cut -d'"' -f4)
CERTIFICATE_ID=$(echo "$CERT_OUTPUT" | grep -o '"certificateId": "[^"]*"' | cut -d'"' -f4)

echo "✅ Certificates created"
echo "Certificate ARN: $CERTIFICATE_ARN"

# Download Amazon Root CA certificate
echo "📥 Downloading Amazon Root CA certificate..."
wget -q -O "$CERT_DIR/AmazonRootCA1.pem" \
    https://www.amazontrust.com/repository/AmazonRootCA1.pem
echo "✅ Root CA downloaded"

# Create IoT Policy
echo "📜 Creating IoT Policy: $POLICY_NAME..."
if aws iot get-policy --policy-name "$POLICY_NAME" --region "$REGION" &> /dev/null; then
    echo "Policy '$POLICY_NAME' already exists"
else
    aws iot create-policy \
        --policy-name "$POLICY_NAME" \
        --policy-document file://iot-policy.json \
        --region "$REGION"
    echo "✅ Policy created successfully"
fi

# Attach policy to certificate
echo "🔗 Attaching policy to certificate..."
aws iot attach-policy \
    --policy-name "$POLICY_NAME" \
    --target "$CERTIFICATE_ARN" \
    --region "$REGION"
echo "✅ Policy attached"

# Attach certificate to Thing
echo "🔗 Attaching certificate to Thing..."
aws iot attach-thing-principal \
    --thing-name "$THING_NAME" \
    --principal "$CERTIFICATE_ARN" \
    --region "$REGION"
echo "✅ Certificate attached to Thing"

# Get IoT endpoint
echo "🌐 Retrieving IoT endpoint..."
IOT_ENDPOINT=$(aws iot describe-endpoint \
    --endpoint-type iot:Data-ATS \
    --region "$REGION" \
    --query 'endpointAddress' \
    --output text)
echo "IoT Endpoint: $IOT_ENDPOINT"

# Create config.json
echo "💾 Creating configuration file..."
cat > config.json <<EOF
{
  "endpoint": "$IOT_ENDPOINT",
  "region": "$REGION",
  "thingName": "$THING_NAME",
  "policyName": "$POLICY_NAME",
  "certificateId": "$CERTIFICATE_ID",
  "certificateArn": "$CERTIFICATE_ARN",
  "certPath": "$CERT_DIR/device-cert.pem.crt",
  "keyPath": "$CERT_DIR/private-key.pem.key",
  "rootCAPath": "$CERT_DIR/AmazonRootCA1.pem",
  "topic": "test/topic"
}
EOF

echo "✅ Configuration saved to config.json"

echo ""
echo "=================================="
echo "✅ AWS IoT Setup Complete!"
echo "=================================="
echo ""
echo "Summary:"
echo "  - Thing Name: $THING_NAME"
echo "  - Certificate ID: $CERTIFICATE_ID"
echo "  - IoT Endpoint: $IOT_ENDPOINT"
echo "  - Certificates stored in: $CERT_DIR/"
echo ""
echo "Next steps:"
echo "1. Setup C++ SDK: ./setup-cpp-sdk.sh"
echo "2. Build applications: cd build && cmake .. && make"
echo "3. Test MQTT: ./build/mqtt-subscriber & ./build/mqtt-publisher"
echo ""
