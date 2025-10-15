#!/bin/bash

# Build script for Telegraf FritzBox monitoring Docker image
set -e

# Configuration
REGISTRY="docker.wumato.de"  # Replace with your registry
IMAGE_NAME="telegraf-fritzbox"
VERSION=${1:-latest}
FULL_IMAGE_TAG="${REGISTRY}/${IMAGE_NAME}:${VERSION}"

echo "Building Docker image: ${FULL_IMAGE_TAG}"

# Build the image
docker build -t "${IMAGE_NAME}:${VERSION}" -t "${FULL_IMAGE_TAG}" .

echo "Image built successfully!"
echo "Local tag: ${IMAGE_NAME}:${VERSION}"
echo "Registry tag: ${FULL_IMAGE_TAG}"

# Test the image
echo "Testing the image..."
docker run --rm "${IMAGE_NAME}:${VERSION}" python3 /opt/telegraf_fritzbox/telegraf_fritzbox.py --help

# Optionally push to registry
read -p "Do you want to push to registry? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Pushing to registry..."
    docker push "${FULL_IMAGE_TAG}"
    echo "Image pushed successfully!"
    
    echo ""
    echo "To deploy to K3s, update the image in k8s-deployment.yaml:"
    echo "    image: ${FULL_IMAGE_TAG}"
fi

echo ""
echo "Build complete!"
echo ""
echo "Next steps:"
echo "1. Update the secrets in k8s-deployment.yaml with your actual values"
echo "2. Update the INFLUX_URL to point to your InfluxDB instance"
echo "3. Deploy with: kubectl apply -f k8s-deployment.yaml"