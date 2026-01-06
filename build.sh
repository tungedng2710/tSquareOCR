#!/bin/bash

# Build script for Qwen3-VL Document Parser API Docker container

set -e  # Exit on error

echo "================================================"
echo "Building Qwen3-VL Document Parser Docker Image"
echo "================================================"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if lora-checkpoint-grpo exists
if [ ! -d "lora-checkpoint-grpo" ]; then
    echo "Error: lora-checkpoint-grpo directory not found!"
    echo "Please ensure the LoRA checkpoint is present in the submission directory."
    exit 1
fi

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed!"
    exit 1
fi

# Check if nvidia-docker is available
if ! docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
    echo "Warning: NVIDIA Docker runtime not available or no GPU detected"
    echo "This container requires GPU support to run properly"
fi

# Build the Docker image
echo ""
echo "Building Docker image..."
docker build -t tungedng2710/qwen3vl-document-parser:latest .

if [ $? -eq 0 ]; then
    echo ""
    echo "================================================"
    echo "✓ Docker image built successfully!"
    echo "================================================"
    echo ""
    echo "To run the container:"
    echo "  docker-compose up -d"
    echo ""
    echo "Or using Docker CLI:"
    echo "  docker run -d --gpus all -p 8000:8000 tungedng2710/qwen3vl-document-parser:latest"
    echo ""
    echo "To test the API:"
    echo "  curl http://localhost:8000/"
    echo "================================================"
else
    echo ""
    echo "================================================"
    echo "✗ Docker build failed!"
    echo "================================================"
    exit 1
fi
