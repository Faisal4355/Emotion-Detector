# GitHub Webhook Setup for Jenkins

This guide explains how to set up GitHub webhooks to automatically trigger Jenkins builds when code is pushed to the master branch.

## Prerequisites

- Jenkins server accessible from the internet (or use ngrok for local testing)
- GitHub repository with admin access
- Jenkins job configured with GitHub integration

## 1. Jenkins Configuration

### Install Required Plugins
Ensure these plugins are installed in Jenkins:
- **GitHub Plugin**
- **GitHub Integration Plugin** 
- **Generic Webhook Trigger Plugin** (optional but recommended)

### Configure GitHub Server
1. Go to **Manage Jenkins > Configure System**
2. Scroll to **GitHub** section
3. Click **Add GitHub Server**
4. Configure:
   - **Name**: `GitHub`
   - **API URL**: `https://api.github.com` (default)
   - **Credentials**: Add GitHub personal access token
   - **Test connection** to verify

### Enable GitHub Hook Trigger
In your Jenkins job configuration:
1. Go to **Build Triggers** section
2. Check **GitHub hook trigger for GITScm polling**
3. Save the configuration

## 2. GitHub Personal Access Token

### Create Token
1. Go to GitHub **Settings > Developer settings > Personal access tokens**
2. Click **Generate new token (classic)**
3. Configure:
   - **Note**: `Jenkins Integration`
   - **Expiration**: Choose appropriate duration
   - **Scopes**: Select:
     - `repo` (Full control of private repositories)
     - `admin:repo_hook` (Read and write repository hooks)
     - `user:email` (Access user email addresses)

### Add Token to Jenkins
1. Go to **Manage Jenkins > Manage Credentials**
2. Select appropriate domain (usually Global)
3. Click **Add Credentials**
4. Configure:
   - **Kind**: Secret text
   - **Secret**: Your GitHub token
   - **ID**: `github-token`
   - **Description**: GitHub Personal Access Token

## 3. Configure GitHub Webhook

### Add Webhook in Repository
1. Go to your GitHub repository
2. Click **Settings > Webhooks**
3. Click **Add webhook**
4. Configure webhook:

```
Payload URL: http://your-jenkins-server:8080/github-webhook/
Content type: application/json
Secret: (leave empty or add shared secret)
SSL verification: Enable SSL verification (if using HTTPS)
```

### Select Events
Choose which events should trigger the webhook:
- **Just the push event** (recommended for basic CI/CD)
- **Send me everything** (for advanced workflows)
- **Let me select individual events**:
  - ✓ Pushes
  - ✓ Pull requests (optional)
  - ✓ Releases (optional)

### Active
- ✓ **Active** - Enable the webhook

## 4. Local Development with ngrok

If Jenkins is running locally, use ngrok to expose it:

### Install ngrok
```bash
# Download from https://ngrok.com/download
# Or install via package manager
brew install ngrok  # macOS
choco install ngrok  # Windows
```

### Expose Jenkins
```bash
# Expose Jenkins on port 8080
ngrok http 8080

# Note the public URL (e.g., https://abc123.ngrok.io)
```

### Update Webhook URL
Use the ngrok URL in GitHub webhook:
```
Payload URL: https://abc123.ngrok.io/github-webhook/
```

## 5. Testing the Webhook

### Manual Test
Test webhook delivery in GitHub:
1. Go to **Settings > Webhooks**
2. Click on your webhook
3. Scroll to **Recent Deliveries**
4. Click **Redeliver** on any delivery
5. Check response status (should be 200)

### Push Test
```bash
# Make a test commit
echo "# Test webhook" >> README.md
git add README.md
git commit -m "Test Jenkins webhook trigger"
git push origin master
```

### Verify in Jenkins
1. Check if build was triggered automatically
2. Look for webhook payload in build logs
3. Verify build starts within seconds of push

## 6. Webhook Payload Example

GitHub sends this payload to Jenkins:

```json
{
  "ref": "refs/heads/master",
  "before": "abc123...",
  "after": "def456...",
  "repository": {
    "name": "Emotion-Detector",
    "full_name": "Faisal4355/Emotion-Detector",
    "clone_url": "https://github.com/Faisal4355/Emotion-Detector.git"
  },
  "pusher": {
    "name": "Faisal4355",
    "email": "faisal4355@example.com"
  },
  "commits": [
    {
      "id": "def456...",
      "message": "Test Jenkins webhook trigger",
      "author": {
        "name": "Faisal4355",
        "email": "faisal4355@example.com"
      }
    }
  ]
}
```

## 7. Advanced Webhook Configuration

### Branch Filtering
Configure Jenkins to only build specific branches:

```groovy
// In Jenkinsfile
pipeline {
    agent any
    
    stages {
        stage('Build') {
            when {
                anyOf {
                    branch 'master'
                    branch 'develop'
                    branch 'release/*'
                }
            }
            steps {
                // Build steps
            }
        }
    }
}
```

### Webhook Secret
For enhanced security, add a webhook secret:

1. **In GitHub webhook**: Add secret in "Secret" field
2. **In Jenkins**: Configure webhook validation

```groovy
// Validate webhook signature in Jenkinsfile
@Library('webhook-utils') _

pipeline {
    agent any
    
    stages {
        stage('Validate Webhook') {
            steps {
                script {
                    validateGitHubWebhook()
                }
            }
        }
    }
}
```

### Multiple Webhooks
Set up different webhooks for different purposes:

```
# Development webhook
Payload URL: http://jenkins-dev:8080/github-webhook/
Events: Push to develop branch

# Production webhook  
Payload URL: http://jenkins-prod:8080/github-webhook/
Events: Push to master branch

# PR webhook
Payload URL: http://jenkins-test:8080/github-webhook/
Events: Pull requests
```

## 8. Troubleshooting

### Common Issues

#### Webhook Not Triggering
1. **Check webhook deliveries** in GitHub
2. **Verify Jenkins URL** is accessible
3. **Check firewall rules** on Jenkins server
4. **Verify GitHub plugin** is installed and configured

#### 403 Forbidden Error
- Check Jenkins security settings
- Verify webhook URL format
- Ensure anonymous read access if needed

#### 404 Not Found Error
- Verify Jenkins URL path: `/github-webhook/`
- Check if GitHub plugin is installed
- Verify Jenkins is running

### Debug Commands

```bash
# Test webhook URL manually
curl -X POST http://your-jenkins-server:8080/github-webhook/ \
  -H "Content-Type: application/json" \
  -d '{"ref":"refs/heads/master"}'

# Check Jenkins logs
sudo tail -f /var/log/jenkins/jenkins.log

# Test GitHub connectivity
curl -H "Authorization: token YOUR_TOKEN" \
  https://api.github.com/repos/Faisal4355/Emotion-Detector/hooks
```

### Webhook Delivery Logs
GitHub provides detailed delivery logs:
1. Go to webhook settings
2. Click on **Recent Deliveries**
3. Check:
   - **Request headers**
   - **Request body** 
   - **Response status**
   - **Response headers**
   - **Response body**

## 9. Security Best Practices

### Jenkins Security
- Enable authentication and authorization
- Use HTTPS for Jenkins URL
- Restrict webhook access to GitHub IPs
- Regular security updates

### GitHub Security
- Use personal access tokens instead of passwords
- Set minimal required scopes on tokens
- Rotate tokens regularly
- Enable two-factor authentication

### Network Security
```bash
# Restrict webhook access to GitHub IPs
# Add to Jenkins server firewall
iptables -A INPUT -p tcp --dport 8080 -s 192.30.252.0/22 -j ACCEPT
iptables -A INPUT -p tcp --dport 8080 -s 185.199.108.0/22 -j ACCEPT
iptables -A INPUT -p tcp --dport 8080 -s 140.82.112.0/20 -j ACCEPT
```

## 10. Monitoring and Alerts

### Webhook Monitoring
Set up monitoring for webhook deliveries:
- Track delivery success rates
- Monitor response times
- Alert on failed deliveries

### Jenkins Build Monitoring
```groovy
// Add to Jenkinsfile
post {
    failure {
        slackSend(
            channel: '#ci-cd',
            message: "Build failed: ${env.JOB_NAME} - ${env.BUILD_NUMBER}"
        )
    }
}
```

This webhook setup ensures automatic CI/CD pipeline triggers whenever code is pushed to your repository.
