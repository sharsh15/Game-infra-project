# Jenkins Docker Pipeline Setup Guide

This document explains how to set up and use the Jenkins declarative pipeline for building and pushing Docker images of your game backend.

## 📋 Overview

The pipeline (`Jenkinsfile-docker`) provides a comprehensive solution for:

- **Fetching** source code from Git repository
- **Building** Docker images with multiple tags
- **Security scanning** using Trivy
- **Pushing** images to Docker Hub
- **Metadata management** with labels and build information

## 🚀 Features

### 🔧 Build Features
- **Multi-stage builds** with proper error handling
- **Multiple image tags** (build number, commit hash, version, environment)
- **Build metadata** embedded in image labels
- **Project validation** before building
- **Dependency installation** and testing

### 🔒 Security Features
- **Vulnerability scanning** with Trivy
- **Secure credential management** using Jenkins credentials
- **Image provenance** with Git commit information
- **Security reports** archived for audit

### 📊 Monitoring & Reporting
- **Comprehensive logging** with emojis for easy reading
- **Build summaries** with detailed information
- **Artifact archiving** for security reports
- **Cleanup procedures** to manage disk space

## 🛠️ Prerequisites

### Jenkins Setup
1. **Jenkins Server** with Docker support
2. **Required Plugins**:
   - Pipeline Plugin
   - Docker Pipeline Plugin
   - Credentials Plugin
   - Git Plugin

### System Requirements
- **Docker** installed on Jenkins agents
- **Internet access** for pulling base images and Trivy
- **Sufficient disk space** for image builds

### Required Credentials
Set up these credentials in Jenkins:

1. **Docker Hub Credentials** (`docker-hub-credentials`)
   - Type: Username with password
   - Username: Your Docker Hub username
   - Password: Your Docker Hub password or access token

2. **Git Credentials** (`git-credentials`) - if using private repository
   - Type: Username with password or SSH key

## 📁 File Structure

```
project/
├── game-project/
│   ├── package.json
│   ├── server.js
│   ├── Dockerfile
│   └── ... (other application files)
├── Devops-harsh/
│   ├── Jenkinsfile-docker          # New Docker-focused pipeline
│   ├── Jenkinsfile                 # Original pipeline
│   └── JENKINS-DOCKER-PIPELINE.md  # This documentation
└── README.md
```

## 🔧 Pipeline Configuration

### Environment Variables

Update these variables in the pipeline:

```groovy
environment {
    // Update with your Docker Hub repository
    DOCKER_IMAGE = 'harsh1510/game-project_app'
    
    // Update with your Git repository (if different)
    GIT_REPOSITORY = 'https://github.com/your-username/your-repo.git'
    
    // Update paths if your structure is different
    BUILD_CONTEXT = 'game-project'
    DOCKERFILE_PATH = 'game-project/Dockerfile'
}
```

### Pipeline Parameters

The pipeline supports these build parameters:

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `BUILD_TYPE` | Choice | development | Build environment (development/staging/production) |
| `RUN_TESTS` | Boolean | true | Run tests before building |
| `SECURITY_SCAN` | Boolean | true | Run vulnerability scanning |
| `PUSH_LATEST` | Boolean | false | Tag and push as 'latest' |
| `CLEANUP_LOCAL_IMAGES` | Boolean | true | Clean up local images after build |
| `CUSTOM_TAG` | String | '' | Optional custom tag |

## 🏷️ Image Tagging Strategy

The pipeline creates multiple tags for each image:

1. **Build Number**: `${BUILD_NUMBER}` (e.g., `123`)
2. **Git Commit**: `${GIT_SHORT_COMMIT}` (e.g., `abc1234`)
3. **Version**: `v${APP_VERSION}` (from package.json, e.g., `v1.0.0`)
4. **Environment**: `${BUILD_TYPE}` (e.g., `production`)
5. **Custom**: `${CUSTOM_TAG}` (if provided)
6. **Latest**: `latest` (only for production builds with PUSH_LATEST=true)

### Example Tags
For a production build of version 1.2.3:
- `harsh1510/game-project_app:45`
- `harsh1510/game-project_app:abc1234`
- `harsh1510/game-project_app:v1.2.3`
- `harsh1510/game-project_app:production`
- `harsh1510/game-project_app:latest` (if PUSH_LATEST=true)

## 🚀 Setting Up the Pipeline

### 1. Create Jenkins Job

1. Go to Jenkins → **New Item**
2. Enter job name: `game-backend-docker-build`
3. Select **Pipeline**
4. Click **OK**

### 2. Configure Pipeline

1. In **Pipeline** section:
   - **Definition**: Pipeline script from SCM
   - **SCM**: Git
   - **Repository URL**: Your Git repository URL
   - **Credentials**: Select your Git credentials (if private repo)
   - **Branch**: `*/main` or your default branch
   - **Script Path**: `Devops-harsh/Jenkinsfile-docker`

2. Enable **"This project is parameterized"**
3. **Save** the job

### 3. Set Up Credentials

Go to **Manage Jenkins → Manage Credentials → Global**:

#### Docker Hub Credentials
1. Click **Add Credentials**
2. **Kind**: Username with password
3. **ID**: `docker-hub-credentials`
4. **Username**: Your Docker Hub username
5. **Password**: Your Docker Hub password/token
6. **Description**: Docker Hub Credentials

#### Git Credentials (if needed)
1. Click **Add Credentials**
2. **Kind**: Username with password (or SSH Username with private key)
3. **ID**: `git-credentials`
4. **Credentials**: Your Git credentials

## ▶️ Running the Pipeline

### Manual Build
1. Go to your Jenkins job
2. Click **"Build with Parameters"**
3. Select your desired options:
   - **BUILD_TYPE**: Choose environment
   - **RUN_TESTS**: Enable/disable testing
   - **SECURITY_SCAN**: Enable/disable security scanning
   - **PUSH_LATEST**: Tag as latest (production only)
   - **CUSTOM_TAG**: Optional custom tag
4. Click **"Build"**

### Automated Triggers

Add webhooks or triggers as needed:

#### Git Webhook
1. In Jenkins job configuration
2. **Build Triggers** → **GitHub hook trigger** (if using GitHub)
3. Configure webhook in your Git repository

#### Scheduled Builds
1. **Build Triggers** → **Build periodically**
2. Use cron syntax (e.g., `H 2 * * *` for nightly builds)

## 📊 Pipeline Stages Explained

### 1. Pre-build Checks
- Validates Docker availability
- Checks disk space
- Displays build information

### 2. Checkout Code
- Cleans workspace
- Fetches latest code
- Extracts Git metadata

### 3. Validate Project Structure
- Verifies required files exist
- Reads package.json information
- Sets application version

### 4. Install Dependencies
- Installs Node.js dependencies
- Validates Node.js/npm versions
- Lists installed packages

### 5. Run Tests
- Runs linting (if available)
- Executes unit tests (if available)
- Continues build even if tests fail

### 6. Build Docker Image
- Creates multiple image tags
- Adds build metadata as labels
- Uses build arguments for metadata

### 7. Security Scan
- Installs Trivy scanner
- Scans for vulnerabilities
- Generates security reports

### 8. Push to Docker Hub
- Authenticates with Docker Hub
- Pushes all tagged images
- Provides push confirmation

### 9. Image Information
- Displays image sizes
- Shows layer information
- Lists image labels

## 🔍 Monitoring and Troubleshooting

### Build Logs
- Check Jenkins console output for detailed logs
- Look for stage-specific error messages
- Review emoji indicators for quick status

### Common Issues

#### Docker Permission Issues
```bash
# Add Jenkins user to docker group
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
```

#### Disk Space Issues
```bash
# Clean up Docker images
docker system prune -a -f

# Check disk space
df -h
```

#### Credential Issues
- Verify credentials are correctly configured in Jenkins
- Test Docker Hub login manually
- Check credential IDs match pipeline configuration

### Security Scan Issues
If Trivy installation fails:
```bash
# Manual Trivy installation
wget -qO- https://github.com/aquasecurity/trivy/releases/latest/download/trivy_Linux-64bit.tar.gz | tar xz
sudo mv trivy /usr/local/bin/
```

## 🔧 Customization Options

### Adding Notifications

Uncomment and configure notification sections in the pipeline:

#### Slack Notifications
```groovy
// Install Slack Notification Plugin
slackSend(
    channel: '#builds',
    message: "✅ Docker build successful: ${env.JOB_NAME} #${env.BUILD_NUMBER}"
)
```

#### Email Notifications
```groovy
// Install Email Extension Plugin
emailext(
    to: 'team@company.com',
    subject: 'Build Success',
    body: 'Docker build completed successfully'
)
```

### Custom Build Arguments

Add custom build arguments in the "Build Docker Image" stage:

```groovy
def buildArgs = [
    "--build-arg BUILD_DATE=${env.BUILD_DATE}",
    "--build-arg CUSTOM_ARG=value",
    // ... other build args
]
```

### Additional Security Scans

Add more security tools:

```groovy
// Example: Add hadolint for Dockerfile linting
sh 'hadolint ${env.DOCKERFILE_PATH} || true'
```

## 📈 Performance Optimization

### Build Cache
- Use multi-stage Dockerfiles
- Leverage Docker layer caching
- Consider using BuildKit

### Parallel Stages
- Run tests in parallel with other stages
- Use matrix builds for multiple environments

### Resource Management
- Configure appropriate agent labels
- Set resource limits in Jenkins
- Monitor build performance

## 🔒 Security Best Practices

1. **Use least privilege credentials**
2. **Regularly rotate Docker Hub tokens**
3. **Enable security scanning**
4. **Review vulnerability reports**
5. **Keep base images updated**
6. **Use specific image tags, not 'latest'**

## 📚 Additional Resources

- [Jenkins Pipeline Documentation](https://www.jenkins.io/doc/book/pipeline/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [Trivy Security Scanner](https://github.com/aquasecurity/trivy)
- [Docker Hub Documentation](https://docs.docker.com/docker-hub/)

This pipeline provides a robust, secure, and feature-rich solution for building and deploying your game backend Docker images! 🚀 