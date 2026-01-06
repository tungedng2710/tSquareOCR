# Qwen3-VL Document Parser - Docker Submission Summary

## What Has Been Created

This submission provides a fully Dockerized document parsing API using Qwen3-VL-8B-Instruct with a custom LoRA adapter, running on vLLM backend.

## File Structure

```
submission/
├── api_vllm.py                    # FastAPI application with /parse endpoint
├── Dockerfile                     # Docker container definition
├── docker-compose.yml             # Docker Compose configuration
├── requirements.txt               # Python dependencies
├── .dockerignore                  # Docker build exclusions
│
├── build.sh                       # Build script
├── test_api.sh                    # API testing script
├── start_api.sh                   # Legacy startup script
│
├── README.md                      # Main documentation
├── DEPLOYMENT.md                  # Detailed deployment guide
│
└── lora-checkpoint-grpo/          # LoRA adapter checkpoint
    ├── adapter_config.json
    ├── adapter_model.safetensors
    └── ... (tokenizer and config files)
```

## Key Features Implemented

### ✅ API Specification Compliance

The API meets all requirements:

1. **Endpoint**: POST `/parse`
2. **Input**: PDF or image files (png, jpg, jpeg) via multipart/form-data
3. **Output**: JSON response with success/error status
4. **Success Response**:
   ```json
   {
     "status": "success",
     "markdown": "..."
   }
   ```
5. **Error Response**:
   ```json
   {
     "status": "error",
     "message": "..."
   }
   ```
6. **Markdown Format**: 
   - Preserves original text reading order
   - Tables in HTML format
   - Proper handling of special characters

### ✅ Docker Configuration

1. **Base Image**: NVIDIA CUDA 12.1 with Ubuntu 22.04
2. **GPU Support**: Configured for NVIDIA GPUs
3. **Port**: Exposes port 8000
4. **Health Check**: Automatic health monitoring
5. **Environment Variables**: Configurable via env vars or docker-compose

### ✅ Model Configuration

1. **Base Model**: Qwen/Qwen3-VL-8B-Instruct (auto-downloaded from HuggingFace)
2. **LoRA Adapter**: Included in `lora-checkpoint-grpo/`
3. **Backend**: vLLM for optimized inference
4. **GPU Memory**: Optimized for 16GB+ VRAM

## Quick Start

### 1. Build the Container
```bash
cd submission/
./build.sh
```

### 2. Run the Container
```bash
docker-compose up -d
```

### 3. Test the API
```bash
# Wait for model to load (30-60 seconds)
sleep 60

# Run tests
./test_api.sh

# Or manually test
curl http://localhost:8000/
```

### 4. Use the API
```bash
# Parse an image
curl -X POST http://localhost:8000/parse \
  -F "file=@document.png"

# Parse a PDF
curl -X POST http://localhost:8000/parse \
  -F "file=@document.pdf"
```

## System Requirements

### Hardware
- NVIDIA GPU with 16GB+ VRAM (RTX 3090, RTX 4090, A100, etc.)
- 32GB+ system RAM recommended
- 50GB+ free disk space

### Software
- Docker 20.10+
- NVIDIA Container Toolkit
- CUDA 12.1 compatible drivers (driver version 525+)

### Installation Check
```bash
# Verify Docker
docker --version

# Verify NVIDIA Docker
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi

# Verify GPU
nvidia-smi
```

## Configuration

### Default Settings
- **Model**: Qwen/Qwen3-VL-8B-Instruct
- **LoRA**: /app/lora-checkpoint-grpo
- **Port**: 8000
- **Host**: 0.0.0.0
- **GPU**: Single GPU (CUDA_VISIBLE_DEVICES=0)

### Customization
Edit `docker-compose.yml` to customize:
```yaml
environment:
  - MODEL_PATH=Qwen/Qwen3-VL-8B-Instruct
  - LORA_PATH=/app/lora-checkpoint-grpo
  - PORT=8000
  - TENSOR_PARALLEL_SIZE=1
  - CUDA_VISIBLE_DEVICES=0
```

### Multi-GPU Setup
For 2+ GPUs:
```yaml
environment:
  - TENSOR_PARALLEL_SIZE=2
  - CUDA_VISIBLE_DEVICES=0,1
```

## Performance

### Expected Performance (Single GPU)
- **Image**: 5-15 seconds per page
- **PDF**: 5-15 seconds per page
- **Startup**: 30-60 seconds (model loading)
- **Memory**: 12-16GB GPU VRAM

### Optimization Tips
1. Use multiple GPUs with tensor parallelism
2. Adjust `gpu_memory_utilization` in api_vllm.py
3. Pre-download model to cache
4. Use SSD for Docker storage

## API Documentation

### Health Check Endpoint
```bash
GET /
```
Returns API status and model information.

### Parse Endpoint
```bash
POST /parse
Content-Type: multipart/form-data

Body:
  file: [PDF or image file]
```

**Supported Formats**:
- PDF: `.pdf`
- Images: `.png`, `.jpg`, `.jpeg`

**Response Format**:
```json
{
  "status": "success|error",
  "markdown": "...",      // On success
  "message": "..."        // On error
}
```

### Markdown Output Format

The API returns markdown with:
- Text blocks preserving original reading order
- Tables in HTML `<table>` format
- Checkboxes as `[ ]` (empty) or `[x]` (checked)
- Special symbols as HTML entities (`&copy;`, `&reg;`, etc.)

## Troubleshooting

### Container Won't Start
```bash
# Check logs
docker logs qwen3vl-api

# Verify GPU
nvidia-smi

# Check port availability
lsof -i :8000
```

### Out of Memory
```bash
# Reduce GPU memory usage
# Edit api_vllm.py:
"gpu_memory_utilization": 0.7

# Or use multiple GPUs
docker-compose down
# Edit docker-compose.yml
docker-compose up -d
```

### Slow First Request
- First request triggers model loading (30-60s)
- Wait for health check to pass
- Subsequent requests are fast

### Model Download Issues
```bash
# Pre-download model
docker run --rm -it \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  qwen3vl-document-parser:latest \
  python -c "from transformers import AutoTokenizer; AutoTokenizer.from_pretrained('Qwen/Qwen3-VL-8B-Instruct')"
```

## Deployment Checklist

- [ ] Docker and NVIDIA Container Toolkit installed
- [ ] GPU available and working (verify with `nvidia-smi`)
- [ ] Port 8000 available (or change in docker-compose.yml)
- [ ] Sufficient disk space (50GB+)
- [ ] LoRA checkpoint present in `lora-checkpoint-grpo/`
- [ ] Build script executed: `./build.sh`
- [ ] Container running: `docker-compose up -d`
- [ ] Health check passing: `curl http://localhost:8000/`
- [ ] Test completed: `./test_api.sh`

## Production Deployment

For production use:
1. Deploy behind HTTPS reverse proxy (nginx/traefik)
2. Implement rate limiting
3. Add authentication middleware
4. Enable monitoring and logging
5. Set up backup procedures
6. Configure auto-restart policies

See [DEPLOYMENT.md](DEPLOYMENT.md) for detailed production deployment guide.

## Support

### Common Commands
```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# View logs
docker-compose logs -f

# Restart
docker-compose restart

# Rebuild
./build.sh && docker-compose up -d
```

### Log Files
```bash
# Real-time logs
docker-compose logs -f

# Last 100 lines
docker logs qwen3vl-api --tail 100

# Follow new logs only
docker logs qwen3vl-api --follow
```

### Health Monitoring
```bash
# API health
curl http://localhost:8000/

# Container health
docker ps | grep qwen3vl

# GPU usage
docker exec qwen3vl-api nvidia-smi
```

## What's Included

1. ✅ Complete Docker setup with CUDA support
2. ✅ FastAPI application with `/parse` endpoint
3. ✅ vLLM backend with Qwen3-VL-8B-Instruct
4. ✅ LoRA adapter integration
5. ✅ PDF and image processing support
6. ✅ Proper error handling and validation
7. ✅ Health check and monitoring
8. ✅ Docker Compose for easy deployment
9. ✅ Build and test scripts
10. ✅ Comprehensive documentation

## Next Steps

1. Build the container: `./build.sh`
2. Start the service: `docker-compose up -d`
3. Wait for model loading: ~60 seconds
4. Test the API: `./test_api.sh`
5. Start processing documents!

## License

- Qwen3-VL: Tongyi Qianwen License
- vLLM: Apache 2.0
- FastAPI: MIT
- Custom code: Your license

---

**Note**: First run will download the base model (~16GB) from HuggingFace. Subsequent runs use the cached model from `~/.cache/huggingface`.
