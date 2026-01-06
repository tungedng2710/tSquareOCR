# Deployment Guide - Qwen3-VL Document Parser API

## Quick Start Guide

### Step 1: Prerequisites Check

Ensure you have:
```bash
# Check Docker installation
docker --version

# Check NVIDIA Docker runtime
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi

# Check GPU availability
nvidia-smi
```

### Step 2: Build the Docker Image

```bash
cd /root/tungn197/license_plate_recognition/services/Qwen3-VL/submission
./build.sh
```

Or manually:
```bash
docker build -t qwen3vl-document-parser:latest .
```

### Step 3: Run the Container

**Option A: Using Docker Compose (Recommended)**
```bash
docker-compose up -d
```

**Option B: Using Docker CLI**
```bash
docker run -d \
  --name qwen3vl-api \
  --gpus all \
  -p 8000:8000 \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  -e MODEL_PATH="Qwen/Qwen3-VL-8B-Instruct" \
  -e LORA_PATH="/app/lora-checkpoint-grpo" \
  -e CUDA_VISIBLE_DEVICES=0 \
  qwen3vl-document-parser:latest
```

### Step 4: Verify Deployment

```bash
# Wait for the model to load (30-60 seconds)
sleep 60

# Run the test script
./test_api.sh

# Or manually test
curl http://localhost:8000/
```

### Step 5: Test with a Document

```bash
# Test with an image
curl -X POST http://localhost:8000/parse \
  -F "file=@/path/to/document.png" \
  -o response.json

# Test with a PDF
curl -X POST http://localhost:8000/parse \
  -F "file=@/path/to/document.pdf" \
  -o response.json

# View the result
cat response.json | python3 -m json.tool
```

## Configuration Options

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MODEL_PATH` | `Qwen/Qwen3-VL-8B-Instruct` | Base model path/ID |
| `LORA_PATH` | `/app/lora-checkpoint-grpo` | LoRA adapter path |
| `HOST` | `0.0.0.0` | API host |
| `PORT` | `8000` | API port |
| `TENSOR_PARALLEL_SIZE` | `1` | Number of GPUs |
| `CUDA_VISIBLE_DEVICES` | `0` | GPU device IDs |

### Multi-GPU Setup

For 2 GPUs:
```bash
docker run -d \
  --name qwen3vl-api \
  --gpus all \
  -p 8000:8000 \
  -e TENSOR_PARALLEL_SIZE=2 \
  -e CUDA_VISIBLE_DEVICES=0,1 \
  qwen3vl-document-parser:latest
```

Update docker-compose.yml:
```yaml
environment:
  - TENSOR_PARALLEL_SIZE=2
  - CUDA_VISIBLE_DEVICES=0,1
```

## Monitoring

### View Logs
```bash
# Docker Compose
docker-compose logs -f

# Docker CLI
docker logs -f qwen3vl-api
```

### Check Container Status
```bash
# Docker Compose
docker-compose ps

# Docker CLI
docker ps | grep qwen3vl
```

### Check GPU Usage
```bash
# From host
nvidia-smi

# From container
docker exec qwen3vl-api nvidia-smi
```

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

## Troubleshooting

### Issue: Container Fails to Start

**Check Docker logs:**
```bash
docker logs qwen3vl-api
```

**Common causes:**
1. GPU not available: Verify `nvidia-smi` works
2. Insufficient memory: Check GPU memory with `nvidia-smi`
3. Port already in use: Change port mapping `-p 8001:8000`

### Issue: Model Loading Timeout

**Solution:** Increase startup timeout and wait longer
- First run downloads the model (~16GB)
- Subsequent runs use cached model
- Can take 2-5 minutes on first startup

**Pre-download model:**
```bash
docker run --rm -it \
  --gpus all \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  qwen3vl-document-parser:latest \
  python -c "from transformers import AutoTokenizer; AutoTokenizer.from_pretrained('Qwen/Qwen3-VL-8B-Instruct')"
```

### Issue: Out of Memory (OOM)

**Solutions:**
1. Reduce GPU memory utilization in api_vllm.py:
   ```python
   "gpu_memory_utilization": 0.7  # Reduce from 0.9
   ```

2. Use smaller max_model_len:
   ```python
   "max_model_len": 8192  # Reduce from 16384
   ```

3. Use multiple GPUs with tensor parallelism:
   ```bash
   -e TENSOR_PARALLEL_SIZE=2
   ```

### Issue: Slow Inference

**Optimizations:**
1. Ensure GPU is being used: Check logs for "GPU detected"
2. Use tensor parallelism for multi-GPU
3. Adjust sampling parameters for speed vs quality
4. Use FP16 instead of BF16 if supported:
   ```python
   "dtype": "float16"
   ```

### Issue: API Returns Errors

**Check request format:**
```bash
# Correct format
curl -X POST http://localhost:8000/parse \
  -H "Accept: application/json" \
  -F "file=@document.pdf"

# View detailed error
docker logs qwen3vl-api --tail 100
```

## Production Deployment

### Using Nginx Reverse Proxy

```nginx
server {
    listen 80;
    server_name api.yourdomain.com;
    
    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        client_max_body_size 100M;  # Allow large PDFs
        proxy_read_timeout 300s;     # Allow long processing times
    }
}
```

### Using Docker Swarm

```bash
# Initialize swarm
docker swarm init

# Deploy stack
docker stack deploy -c docker-compose.yml qwen3vl
```

### Using Kubernetes

See `kubernetes-deployment.yaml` for full configuration.

Basic deployment:
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qwen3vl-api
spec:
  replicas: 1
  template:
    spec:
      containers:
      - name: api
        image: qwen3vl-document-parser:latest
        resources:
          limits:
            nvidia.com/gpu: 1
        ports:
        - containerPort: 8000
```

### Security Best Practices

1. **Use HTTPS**: Deploy behind reverse proxy with SSL
2. **Rate Limiting**: Implement request rate limits
3. **Authentication**: Add API key authentication
4. **Input Validation**: Already implemented in API
5. **Resource Limits**: Set container memory/CPU limits

### Backup and Recovery

**Backup LoRA checkpoint:**
```bash
docker cp qwen3vl-api:/app/lora-checkpoint-grpo ./backup/
```

**Restore from backup:**
```bash
docker cp ./backup/lora-checkpoint-grpo qwen3vl-api:/app/
docker restart qwen3vl-api
```

## Performance Benchmarks

Typical performance (single GPU, 8B model):
- **Image processing**: 5-15 seconds per page
- **PDF processing**: 5-15 seconds per page
- **Startup time**: 30-60 seconds (cold start with download)
- **Memory usage**: 12-16GB GPU VRAM

## Maintenance

### Update LoRA Checkpoint
```bash
# Stop container
docker-compose down

# Replace checkpoint
cp -r /path/to/new/checkpoint ./lora-checkpoint-grpo/

# Rebuild and restart
./build.sh
docker-compose up -d
```

### Update Base Model
```bash
# Edit Dockerfile or docker-compose.yml
# Change MODEL_PATH to new model

# Rebuild
docker-compose build
docker-compose up -d
```

### Clean Up
```bash
# Stop and remove container
docker-compose down

# Remove image
docker rmi qwen3vl-document-parser:latest

# Clean up volumes
docker volume prune
```

## Support

For additional help:
1. Check logs: `docker logs qwen3vl-api`
2. Verify GPU: `nvidia-smi`
3. Test API: `curl http://localhost:8000/`
4. Run test script: `./test_api.sh`
