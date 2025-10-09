pipeline {
    agent any
    
    environment {
        // Docker Hub credentials (configure in Jenkins)
        DOCKER_HUB_CREDENTIALS = credentials('docker-hub-credentials')
        DOCKER_IMAGE_NAME = 'faisal4355/emotion-detector'
        DOCKER_TAG = "${BUILD_NUMBER}"
        ADMIN_EMAIL = 'faisal4355@example.com'
        
        // Model file handling
        MODEL_FILE_SIZE_LIMIT = '100MB'
        WORKSPACE_CLEANUP = 'true'
    }
    
    options {
        // Keep builds for 30 days
        buildDiscarder(logRotator(daysToKeepStr: '30', numToKeepStr: '10'))
        
        // Timeout after 30 minutes
        timeout(time: 30, unit: 'MINUTES')
        
        // Retry on failure
        retry(2)
        
        // Skip default checkout
        skipDefaultCheckout()
    }
    
    stages {
        stage('Checkout') {
            steps {
                script {
                    echo "🔄 Checking out repository..."
                    checkout scm
                    
                    // Get commit info
                    env.GIT_COMMIT_MSG = sh(
                        script: 'git log -1 --pretty=%B',
                        returnStdout: true
                    ).trim()
                    
                    env.GIT_AUTHOR = sh(
                        script: 'git log -1 --pretty=%an',
                        returnStdout: true
                    ).trim()
                }
            }
        }
        
        stage('Environment Check') {
            steps {
                script {
                    echo "🔍 Checking environment and dependencies..."
                    
                    // Check Docker availability
                    sh 'docker --version'
                    sh 'docker-compose --version || echo "Docker Compose not available"'
                    
                    // Check disk space
                    sh 'df -h'
                    
                    // Check if model file exists and size
                    script {
                        if (fileExists('model.h5')) {
                            def modelSize = sh(
                                script: 'stat -c%s model.h5 2>/dev/null || echo "0"',
                                returnStdout: true
                            ).trim().toInteger()
                            
                            def sizeMB = modelSize / (1024 * 1024)
                            echo "📊 Model file size: ${sizeMB} MB"
                            
                            if (sizeMB > 100) {
                                echo "⚠️ Large model file detected. Ensuring sufficient workspace..."
                                // Add additional disk space checks or cleanup
                            }
                        } else {
                            echo "⚠️ Model file not found - will be handled in Docker build"
                        }
                    }
                }
            }
        }
        
        stage('Code Quality') {
            parallel {
                stage('Lint') {
                    steps {
                        script {
                            echo "🔍 Running code linting..."
                            sh '''
                                python3 -m pip install flake8 || pip install flake8
                                flake8 --config=.flake8 --output-file=flake8-report.txt || true
                                if [ -s flake8-report.txt ]; then
                                    echo "⚠️ Linting issues found:"
                                    cat flake8-report.txt
                                else
                                    echo "✅ No linting issues found"
                                fi
                            '''
                        }
                    }
                    post {
                        always {
                            archiveArtifacts artifacts: 'flake8-report.txt', allowEmptyArchive: true
                        }
                    }
                }
                
                stage('Security Scan') {
                    steps {
                        script {
                            echo "🔒 Running security scan..."
                            sh '''
                                python3 -m pip install bandit || pip install bandit
                                bandit -r . -f json -o bandit-report.json || true
                                bandit -r . || true
                            '''
                        }
                    }
                    post {
                        always {
                            archiveArtifacts artifacts: 'bandit-report.json', allowEmptyArchive: true
                        }
                    }
                }
            }
        }
        
        stage('Build Docker Image') {
            steps {
                script {
                    echo "🐳 Building Docker image..."
                    
                    // Build the Docker image
                    def dockerImage = docker.build("${DOCKER_IMAGE_NAME}:${DOCKER_TAG}")
                    
                    // Also tag as latest
                    sh "docker tag ${DOCKER_IMAGE_NAME}:${DOCKER_TAG} ${DOCKER_IMAGE_NAME}:latest"
                    
                    // Store image info
                    env.DOCKER_IMAGE_ID = dockerImage.id
                    
                    echo "✅ Docker image built successfully: ${DOCKER_IMAGE_NAME}:${DOCKER_TAG}"
                }
            }
        }
        
        stage('Test Docker Image') {
            steps {
                script {
                    echo "🧪 Testing Docker image..."
                    
                    // Test if the container starts properly
                    sh '''
                        # Run container in detached mode
                        CONTAINER_ID=$(docker run -d -p 5001:5000 ${DOCKER_IMAGE_NAME}:${DOCKER_TAG})
                        
                        # Wait for container to start
                        sleep 10
                        
                        # Check if container is running
                        if docker ps | grep $CONTAINER_ID; then
                            echo "✅ Container started successfully"
                            
                            # Optional: Test health endpoint if available
                            # curl -f http://localhost:5001/ || echo "Health check failed"
                        else
                            echo "❌ Container failed to start"
                            docker logs $CONTAINER_ID
                            exit 1
                        fi
                        
                        # Cleanup
                        docker stop $CONTAINER_ID
                        docker rm $CONTAINER_ID
                    '''
                }
            }
        }
        
        stage('Push to Docker Hub') {
            when {
                branch 'master'
            }
            steps {
                script {
                    echo "📤 Pushing to Docker Hub..."
                    
                    docker.withRegistry('https://registry.hub.docker.com', 'docker-hub-credentials') {
                        // Push both tagged and latest versions
                        sh "docker push ${DOCKER_IMAGE_NAME}:${DOCKER_TAG}"
                        sh "docker push ${DOCKER_IMAGE_NAME}:latest"
                    }
                    
                    echo "✅ Successfully pushed to Docker Hub"
                    env.DEPLOYMENT_SUCCESS = 'true'
                }
            }
        }
        
        stage('Deploy Notification') {
            when {
                branch 'master'
                environment name: 'DEPLOYMENT_SUCCESS', value: 'true'
            }
            steps {
                script {
                    echo "📢 Sending deployment notification..."
                    
                    // Create deployment summary
                    def deploymentInfo = """
                    🚀 Emotion Detector Deployment Successful!
                    
                    📋 Build Details:
                    - Build Number: ${BUILD_NUMBER}
                    - Git Commit: ${GIT_COMMIT}
                    - Author: ${GIT_AUTHOR}
                    - Commit Message: ${GIT_COMMIT_MSG}
                    
                    🐳 Docker Image:
                    - Image: ${DOCKER_IMAGE_NAME}:${DOCKER_TAG}
                    - Registry: Docker Hub
                    - Latest Tag: ${DOCKER_IMAGE_NAME}:latest
                    
                    🔗 Links:
                    - Jenkins Build: ${BUILD_URL}
                    - Docker Hub: https://hub.docker.com/r/${DOCKER_IMAGE_NAME}
                    
                    ⏰ Build Time: ${new Date()}
                    """
                    
                    writeFile file: 'deployment-summary.txt', text: deploymentInfo
                    archiveArtifacts artifacts: 'deployment-summary.txt'
                }
            }
        }
    }
    
    post {
        always {
            script {
                echo "🧹 Cleaning up workspace..."
                
                // Clean up Docker images to save space
                sh '''
                    # Remove dangling images
                    docker image prune -f || true
                    
                    # Remove old images (keep last 3 builds)
                    docker images ${DOCKER_IMAGE_NAME} --format "table {{.Tag}}" | tail -n +4 | xargs -r docker rmi ${DOCKER_IMAGE_NAME}: || true
                '''
                
                // Archive important files
                archiveArtifacts artifacts: '*.txt, *.json, *.log', allowEmptyArchive: true
            }
        }
        
        success {
            script {
                echo "✅ Pipeline completed successfully!"
                
                // Send success email
                emailext (
                    subject: "✅ Emotion Detector Deployment Successful - Build #${BUILD_NUMBER}",
                    body: """
                    <h2>🚀 Deployment Successful!</h2>
                    
                    <p><strong>Project:</strong> Emotion Detector</p>
                    <p><strong>Build Number:</strong> ${BUILD_NUMBER}</p>
                    <p><strong>Git Commit:</strong> ${GIT_COMMIT}</p>
                    <p><strong>Author:</strong> ${GIT_AUTHOR}</p>
                    <p><strong>Commit Message:</strong> ${GIT_COMMIT_MSG}</p>
                    
                    <h3>🐳 Docker Image Details:</h3>
                    <ul>
                        <li><strong>Image:</strong> ${DOCKER_IMAGE_NAME}:${DOCKER_TAG}</li>
                        <li><strong>Latest:</strong> ${DOCKER_IMAGE_NAME}:latest</li>
                        <li><strong>Registry:</strong> Docker Hub</li>
                    </ul>
                    
                    <h3>🔗 Links:</h3>
                    <ul>
                        <li><a href="${BUILD_URL}">Jenkins Build</a></li>
                        <li><a href="https://hub.docker.com/r/${DOCKER_IMAGE_NAME}">Docker Hub Repository</a></li>
                    </ul>
                    
                    <p><em>Build completed at: ${new Date()}</em></p>
                    """,
                    to: "${ADMIN_EMAIL}",
                    mimeType: 'text/html'
                )
            }
        }
        
        failure {
            script {
                echo "❌ Pipeline failed!"
                
                // Send failure email
                emailext (
                    subject: "❌ Emotion Detector Deployment Failed - Build #${BUILD_NUMBER}",
                    body: """
                    <h2>❌ Deployment Failed!</h2>
                    
                    <p><strong>Project:</strong> Emotion Detector</p>
                    <p><strong>Build Number:</strong> ${BUILD_NUMBER}</p>
                    <p><strong>Git Commit:</strong> ${GIT_COMMIT}</p>
                    <p><strong>Author:</strong> ${GIT_AUTHOR}</p>
                    <p><strong>Commit Message:</strong> ${GIT_COMMIT_MSG}</p>
                    
                    <h3>🔗 Links:</h3>
                    <ul>
                        <li><a href="${BUILD_URL}">Jenkins Build (Check Logs)</a></li>
                        <li><a href="${BUILD_URL}console">Console Output</a></li>
                    </ul>
                    
                    <p><strong>Please check the Jenkins logs for details.</strong></p>
                    <p><em>Build failed at: ${new Date()}</em></p>
                    """,
                    to: "${ADMIN_EMAIL}",
                    mimeType: 'text/html'
                )
            }
        }
        
        unstable {
            script {
                echo "⚠️ Pipeline completed with warnings!"
                
                emailext (
                    subject: "⚠️ Emotion Detector Deployment Unstable - Build #${BUILD_NUMBER}",
                    body: "Build completed with warnings. Check Jenkins for details: ${BUILD_URL}",
                    to: "${ADMIN_EMAIL}"
                )
            }
        }
    }
}
