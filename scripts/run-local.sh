#!/bin/bash

# Smart Capture Platform - Local Development Runner
# This script starts all services for local development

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

# Default mode
MODE="docker"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --local)
            MODE="local"
            shift
            ;;
        --docker)
            MODE="docker"
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --local     Run services locally (requires Python)"
            echo "  --docker    Run services in Docker (default)"
            echo "  --help, -h  Show this help message"
            echo ""
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            exit 1
            ;;
    esac
done

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Smart Capture Platform - Run Local${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${YELLOW}Mode: $MODE${NC}"
echo ""

cleanup() {
    echo ""
    echo -e "${YELLOW}Shutting down services...${NC}"
    if [ "$MODE" = "docker" ]; then
        cd "$PROJECT_ROOT/infra"
        docker-compose down
    fi
    echo -e "${GREEN}Services stopped.${NC}"
    exit 0
}

trap cleanup SIGINT SIGTERM

if [ "$MODE" = "docker" ]; then
    echo -e "${YELLOW}Starting services with Docker Compose...${NC}"
    cd "$PROJECT_ROOT/infra"
    
    # Build and start services
    docker-compose up --build -d
    
    echo ""
    echo -e "${GREEN}Services started!${NC}"
    echo ""
    echo -e "${BLUE}Service URLs:${NC}"
    echo "  API:          http://localhost:8000"
    echo "  API Docs:     http://localhost:8000/docs"
    echo "  Redis:        localhost:6379"
    echo "  PostgreSQL:   localhost:5432"
    echo "  MinIO:        http://localhost:9000"
    echo "  MinIO Console: http://localhost:9001"
    echo ""
    echo -e "${YELLOW}View logs:${NC} docker-compose logs -f"
    echo -e "${YELLOW}Stop services:${NC} docker-compose down"
    echo ""
    
    # Show logs
    docker-compose logs -f
    
elif [ "$MODE" = "local" ]; then
    echo -e "${YELLOW}Starting services locally...${NC}"
    
    # Check Python virtual environment
    if [ ! -d "$PROJECT_ROOT/services/api/venv" ]; then
        echo -e "${RED}Virtual environment not found. Run ./scripts/setup.sh first.${NC}"
        exit 1
    fi
    
    # Start API server
    echo -e "${YELLOW}Starting API server...${NC}"
    cd "$PROJECT_ROOT/services/api"
    source venv/bin/activate
    
    echo -e "${GREEN}API server starting at http://localhost:8000${NC}"
    echo -e "${GREEN}API docs at http://localhost:8000/docs${NC}"
    echo ""
    echo -e "${YELLOW}Press Ctrl+C to stop${NC}"
    echo ""
    
    uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
fi
