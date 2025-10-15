# Multi-stage build for minimal image size
FROM python:3.11-slim AS python-builder

# Install build dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install Python dependencies
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --user -r /tmp/requirements.txt

# Final stage with Telegraf
FROM telegraf:1.28-alpine

# Install Python3 and create telegraf user
RUN apk add --no-cache python3 py3-pip sqlite \
    && addgroup -g 999 telegraf || true \
    && adduser -D -u 999 -G telegraf telegraf || true

# Copy Python dependencies from builder stage
COPY --from=python-builder /root/.local /home/telegraf/.local

# Fix ownership of Python packages
RUN chown -R telegraf:telegraf /home/telegraf/.local

# Create application directory
WORKDIR /opt/telegraf_fritzbox

# Copy application files
COPY telegraf_fritzbox.py .
COPY config.yaml .
COPY models/ models/
COPY modules/ modules/

# Create Telegraf configuration directory and copy config
RUN mkdir -p /etc/telegraf/telegraf.d
COPY telegraf_fritzbox.conf /etc/telegraf/telegraf.d/

# Create data directory for SQLite database (phone call tracking)
RUN mkdir -p /var/lib/telegraf_fritzbox

# Update PATH and PYTHONPATH to include local Python packages
ENV PATH="/home/telegraf/.local/bin:$PATH"
ENV PYTHONPATH="/home/telegraf/.local/lib/python3.11/site-packages:/opt/telegraf_fritzbox"

# Set ownership and permissions
RUN chown -R telegraf:telegraf /opt/telegraf_fritzbox /var/lib/telegraf_fritzbox /etc/telegraf/telegraf.d/telegraf_fritzbox.conf

# Switch to telegraf user
USER telegraf

# Test that Python packages are accessible
RUN python3 -c "import fritzconnection; import yaml; print('Python dependencies OK')"

# Expose Telegraf default port
EXPOSE 8125/udp 8092/udp 8094

# Health check to ensure the Python script works
HEALTHCHECK --interval=60s --timeout=10s --start-period=10s --retries=3 \
    CMD python3 /opt/telegraf_fritzbox/telegraf_fritzbox.py --help > /dev/null || exit 1

# Default command runs Telegraf
CMD ["telegraf", "--config", "/etc/telegraf/telegraf.conf", "--config-directory", "/etc/telegraf/telegraf.d"]
