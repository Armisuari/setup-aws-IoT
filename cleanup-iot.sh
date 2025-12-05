#!/bin/bash

# AWS IoT Cleanup Script
# Removes all AWS IoT resources and local files

set -e

REGION="ap-southeast-1"
CONFIG_FILE="config.json"

echo "=================================="
echo "AWS IoT Cleanup"
echo "=================================="
echo ""

# Check if config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    echo "⚠️  Warning: config.json not found"
    echo "Cannot automatically determine resources to clean up"
    echo "Please provide Thing name manually or check AWS Console"
    exit 1
fi

# Load configuration
echo "📖 Loading configuration from $CONFIG_FILE..."
THING_NAME=$(grep -o '"thingName": "[^"]*"' "$CONFIG_FILE" | cut -d'"' -f4)
POLICY_NAME=$(grep -o '"policyName": "[^"]*"' "$CONFIG_FILE" | cut -d'"' -f4)
CERTIFICATE_ARN=$(grep -o '"certificateArn": "[^"]*"' "$CONFIG_FILE" | cut -d'"' -f4)

echo "Thing Name: $THING_NAME"
echo "Policy Name: $POLICY_NAME"
echo "Certificate ARN: $CERTIFICATE_ARN"
echo ""

# Confirm deletion
read -p "⚠️  This will DELETE all AWS IoT resources. Continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Cleanup cancelled"
    exit 0
fi

echo ""

# Detach certificate from Thing
echo "🔗 Detaching certificate from Thing..."
aws iot detach-thing-principal \
    --thing-name "$THING_NAME" \
    --principal "$CERTIFICATE_ARN" \
    --region "$REGION" 2>/dev/null || echo "  Already detached or not found"

# Detach policy from certificate
echo "🔗 Detaching policy from certificate..."
aws iot detach-policy \
    --policy-name "$POLICY_NAME" \
    --target "$CERTIFICATE_ARN" \
    --region "$REGION" 2>/dev/null || echo "  Already detached or not found"

# Deactivate and delete certificate
echo "🔐 Deactivating and deleting certificate..."
CERTIFICATE_ID=$(grep -o '"certificateId": "[^"]*"' "$CONFIG_FILE" | cut -d'"' -f4)
aws iot update-certificate \
    --certificate-id "$CERTIFICATE_ID" \
    --new-status INACTIVE \
    --region "$REGION" 2>/dev/null || echo "  Already inactive or not found"

aws iot delete-certificate \
    --certificate-id "$CERTIFICATE_ID" \
    --region "$REGION" 2>/dev/null || echo "  Already deleted or not found"

# Delete policy
echo "📜 Deleting policy..."
aws iot delete-policy \
    --policy-name "$POLICY_NAME" \
    --region "$REGION" 2>/dev/null || echo "  Already deleted or not found"

# Delete Thing
echo "🔧 Deleting Thing..."
aws iot delete-thing \
    --thing-name "$THING_NAME" \
    --region "$REGION" 2>/dev/null || echo "  Already deleted or not found"

# Remove local files
echo ""
echo "🗑️  Removing local files..."
rm -rf certs/
rm -f config.json

echo ""
echo "=================================="
echo "✅ Cleanup Complete!"
echo "=================================="
echo ""
echo "All AWS IoT resources have been removed."
echo "Local certificates and configuration deleted."
echo ""
