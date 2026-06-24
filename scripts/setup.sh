#!/bin/bash

# Smart Capture Platform - Setup Script
# This script sets up the development environment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Smart Capture Platform - Setup${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

# Check Docker
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version | cut -d ' ' -f3 | cut -d ',' -f1)
    echo -e "${GREEN}✓ Docker installed: $DOCKER_VERSION${NC}"
else
    echo -e "${RED}✗ Docker not found. Please install Docker.${NC}"
    exit 1
fi

# Check Docker Compose
if command -v docker-compose &> /dev/null; then
    COMPOSE_VERSION=$(docker-compose --version | cut -d ' ' -f3 | cut -d ',' -f1)
    echo -e "${GREEN}✓ Docker Compose installed: $COMPOSE_VERSION${NC}"
else
    echo -e "${RED}✗ Docker Compose not found. Please install Docker Compose.${NC}"
    exit 1
fi

# Check Python (optional, for local development)
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version | cut -d ' ' -f2)
    echo -e "${GREEN}✓ Python installed: $PYTHON_VERSION${NC}"
else
    echo -e "${YELLOW}! Python not found. Required for local backend development.${NC}"
fi

# Check Flutter (optional, for mobile development)
if command -v flutter &> /dev/null; then
    FLUTTER_VERSION=$(flutter --version | head -n1 | cut -d ' ' -f2)
    echo -e "${GREEN}✓ Flutter installed: $FLUTTER_VERSION${NC}"
else
    echo -e "${YELLOW}! Flutter not found. Required for mobile development.${NC}"
fi

echo ""
echo -e "${YELLOW}Setting up project...${NC}"

# Create necessary directories
echo "Creating directories..."
mkdir -p "$PROJECT_ROOT/services/api/uploads"
mkdir -p "$PROJECT_ROOT/apps/mobile/assets/images"
mkdir -p "$PROJECT_ROOT/apps/mobile/assets/icons"

# Setup Python virtual environment for backend (optional)
if command -v python3 &> /dev/null; then
    echo ""
    echo -e "${YELLOW}Setting up Python virtual environment...${NC}"
    cd "$PROJECT_ROOT/services/api"
    
    if [ ! -d "venv" ]; then
        python3 -m venv venv
        echo -e "${GREEN}✓ Virtual environment created${NC}"
    else
        echo -e "${GREEN}✓ Virtual environment already exists${NC}"
    fi
    
    # Install dependencies
    echo "Installing Python dependencies..."
    source venv/bin/activate
    pip install -q --upgrade pip
    pip install -q -r requirements.txt
    echo -e "${GREEN}✓ Python dependencies installed${NC}"
fi

# Setup Flutter dependencies (optional)
if command -v flutter &> /dev/null; then
    echo ""
    echo -e "${YELLOW}Setting up Flutter dependencies...${NC}"
    cd "$PROJECT_ROOT/apps/mobile"
    flutter pub get > /dev/null 2>&1
    echo -e "${GREEN}✓ Flutter dependencies installed${NC}"
fi

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Setup completed successfully!${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "  1. Start services: ./scripts/run-local.sh"
echo "  2. API will be available at: http://localhost:8000"
echo "  3. API docs at: http://localhost:8000/docs"
echo ""
echo -e "${YELLOW}For mobile development:${NC}"
echo "  cd apps/mobile && flutter run"
echo ""
