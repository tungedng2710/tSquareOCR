# Qwen3-VL Document Parser API - Docker Submission

This Docker container packages the Qwen3-VL document parser API with vLLM backend and LoRA adapter for high-performance document parsing.

## Overview

The API provides a `/parse` endpoint that accepts PDF or image files and returns structured markdown with tables in HTML format.

### Key Features
- **Base Model**: Qwen3-VL-8B-Instruct
- **LoRA Adapter**: Custom fine-tuned adapter for document parsing
- **Backend**: vLLM for optimized inference
- **GPU Support**: CUDA-enabled for high-performance processing

## API Specification

### Endpoint: `/parse`
- **Method**: POST
- **Content-Type**: multipart/form-data
- **Input**: PDF or image file (png, jpg, jpeg)
- **Output**: JSON response

#### Success Response
```json
{
  "status": "success",
  "markdown": "...[extracted content]..."
}
```

#### Error Response
```json
{
  "status": "error",
  "message": "...[error description]..."
}
```

### Markdown Format
- Preserves original text reading order
- Tables are represented in HTML format (`<table>` tags)
- Checkboxes: `[ ]` for empty, `[x]` for checked
- Special symbols converted to HTML entities (e.g., `&copy;`, `&reg;`)

## Quick Start

### Prerequisites
- Docker with NVIDIA Container Toolkit installed
- NVIDIA GPU with at least 16GB VRAM (for 8B model)
- CUDA 12.1 or compatible

### Using Docker Compose (Recommended)

```bash
# Build and start the container
docker-compose up -d

# View logs
docker-compose logs -f

# Stop the container
docker-compose down
```

### Using Docker CLI

```bash
# Build the image
docker build -t qwen3vl-document-parser:latest .

# Run the container
docker run -d \
  --name qwen3vl-api \
  --gpus all \
  -p 8000:8000 \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  qwen3vl-document-parser:latest

# View logs
docker logs -f qwen3vl-api

# Stop the container
docker stop qwen3vl-api
docker rm qwen3vl-api
```

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MODEL_PATH` | `Qwen/Qwen3-VL-8B-Instruct` | HuggingFace model ID or local path |
| `LORA_PATH` | `/app/lora-checkpoint-grpo` | Path to LoRA adapter checkpoint |
| `HOST` | `0.0.0.0` | API server host |
| `PORT` | `8000` | API server port |
| `TENSOR_PARALLEL_SIZE` | `1` | Number of GPUs for tensor parallelism |
| `CUDA_VISIBLE_DEVICES` | `0` | GPU device IDs to use |

### Customizing Configuration

Edit `docker-compose.yml` to modify environment variables:

```yaml
environment:
  - MODEL_PATH=Qwen/Qwen3-VL-8B-Instruct
  - LORA_PATH=/app/lora-checkpoint-grpo
  - PORT=8000
  - TENSOR_PARALLEL_SIZE=1
  - CUDA_VISIBLE_DEVICES=0
```

## Testing the API

### Health Check
```bash
curl http://localhost:8000/
```

Expected response:
```json
{
  "status": "running",
  "model": "Qwen/Qwen3-VL-8B-Instruct",
  "lora_adapter": "/app/lora-checkpoint-grpo",
  "message": "Qwen3-VL Document Parser API is running"
}
```

### Parse an Image
```bash
curl -X POST http://localhost:8000/parse \
  -F "file=@/path/to/document.png"
```

### Parse a PDF
```bash
curl -X POST http://localhost:8000/parse \
  -F "file=@/path/to/document.pdf"
```

### Example with Python
```python
import requests

url = "http://localhost:8000/parse"
files = {"file": open("document.pdf", "rb")}
response = requests.post(url, files=files)

result = response.json()
if result["status"] == "success":
    print(result["markdown"])
else:
    print(f"Error: {result['message']}")
```

## Performance Optimization

### Multi-GPU Setup
For multiple GPUs, set `TENSOR_PARALLEL_SIZE`:

```bash
docker run -d \
  --gpus all \
  -e TENSOR_PARALLEL_SIZE=2 \
  -e CUDA_VISIBLE_DEVICES=0,1 \
  -p 8000:8000 \
  qwen3vl-document-parser:latest
```

### Memory Management
Adjust GPU memory utilization in `api_vllm.py`:
```python
"gpu_memory_utilization": 0.9  # 90% of available GPU memory
```

## Troubleshooting

### Container Fails to Start
1. Check GPU availability: `nvidia-smi`
2. Verify NVIDIA Container Toolkit: `docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi`
3. Check logs: `docker logs qwen3vl-api`

### Out of Memory Errors
- Reduce `gpu_memory_utilization` in the code
- Use smaller batch sizes
- Enable tensor parallelism across multiple GPUs

### Model Download Issues
- Ensure internet connectivity
- Set HuggingFace token if needed: `-e HF_TOKEN=your_token`
- Pre-download models and mount them: `-v /path/to/models:/models`

### Slow First Request
- First request triggers model loading and may take 30-60 seconds
- Health check endpoint starts returning success once model is loaded

## File Structure

```
submission/
├── Dockerfile              # Container definition
├── docker-compose.yml      # Docker Compose configuration
├── requirements.txt        # Python dependencies
├── api_vllm.py            # FastAPI application
├── .dockerignore          # Docker build exclusions
├── README.md              # This file
└── lora-checkpoint-grpo/  # LoRA adapter checkpoint
    ├── adapter_config.json
    ├── adapter_model.safetensors
    └── ...
```

## Production Deployment

### Scaling
Use a reverse proxy (nginx) or load balancer for multiple instances:

```yaml
# docker-compose.yml with multiple replicas
services:
  qwen3vl-api:
    deploy:
      replicas: 3
      resources:
        reservations:
          devices:
            - capabilities: [gpu]
```

### Monitoring
- Health check endpoint: `GET /`
- Logs: `docker logs qwen3vl-api`
- Container stats: `docker stats qwen3vl-api`

### Security
- Run behind HTTPS proxy (e.g., nginx with SSL)
- Implement rate limiting
- Add authentication middleware if needed

## License

This submission includes:
- Qwen3-VL model (check HuggingFace license)
- vLLM (Apache 2.0)
- Custom LoRA adapter (your license)

## Support

For issues or questions:
1. Check logs: `docker logs qwen3vl-api`
2. Verify GPU: `nvidia-smi`
3. Test API: `curl http://localhost:8000/`
