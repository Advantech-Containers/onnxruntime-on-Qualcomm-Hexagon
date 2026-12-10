#!/bin/bash
set -e

COMPOSE_FILE="docker-compose.yml"

echo "============================================================"
echo "              Advantech XChip AI Toolkit"
echo "============================================================"

MODEL=$(tr -d '\0' < /proc/device-tree/model 2>/dev/null || true)
OS=$(tr -d '\0' < /etc/os-release 2>/dev/null || true)
SOC=$(tr -d '\0' < /sys/firmware/devicetree/base/compatible 2>/dev/null || true)

# Detect SoC
if echo "$SOC" | grep -qi "qcs6490"; then
    PLATFORM="QCS6490"
elif echo "$SOC" | grep -qi "qcs9075"; then
    PLATFORM="QCS9075"
else
    PLATFORM="Unknown"
fi

# Detect OS
if echo "$OS" | grep -qi "QCOM Robotics Reference Distro with ROS"; then
    DISTRO="Yocto / QRB Robotics Reference Distro"
elif echo "$OS" | grep -qi "ubuntu"; then
    DISTRO="Ubuntu"
else
    DISTRO="Unknown"
fi

echo
echo "[System Detection]"
echo "  Model    : ${MODEL:-Unknown}"
echo "  SoC      : $PLATFORM"
echo "  OS       : $DISTRO"
echo "  Arch     : $(uname -m)"
echo "  Kernel   : $(uname -r)"
echo
echo "[Toolkit]"
echo "  Name     : advantech-xchip-ai-toolkit"
echo "  Compose  : $COMPOSE_FILE"
echo

mkdir -p workspace

# Detect Docker Compose command
if command -v docker-compose >/dev/null 2>&1; then
    DOCKER_COMPOSE="docker-compose"
elif docker compose version >/dev/null 2>&1; then
    DOCKER_COMPOSE="docker compose"
else
    echo "[error] Neither docker-compose nor docker compose is available"
    exit 1
fi

echo "[info] Docker Compose: $DOCKER_COMPOSE"
echo "[info] Pulling latest image..."
$DOCKER_COMPOSE -f "$COMPOSE_FILE" pull

echo "[info] Starting AI toolkit container..."
$DOCKER_COMPOSE -f "$COMPOSE_FILE" up -d

CONTAINER_ID=$($DOCKER_COMPOSE -f "$COMPOSE_FILE" ps -q | head -n 1)

if [ -z "$CONTAINER_ID" ]; then
    echo "[error] Failed to locate running container"
    exit 1
fi

CONTAINER_NAME=$(docker inspect --format '{{.Name}}' "$CONTAINER_ID" | sed 's#^/##')

echo
echo "============================================================"
echo " Toolkit started successfully"
echo " Container : $CONTAINER_NAME"
echo " Platform  : $PLATFORM"
echo " OS        : $DISTRO"
echo "============================================================"
echo

echo "[info] Connecting to container..."
docker exec -it "$CONTAINER_ID" bash

# 3. Cleanup after exiting the bash session
echo "Exited container. Cleaning up..."
$DOCKER_COMPOSE -f "$COMPOSE_FILE" down