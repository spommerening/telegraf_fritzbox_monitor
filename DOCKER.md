# Docker Deployment Guide for Telegraf FritzBox Monitor

This guide explains how to deploy the Telegraf FritzBox monitoring solution using Docker and Kubernetes (K3s).

## 🐳 Docker Image Features

- **Multi-stage build** for minimal image size (~150MB)
- **Alpine-based** Telegraf with Python 3.11
- **Non-root user** execution for security
- **Health checks** included
- **Persistent storage** for SQLite database (phone call tracking)
- **Environment variable** configuration
- **InfluxDB v2** optimized configuration

## 🚀 Quick Start

### 1. Build the Image

```bash
# Build locally
./build.sh

# Or build manually
docker build -t telegraf-fritzbox .
```

### 2. Test with Docker Compose

```bash
# Copy and edit environment variables
cp docker-compose.yml docker-compose.local.yml

# Edit docker-compose.local.yml with your settings:
# - INFLUX_URL, INFLUX_TOKEN, INFLUX_ORG
# - FRITZBOX_IP, FRITZBOX_USERNAME, FRITZBOX_PASSWORD

# Start the stack
docker-compose -f docker-compose.local.yml up -d
```

### 3. Deploy to K3s

```bash
# 1. Update k8s-deployment.yaml with your settings:
#    - Image registry and tag
#    - InfluxDB connection details
#    - FritzBox credentials

# 2. Deploy to cluster
kubectl apply -f k8s-deployment.yaml

# 3. Check deployment status
kubectl get pods -n monitoring
kubectl logs -f deployment/telegraf-fritzbox -n monitoring
```

## 🔧 Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `INFLUX_URL` | - | InfluxDB v2 URL (e.g., `http://influxdb:8086`) |
| `INFLUX_TOKEN` | - | InfluxDB v2 authentication token |
| `INFLUX_ORG` | - | InfluxDB v2 organization name |
| `INFLUX_BUCKET` | `fritzbox` | InfluxDB v2 bucket name |
| `FRITZBOX_IP` | `192.168.178.1` | FritzBox IP address |
| `FRITZBOX_USERNAME` | `reader` | FritzBox username |
| `FRITZBOX_PASSWORD` | - | FritzBox password |

### Telegraf Configuration

The container includes an optimized Telegraf configuration:
- **60-second collection interval** (adjustable)
- **InfluxDB v2 output** with gzip compression
- **Internal metrics** collection (optional)
- **Environment variable** interpolation

### Data Collection Intervals

- **FritzBox metrics**: Every 60 seconds
- **Internal Telegraf metrics**: Every 5 minutes

You can adjust these in the `telegraf.conf` ConfigMap.

## 📊 Monitoring

### Health Checks

The container includes health checks that verify:
- Python script functionality
- Required dependencies

### Logs

```bash
# Docker Compose
docker-compose logs -f telegraf-fritzbox

# Kubernetes
kubectl logs -f deployment/telegraf-fritzbox -n monitoring
```

### Metrics

Data is sent to InfluxDB v2 with the following measurements:
- `FritzBox` - Main measurement with multiple sources:
  - `source=general` - Model, firmware, serial number
  - `source=status` - Uptime, connection status
  - `source=network` - Active hosts, traffic statistics
  - `source=lan` - LAN interface statistics
  - `source=wan` - WAN connection details
  - `source=wlan_*` - WiFi statistics per band
  - `source=dsl` - DSL connection details (if applicable)
  - `source=phone` - Call statistics (if enabled)

## 🔒 Security Best Practices

### Container Security
- Runs as non-root user (`telegraf:999`)
- Minimal Alpine-based image
- No unnecessary packages installed
- Read-only configuration mounts

### Kubernetes Security
- Dedicated namespace (`monitoring`)
- Resource limits and requests
- Security context with non-root user
- Secrets for sensitive data

### Network Security
- Only required ports exposed
- No privileged access needed
- Communicates only with FritzBox and InfluxDB

## 🛠 Troubleshooting

### Common Issues

1. **Connection to FritzBox fails**
   ```bash
   # Check network connectivity
   kubectl exec -it deployment/telegraf-fritzbox -n monitoring -- ping 192.168.178.1
   
   # Test credentials
   kubectl exec -it deployment/telegraf-fritzbox -n monitoring -- \
     python3 /opt/telegraf_fritzbox/telegraf_fritzbox.py --help
   ```

2. **InfluxDB connection issues**
   ```bash
   # Check InfluxDB connectivity
   kubectl exec -it deployment/telegraf-fritzbox -n monitoring -- \
     wget -q --spider $INFLUX_URL/health
   ```

3. **Phone call tracking not working**
   - Ensure SQLite database permissions are correct
   - Check if phone features are enabled in config.yaml
   - Verify PVC is mounted correctly

### Debug Mode

```bash
# Run container interactively
docker run -it --rm telegraf-fritzbox /bin/sh

# Test Python script directly
python3 /opt/telegraf_fritzbox/telegraf_fritzbox.py -i 192.168.178.1 -u reader -p <password>
```

## 📈 Scaling and Performance

### Resource Requirements
- **CPU**: 50m (request) - 200m (limit)
- **Memory**: 64Mi (request) - 256Mi (limit)
- **Storage**: 1Gi for SQLite database

### Performance Optimization
- Adjust collection intervals based on needs
- Use gzip compression for InfluxDB writes
- Consider batch size for high-frequency data

## 🔄 Updates

### Updating the Image
```bash
# Build new version
./build.sh v1.x.x

# Update deployment
kubectl set image deployment/telegraf-fritzbox telegraf-fritzbox=your-registry/telegraf-fritzbox:v1.x.x -n monitoring

# Verify rollout
kubectl rollout status deployment/telegraf-fritzbox -n monitoring
```

### Configuration Updates
```bash
# Update ConfigMap
kubectl apply -f k8s-deployment.yaml

# Restart deployment to pick up changes
kubectl rollout restart deployment/telegraf-fritzbox -n monitoring
```

## 📋 Prerequisites

- Docker or Podman
- K3s cluster (for Kubernetes deployment)
- InfluxDB v2 instance
- FritzBox with TR-064 protocol enabled
- FritzBox monitoring user account

## 🤝 Contributing

When making changes:
1. Test locally with Docker Compose
2. Verify Kubernetes deployment
3. Update documentation
4. Follow security best practices

---

For more information about the original project, see the main [README.md](README.md).