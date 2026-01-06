#!/usr/bin/env python3
"""
Example client for testing the Qwen3-VL Document Parser API

Usage:
    python test_client.py <file_path>
    python test_client.py document.pdf
    python test_client.py image.png
"""

import sys
import requests
import json
from pathlib import Path


def parse_document(file_path: str, api_url: str = "http://localhost:8000"):
    """
    Send a document to the API for parsing.
    
    Args:
        file_path: Path to the PDF or image file
        api_url: Base URL of the API (default: http://localhost:8000)
    
    Returns:
        dict: API response
    """
    file_path = Path(file_path)
    
    # Check if file exists
    if not file_path.exists():
        print(f"Error: File not found: {file_path}")
        return None
    
    # Check file extension
    allowed_extensions = ['.pdf', '.png', '.jpg', '.jpeg']
    if file_path.suffix.lower() not in allowed_extensions:
        print(f"Error: Unsupported file type. Allowed: {', '.join(allowed_extensions)}")
        return None
    
    print(f"Sending file to API: {file_path}")
    print(f"API URL: {api_url}/parse")
    
    try:
        # Open and send the file
        with open(file_path, 'rb') as f:
            files = {'file': (file_path.name, f, 'application/octet-stream')}
            response = requests.post(
                f"{api_url}/parse",
                files=files,
                timeout=300  # 5 minute timeout
            )
        
        # Parse response
        result = response.json()
        
        print(f"\nStatus Code: {response.status_code}")
        print(f"Response Status: {result.get('status')}")
        
        if result.get('status') == 'success':
            markdown = result.get('markdown', '')
            print(f"\n{'='*60}")
            print("Extracted Content:")
            print('='*60)
            print(markdown)
            print('='*60)
            
            # Save to file
            output_file = file_path.with_suffix('.md')
            output_file.write_text(markdown)
            print(f"\n✓ Markdown saved to: {output_file}")
            
        else:
            error_msg = result.get('message', 'Unknown error')
            print(f"\n✗ Error: {error_msg}")
        
        return result
    
    except requests.exceptions.Timeout:
        print("✗ Error: Request timed out (processing took too long)")
        return None
    except requests.exceptions.ConnectionError:
        print("✗ Error: Could not connect to API. Is the container running?")
        print("  Try: docker-compose up -d")
        return None
    except Exception as e:
        print(f"✗ Error: {str(e)}")
        return None


def check_api_health(api_url: str = "http://localhost:8000"):
    """Check if the API is running and healthy."""
    try:
        response = requests.get(f"{api_url}/", timeout=5)
        result = response.json()
        
        print(f"API Status: {result.get('status')}")
        print(f"Model: {result.get('model')}")
        print(f"LoRA Adapter: {result.get('lora_adapter')}")
        print(f"Message: {result.get('message')}")
        
        return result.get('status') == 'running'
    except Exception as e:
        print(f"✗ API health check failed: {str(e)}")
        return False


def main():
    """Main entry point."""
    if len(sys.argv) < 2:
        print("Usage: python test_client.py <file_path> [api_url]")
        print("\nExamples:")
        print("  python test_client.py document.pdf")
        print("  python test_client.py image.png")
        print("  python test_client.py document.pdf http://192.168.1.100:8000")
        sys.exit(1)
    
    file_path = sys.argv[1]
    api_url = sys.argv[2] if len(sys.argv) > 2 else "http://localhost:8000"
    
    # First, check API health
    print("Checking API health...")
    if not check_api_health(api_url):
        print("\n✗ API is not running or not healthy!")
        print("Please ensure the container is running: docker-compose up -d")
        sys.exit(1)
    
    print("\n" + "="*60)
    
    # Parse the document
    result = parse_document(file_path, api_url)
    
    if result and result.get('status') == 'success':
        sys.exit(0)
    else:
        sys.exit(1)


if __name__ == "__main__":
    main()
