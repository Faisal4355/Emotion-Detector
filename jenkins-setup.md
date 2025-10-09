# Jenkins Setup Guide for Emotion Detector

This guide provides step-by-step instructions to set up Jenkins for the Emotion Detector project with Docker Hub integration.

## Prerequisites

- Jenkins server (local or cloud)
- Docker installed on Jenkins server
- Docker Hub account
- GitHub repository access

## 1. Jenkins Installation & Configuration

### Install Jenkins
```bash
# Ubuntu/Debian
wget -q -O - https://pkg.jenkins.io/debian/jenkins.io.key | sudo apt-key add -
sudo sh -c 'echo deb http://pkg.jenkins.io/debian-stable binary/ > /etc/apt/sources.list.d/jenkins.list'
sudo apt update
sudo apt install jenkins

# Start Jenkins
sudo systemctl start jenkins
sudo systemctl enable jenkins
```

### Access Jenkins
- Open browser: `http://localhost:8080`
- Get initial admin password: `sudo cat /var/lib/jenkins/secrets/initialAdminPassword`
- Complete setup wizard

## 2. Required Jenkins Plugins

Install these plugins via **Manage Jenkins > Manage Plugins**:

### Essential Plugins
- **Pipeline** - Pipeline as Code support
- **Docker Pipeline** - Docker integration
- **Git** - Git repository integration
- **GitHub** - GitHub integration
- **Email Extension** - Advanced email notifications
- **Credentials Binding** - Secure credential handling
- **Workspace Cleanup** - Clean workspace after builds
- **Build Timeout** - Timeout support

### Optional but Recommended
- **Blue Ocean** - Modern UI
- **Pipeline Stage View** - Visual pipeline stages
- **Timestamper** - Timestamps in console logs
- **AnsiColor** - Colored console output

## 3. Configure Credentials

### Docker Hub Credentials
1. Go to **Manage Jenkins > Manage Credentials**
2. Click **Global** domain
3. Click **Add Credentials**
4. Select **Username with password**
5. Configure:
   - **Username**: Your Docker Hub username
   - **Password**: Your Docker Hub password/token
   - **ID**: `docker-hub-credentials`
   - **Description**: Docker Hub Access

### GitHub Credentials (if private repo)
1. Add new credentials
2. Select **Username with password** or **SSH Username with private key**
3. Configure:
   - **ID**: `github-credentials`
   - **Description**: GitHub Access

## 4. Configure Email Notifications

### SMTP Configuration
1. Go to **Manage Jenkins > Configure System**
2. Scroll to **Extended E-mail Notification**
3. Configure:
   - **SMTP Server**: `smtp.gmail.com` (for Gmail)
   - **SMTP Port**: `587`
   - **Use SMTP Authentication**: ✓
   - **Username**: Your email
   - **Password**: App password (for Gmail)
   - **Use TLS**: ✓

### Test Email
```groovy
// Test in Jenkins Script Console (Manage Jenkins > Script Console)
def emailext = Jenkins.instance.getExtensionList('hudson.plugins.emailext.ExtendedEmailPublisher')[0]
emailext.sendMail("test@example.com", "Test Subject", "Test Body")
```

## 5. Create Jenkins Pipeline Job

### Method 1: Pipeline Job
1. Click **New Item**
2. Enter name: `emotion-detector-pipeline`
3. Select **Pipeline**
4. Click **OK**
5. Configure:
   - **Description**: Emotion Detector CI/CD Pipeline
   - **Build Triggers**: ✓ GitHub hook trigger for GITScm polling
   - **Pipeline Definition**: Pipeline script from SCM
   - **SCM**: Git
   - **Repository URL**: `https://github.com/Faisal4355/Emotion-Detector.git`
   - **Branch**: `*/master`
   - **Script Path**: `Jenkinsfile`

### Method 2: Multibranch Pipeline (Recommended)
1. Click **New Item**
2. Enter name: `emotion-detector-multibranch`
3. Select **Multibranch Pipeline**
4. Click **OK**
5. Configure:
   - **Branch Sources**: Add GitHub
   - **Repository HTTPS URL**: `https://github.com/Faisal4355/Emotion-Detector.git`
   - **Credentials**: Select GitHub credentials
   - **Build Configuration**: by Jenkinsfile
   - **Script Path**: `Jenkinsfile`

## 6. GitHub Webhook Setup

### Configure Webhook in GitHub
1. Go to your GitHub repository
2. Click **Settings > Webhooks**
3. Click **Add webhook**
4. Configure:
   - **Payload URL**: `http://your-jenkins-server:8080/github-webhook/`
   - **Content type**: `application/json`
   - **Which events**: Just the push event
   - **Active**: ✓

### Test Webhook
```bash
# Test webhook manually
curl -X POST http://your-jenkins-server:8080/github-webhook/ \
  -H "Content-Type: application/json" \
  -d '{"ref":"refs/heads/master"}'
```

## 7. Docker Configuration on Jenkins Server

### Install Docker
```bash
# Ubuntu/Debian
sudo apt update
sudo apt install docker.io
sudo systemctl start docker
sudo systemctl enable docker

# Add Jenkins user to docker group
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
```

### Verify Docker Access
```bash
# Test as jenkins user
sudo -u jenkins docker ps
sudo -u jenkins docker --version
```

## 8. Environment Variables

Configure in **Manage Jenkins > Configure System > Global Properties**:

```bash
DOCKER_HUB_REGISTRY=registry.hub.docker.com
ADMIN_EMAIL=faisal4355@example.com
MODEL_FILE_SIZE_LIMIT=100MB
```

## 9. Pipeline Configuration

### Update Jenkinsfile Variables
Edit the Jenkinsfile to match your setup:

```groovy
environment {
    DOCKER_HUB_CREDENTIALS = credentials('docker-hub-credentials')
    DOCKER_IMAGE_NAME = 'your-dockerhub-username/emotion-detector'
    ADMIN_EMAIL = 'your-email@example.com'
}
```

## 10. Testing the Pipeline

### Manual Trigger
1. Go to your pipeline job
2. Click **Build Now**
3. Monitor the build in **Blue Ocean** or console output

### Git Push Trigger
```bash
# Make a change and push to master
echo "# Test change" >> README.md
git add README.md
git commit -m "Test Jenkins pipeline"
git push origin master
```

## 11. Monitoring & Troubleshooting

### Common Issues

#### Docker Permission Denied
```bash
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
```

#### Webhook Not Triggering
- Check Jenkins logs: `/var/log/jenkins/jenkins.log`
- Verify webhook URL is accessible
- Check GitHub webhook delivery logs

#### Email Not Sending
- Verify SMTP settings
- Check firewall rules for SMTP ports
- Test with Jenkins Script Console

### Useful Commands
```bash
# Check Jenkins logs
sudo tail -f /var/log/jenkins/jenkins.log

# Restart Jenkins
sudo systemctl restart jenkins

# Check Docker status
sudo systemctl status docker

# View Jenkins processes
ps aux | grep jenkins
```

## 12. Security Best Practices

### Jenkins Security
- Enable security realm
- Use matrix-based security
- Regular plugin updates
- Secure Jenkins URL with HTTPS

### Credential Management
- Use Jenkins credential store
- Rotate credentials regularly
- Use least privilege principle
- Enable audit logging

### Docker Security
- Use official base images
- Scan images for vulnerabilities
- Implement image signing
- Regular security updates

## 13. Pipeline Optimization

### Performance Tips
- Use Docker layer caching
- Parallel stage execution
- Workspace cleanup
- Build artifact management

### Monitoring
- Set up build notifications
- Monitor build times
- Track success/failure rates
- Resource usage monitoring

## 14. Backup & Recovery

### Jenkins Backup
```bash
# Backup Jenkins home
sudo tar -czf jenkins-backup-$(date +%Y%m%d).tar.gz /var/lib/jenkins/

# Backup specific configurations
sudo cp -r /var/lib/jenkins/jobs/ /backup/jenkins-jobs/
sudo cp -r /var/lib/jenkins/credentials.xml /backup/
```

### Recovery Process
```bash
# Restore Jenkins home
sudo systemctl stop jenkins
sudo tar -xzf jenkins-backup-YYYYMMDD.tar.gz -C /
sudo chown -R jenkins:jenkins /var/lib/jenkins/
sudo systemctl start jenkins
```

This setup provides a complete CI/CD pipeline for your Emotion Detector project with Docker Hub integration and automated notifications.
