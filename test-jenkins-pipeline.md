# Testing Your Jenkins Pipeline

This guide covers multiple approaches to test your Jenkins pipeline before deploying to production.

## 1. Local Syntax Validation

### Validate Jenkinsfile Syntax
```bash
# Using Jenkins CLI (if you have Jenkins running)
java -jar jenkins-cli.jar -s http://localhost:8080 declarative-linter < Jenkinsfile

# Using Docker with Jenkins
docker run --rm -v ${PWD}:/workspace jenkins/jenkins:lts jenkins-cli declarative-linter < /workspace/Jenkinsfile
```

### Manual Groovy Syntax Check
```bash
# Install Groovy locally
# Windows (using Chocolatey)
choco install groovy

# Check basic syntax
groovy -c Jenkinsfile
```

## 2. Local Docker Testing

### Test Docker Build Process
```bash
# Test if your Docker build works locally
docker build -t emotion-detector-test .

# Test container startup
docker run -d -p 5000:5000 --name emotion-test emotion-detector-test

# Check if container is running
docker ps | grep emotion-test

# Test health endpoint (if available)
curl http://localhost:5000/

# Cleanup
docker stop emotion-test
docker rm emotion-test
docker rmi emotion-detector-test
```

### Test Docker Hub Push (Optional)
```bash
# Login to Docker Hub
docker login

# Tag and push test image
docker tag emotion-detector-test faisal4355/emotion-detector:test
docker push faisal4355/emotion-detector:test

# Cleanup test image from Docker Hub later
```

## 3. Local Jenkins Setup for Testing

### Option A: Jenkins in Docker
```bash
# Create Jenkins data directory
mkdir jenkins_home

# Run Jenkins in Docker
docker run -d \
  --name jenkins-test \
  -p 8080:8080 \
  -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  jenkins/jenkins:lts

# Get initial admin password
docker exec jenkins-test cat /var/jenkins_home/secrets/initialAdminPassword

# Access Jenkins at http://localhost:8080
```

### Option B: Local Jenkins Installation
```bash
# Windows - Download and install Jenkins
# https://www.jenkins.io/download/

# Or using Chocolatey
choco install jenkins

# Start Jenkins service
net start jenkins

# Access at http://localhost:8080
```

## 4. Pipeline Testing Strategy

### Phase 1: Syntax and Basic Validation
1. **Validate Jenkinsfile syntax**
2. **Check Docker build locally**
3. **Verify all required files exist**

### Phase 2: Isolated Stage Testing
Test individual pipeline stages:

```bash
# Test linting stage
python -m pip install flake8
flake8 --config=.flake8 .

# Test security scanning
python -m pip install bandit
bandit -r . -f json -o bandit-report.json

# Test pytest execution
python -m pip install pytest pytest-cov
python -m pytest tests/ --cov=. --cov-report=xml --junitxml=test-results.xml

# Test Docker operations
docker build -t test-image .
docker run -d -p 5001:5000 test-image
sleep 10
docker ps
docker stop $(docker ps -q --filter ancestor=test-image)
```

### Phase 3: Full Pipeline Testing
1. **Create test branch**
2. **Push to trigger pipeline**
3. **Monitor execution**
4. **Validate outputs**

## 5. Test Environment Setup

### Create Test Jenkins Job
```groovy
// Create a test version of your pipeline
pipeline {
    agent any
    
    environment {
        // Use test credentials and settings
        DOCKER_HUB_CREDENTIALS = credentials('docker-hub-test-credentials')
        DOCKER_IMAGE_NAME = 'faisal4355/emotion-detector-test'
        DOCKER_TAG = "test-${BUILD_NUMBER}"
        ADMIN_EMAIL = 'faisal4355@gmail.com'
    }
    
    // Same stages as main pipeline but with test configurations
    stages {
        // ... your stages here
    }
}
```

### Required Test Credentials in Jenkins
1. **Docker Hub Test Credentials**
   - ID: `docker-hub-test-credentials`
   - Username: Your Docker Hub username
   - Password: Your Docker Hub token

2. **Email Configuration**
   - SMTP server settings
   - Test email credentials

## 6. Automated Testing Script

Create a comprehensive test script:
