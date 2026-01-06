# Use official NVIDIA CUDA base image with Python
FROM nvidia/cuda:12.1.0-cudnn8-runtime-ubuntu22.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    CUDA_HOME=/usr/local/cuda

# Install system dependencies
RUN apt-get update && apt-get install -y \
    python3.10 \
    python3-pip \
    poppler-utils \
    libgl1-mesa-glx \
    libglib2.0-0 \
    git \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create a symlink for python
RUN ln -sf /usr/bin/python3.10 /usr/bin/python

# Set working directory
WORKDIR /app

# Copy requirements first for better caching
COPY requirements.txt .

# Install Python dependencies
RUN pip install --upgrade pip setuptools wheel && \
    pip install -r requirements.txt

# Copy application code
COPY api_vllm.py .
COPY custom_logits_processor.py .
# Copy LoRA checkpoint
COPY lora-checkpoint-grpo/ ./lora-checkpoint-grpo/

# Set environment variables for model paths
ENV MODEL_PATH="Qwen/Qwen3-VL-8B-Instruct" \
    LORA_PATH="/app/lora-checkpoint-grpo" \
    HOST="0.0.0.0" \
    PORT="8000" \
    TENSOR_PARALLEL_SIZE="1"

# Expose the API port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
    CMD curl -f http://localhost:8000/ || exit 1

# Run the API using shell form to allow environment variable expansion
CMD python api_vllm.py \
    --model-path "$MODEL_PATH" \
    --lora-path "$LORA_PATH" \
    --host "$HOST" \
    --port "$PORT" \
    --tensor-parallel-size "$TENSOR_PARALLEL_SIZE"
