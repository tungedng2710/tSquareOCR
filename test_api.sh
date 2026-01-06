#!/bin/bash

# Test script for Qwen3-VL Document Parser API

set -e  # Exit on error

API_URL="${API_URL:-http://localhost:9899}"
TIMEOUT=300  # 5 minutes timeout for startup

echo "================================================"
echo "Testing Qwen3-VL Document Parser API"
echo "================================================"
echo "API URL: $API_URL"
echo ""

# Function to check if API is ready
check_api_ready() {
    curl -s -f "$API_URL/" > /dev/null 2>&1
    return $?
}

# Wait for API to be ready
echo "Waiting for API to be ready..."
SECONDS=0
while [ $SECONDS -lt $TIMEOUT ]; do
    if check_api_ready; then
        echo "✓ API is ready! (took ${SECONDS}s)"
        break
    fi
    
    if [ $((SECONDS % 10)) -eq 0 ]; then
        echo "  Still waiting... (${SECONDS}s elapsed)"
    fi
    
    sleep 2
done

if [ $SECONDS -ge $TIMEOUT ]; then
    echo "✗ API failed to start within ${TIMEOUT}s"
    exit 1
fi

echo ""
echo "------------------------------------------------"
echo "Test 1: Health Check"
echo "------------------------------------------------"

response=$(curl -s "$API_URL/")
echo "$response" | python3 -m json.tool

if echo "$response" | grep -q '"status": "running"'; then
    echo "✓ Health check passed"
else
    echo "✗ Health check failed"
    exit 1
fi

echo ""
echo "------------------------------------------------"
echo "Test 2: Parse Endpoint (with sample image)"
echo "------------------------------------------------"

# Create a simple test image if none exists
if [ ! -f "test_image.png" ]; then
    echo "Creating a test image..."
    python3 << 'EOF'
from PIL import Image, ImageDraw, ImageFont
import os

# Create a simple test document image
img = Image.new('RGB', (800, 600), color='white')
draw = ImageDraw.Draw(img)

# Add some text
draw.text((50, 50), "Test Document", fill='black')
draw.text((50, 100), "This is a sample document for testing.", fill='black')
draw.text((50, 150), "Date: 2026-01-05", fill='black')

# Save the image
img.save('test_image.png')
print("✓ Test image created: test_image.png")
EOF
fi

# Test parsing the image
if [ -f "test_image.png" ]; then
    echo "Sending test_image.png to /parse endpoint..."
    response=$(curl -s -X POST "$API_URL/parse" \
        -F "file=@test_image.png" \
        -H "Accept: application/json")
    
    echo "$response" | python3 -m json.tool
    
    if echo "$response" | grep -q '"status": "success"'; then
        echo "✓ Parse test passed"
        
        # Extract and display markdown content
        markdown=$(echo "$response" | python3 -c "import sys, json; print(json.load(sys.stdin).get('markdown', '')[:200])")
        echo ""
        echo "Extracted content (first 200 chars):"
        echo "$markdown"
    else
        echo "✗ Parse test failed"
        exit 1
    fi
else
    echo "⚠ No test image available, skipping parse test"
fi

echo ""
echo "================================================"
echo "✓ All tests passed!"
echo "================================================"
echo ""
echo "API is ready to use at: $API_URL"
echo ""
echo "Example usage:"
echo "  curl -X POST $API_URL/parse -F \"file=@your_document.pdf\""
echo "================================================"
