#!/bin/bash

# Quick Jenkins Pipeline Test Script
# This script tests the core components of your Jenkins pipeline locally

echo "🚀 Quick Jenkins Pipeline Test"
echo "=============================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test results tracking
TESTS_PASSED=0
TESTS_TOTAL=0

# Function to run test and track results
run_test() {
    local test_name="$1"
    local test_command="$2"
    
    echo -e "\n${BLUE}Testing: $test_name${NC}"
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if eval "$test_command"; then
        echo -e "${GREEN}✅ $test_name - PASSED${NC}"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}❌ $test_name - FAILED${NC}"
        return 1
    fi
}

# 1. Check Prerequisites
echo -e "\n${BLUE}📋 Checking Prerequisites${NC}"

run_test "Docker Installation" "docker --version > /dev/null 2>&1"
run_test "Python Installation" "python3 --version > /dev/null 2>&1 || python --version > /dev/null 2>&1"
run_test "Jenkinsfile Exists" "test -f Jenkinsfile"
run_test "Dockerfile Exists" "test -f Dockerfile"

# 2. Test Docker Build
echo -e "\n${BLUE}🐳 Testing Docker Build${NC}"

run_test "Docker Build" "docker build -t emotion-detector-test . > /dev/null 2>&1"

if docker images | grep -q emotion-detector-test; then
    # Test container startup
    run_test "Container Startup" "
        CONTAINER_ID=\$(docker run -d -p 5002:5000 emotion-detector-test 2>/dev/null)
        sleep 5
        if docker ps | grep -q \$CONTAINER_ID; then
            docker stop \$CONTAINER_ID > /dev/null 2>&1
            docker rm \$CONTAINER_ID > /dev/null 2>&1
            exit 0
        else
            exit 1
        fi
    "
    
    # Cleanup test image
    docker rmi emotion-detector-test > /dev/null 2>&1
fi

# 3. Test Code Quality Tools
echo -e "\n${BLUE}🔍 Testing Code Quality Tools${NC}"

# Install and test flake8
run_test "Flake8 Linting" "
    python3 -m pip install flake8 > /dev/null 2>&1 || pip install flake8 > /dev/null 2>&1
    flake8 --version > /dev/null 2>&1 && flake8 --config=.flake8 . > /dev/null 2>&1
"

# Install and test bandit
run_test "Bandit Security Scan" "
    python3 -m pip install bandit > /dev/null 2>&1 || pip install bandit > /dev/null 2>&1
    bandit --version > /dev/null 2>&1 && bandit -r . > /dev/null 2>&1
"

# 4. Test Unit Testing Framework
echo -e "\n${BLUE}🧪 Testing Unit Test Framework${NC}"

run_test "Pytest Installation" "
    python3 -m pip install pytest pytest-cov > /dev/null 2>&1 || pip install pytest pytest-cov > /dev/null 2>&1
    pytest --version > /dev/null 2>&1
"

# Test if tests directory exists and run tests
if [ -d "tests" ]; then
    run_test "Unit Tests Execution" "
        python3 -m pytest tests/ --tb=no -q > /dev/null 2>&1 || pytest tests/ --tb=no -q > /dev/null 2>&1
    "
else
    echo -e "${YELLOW}⚠️ No tests directory found - skipping unit tests${NC}"
fi

# 5. Test Environment Variables and Configurations
echo -e "\n${BLUE}⚙️ Testing Configuration${NC}"

run_test "Environment Variables in Jenkinsfile" "
    grep -q 'DOCKER_HUB_CREDENTIALS' Jenkinsfile && 
    grep -q 'DOCKER_IMAGE_NAME' Jenkinsfile && 
    grep -q 'ADMIN_EMAIL' Jenkinsfile
"

run_test "Required Files Present" "
    test -f requirements.txt || test -f requirements-dev.txt
"

# 6. Final Summary
echo -e "\n${BLUE}📊 Test Summary${NC}"
echo "==============="

if [ $TESTS_PASSED -eq $TESTS_TOTAL ]; then
    echo -e "${GREEN}🎉 All tests passed! ($TESTS_PASSED/$TESTS_TOTAL)${NC}"
    echo -e "${GREEN}Your Jenkins pipeline is ready for deployment!${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠️ $TESTS_PASSED out of $TESTS_TOTAL tests passed${NC}"
    echo -e "${YELLOW}Please fix the failing tests before deploying to Jenkins${NC}"
    exit 1
fi
