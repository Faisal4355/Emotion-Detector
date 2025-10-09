#!/bin/bash

# Docker Deployment Script for Emotion Detector
# This script handles Docker Hub deployment and container management

set -e  # Exit on any error

# Configuration
DOCKER_IMAGE_NAME="faisal4355/emotion-detector"
CONTAINER_NAME="emotion-detector-app"
HOST_PORT="5000"
CONTAINER_PORT="5000"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker is running
check_docker() {
    if ! docker info >/dev/null 2>&1; then
        log_error "Docker is not running. Please start Docker and try again."
        exit 1
    fi
    log_success "Docker is running"
}

# Build Docker image
build_image() {
    local tag=${1:-latest}
    log_info "Building Docker image: ${DOCKER_IMAGE_NAME}:${tag}"
    
    docker build -t "${DOCKER_IMAGE_NAME}:${tag}" .
    
    if [ $? -eq 0 ]; then
        log_success "Docker image built successfully"
    else
        log_error "Failed to build Docker image"
        exit 1
    fi
}

# Push image to Docker Hub
push_image() {
    local tag=${1:-latest}
    log_info "Pushing image to Docker Hub: ${DOCKER_IMAGE_NAME}:${tag}"
    
    # Login to Docker Hub (assumes credentials are configured)
    docker push "${DOCKER_IMAGE_NAME}:${tag}"
    
    if [ $? -eq 0 ]; then
        log_success "Image pushed to Docker Hub successfully"
    else
        log_error "Failed to push image to Docker Hub"
        exit 1
    fi
}

# Stop and remove existing container
cleanup_container() {
    if docker ps -q -f name="${CONTAINER_NAME}" | grep -q .; then
        log_info "Stopping existing container: ${CONTAINER_NAME}"
        docker stop "${CONTAINER_NAME}"
    fi
    
    if docker ps -aq -f name="${CONTAINER_NAME}" | grep -q .; then
        log_info "Removing existing container: ${CONTAINER_NAME}"
        docker rm "${CONTAINER_NAME}"
    fi
}

# Run container
run_container() {
    local tag=${1:-latest}
    log_info "Running container: ${CONTAINER_NAME}"
    
    docker run -d \
        --name "${CONTAINER_NAME}" \
        -p "${HOST_PORT}:${CONTAINER_PORT}" \
        --restart unless-stopped \
        "${DOCKER_IMAGE_NAME}:${tag}"
    
    if [ $? -eq 0 ]; then
        log_success "Container started successfully"
        log_info "Application available at: http://localhost:${HOST_PORT}"
    else
        log_error "Failed to start container"
        exit 1
    fi
}

# Health check
health_check() {
    log_info "Performing health check..."
    sleep 5  # Wait for container to start
    
    for i in {1..10}; do
        if curl -f "http://localhost:${HOST_PORT}/" >/dev/null 2>&1; then
            log_success "Health check passed"
            return 0
        fi
        log_info "Health check attempt ${i}/10 failed, retrying..."
        sleep 3
    done
    
    log_error "Health check failed"
    return 1
}

# Show container logs
show_logs() {
    log_info "Container logs:"
    docker logs "${CONTAINER_NAME}" --tail 50
}

# Show container status
show_status() {
    log_info "Container status:"
    docker ps -f name="${CONTAINER_NAME}"
    
    log_info "Image information:"
    docker images "${DOCKER_IMAGE_NAME}"
}

# Clean up old images
cleanup_images() {
    log_info "Cleaning up old Docker images..."
    
    # Remove dangling images
    docker image prune -f
    
    # Keep only last 3 versions of the image
    docker images "${DOCKER_IMAGE_NAME}" --format "table {{.Tag}}" | \
        tail -n +4 | \
        xargs -r -I {} docker rmi "${DOCKER_IMAGE_NAME}:{}" 2>/dev/null || true
    
    log_success "Image cleanup completed"
}

# Main deployment function
deploy() {
    local tag=${1:-latest}
    local skip_build=${2:-false}
    
    log_info "Starting deployment process..."
    
    check_docker
    
    if [ "${skip_build}" != "true" ]; then
        build_image "${tag}"
        push_image "${tag}"
    fi
    
    cleanup_container
    run_container "${tag}"
    
    if health_check; then
        log_success "Deployment completed successfully!"
        show_status
    else
        log_error "Deployment failed health check"
        show_logs
        exit 1
    fi
}

# Help function
show_help() {
    echo "Docker Deployment Script for Emotion Detector"
    echo ""
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  deploy [TAG]     - Full deployment (build, push, run)"
    echo "  build [TAG]      - Build Docker image only"
    echo "  push [TAG]       - Push image to Docker Hub"
    echo "  run [TAG]        - Run container only"
    echo "  stop             - Stop running container"
    echo "  restart [TAG]    - Restart container"
    echo "  logs             - Show container logs"
    echo "  status           - Show container status"
    echo "  cleanup          - Clean up old images"
    echo "  health           - Perform health check"
    echo "  help             - Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 deploy                    # Deploy with 'latest' tag"
    echo "  $0 deploy v1.0.0            # Deploy with specific tag"
    echo "  $0 build                     # Build image only"
    echo "  $0 run v1.0.0               # Run specific version"
    echo ""
}

# Main script logic
case "${1:-help}" in
    deploy)
        deploy "${2:-latest}"
        ;;
    build)
        check_docker
        build_image "${2:-latest}"
        ;;
    push)
        check_docker
        push_image "${2:-latest}"
        ;;
    run)
        check_docker
        cleanup_container
        run_container "${2:-latest}"
        ;;
    stop)
        cleanup_container
        log_success "Container stopped"
        ;;
    restart)
        check_docker
        cleanup_container
        run_container "${2:-latest}"
        ;;
    logs)
        show_logs
        ;;
    status)
        show_status
        ;;
    cleanup)
        cleanup_images
        ;;
    health)
        health_check
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        log_error "Unknown command: $1"
        show_help
        exit 1
        ;;
esac
