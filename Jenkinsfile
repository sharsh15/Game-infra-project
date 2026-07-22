pipeline {
    agent any

    parameters {
        string(name: 'image_tag', defaultValue: 'v', description: 'The tag to use for the image')
        booleanParam(name: 'force_push', defaultValue: false, description: 'Force push the image even if it already exists')
        
        // Region deployment options
        booleanParam(name: 'deploy_india', defaultValue: false, description: 'Deploy to India (ap-south-1)')
        booleanParam(name: 'deploy_virginia', defaultValue: false, description: 'Deploy to N.Virginia (us-east-1)')
        booleanParam(name: 'deploy_frankfurt', defaultValue: false, description: 'Deploy to Frankfurt (eu-central-1)')
        booleanParam(name: 'deploy_seoul', defaultValue: false, description: 'Deploy to Seoul (ap-northeast-2)')
    }

    environment {
        // ECR — primary registry (ap-south-1). Replication pushes to all other regions automatically.
        AWS_ACCOUNT_ID  = "YOUR_AWS_ACCOUNT_ID"
        ECR_REGION      = "ap-south-1"
        ECR_REPO        = "game-backend"
        ECR_REGISTRY    = "${AWS_ACCOUNT_ID}.dkr.ecr.${ECR_REGION}.amazonaws.com"
        IMAGE_NAME      = "${ECR_REGISTRY}/${ECR_REPO}"
        IMAGE_TAG       = "${params.image_tag}"
        NAMESPACE       = "game-app"

        // India region
        CLUSTER_INDIA   = "eks_cluster_ap_south_1"
        REGION_INDIA    = "ap-south-1"
        ECR_INDIA       = "${AWS_ACCOUNT_ID}.dkr.ecr.ap-south-1.amazonaws.com/${ECR_REPO}"

        // N.Virginia region
        CLUSTER_VIRGINIA  = "eks_cluster_us_east_1"
        REGION_VIRGINIA   = "us-east-1"
        ECR_VIRGINIA      = "${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com/${ECR_REPO}"

        // Frankfurt region
        CLUSTER_FRANKFURT = "eks_cluster_eu_central_1"
        REGION_FRANKFURT  = "eu-central-1"
        ECR_FRANKFURT     = "${AWS_ACCOUNT_ID}.dkr.ecr.eu-central-1.amazonaws.com/${ECR_REPO}"

        // Seoul region
        CLUSTER_SEOUL   = "eks_cluster_ap_northeast_2"
        REGION_SEOUL    = "ap-northeast-2"
        ECR_SEOUL       = "${AWS_ACCOUNT_ID}.dkr.ecr.ap-northeast-2.amazonaws.com/${ECR_REPO}"

        // SonarQube configuration
        SONAR_HOST_URL      = "http://localhost:9000"
        SONAR_PROJECT_KEY   = "game-backend"
        // SONAR_TOKEN is injected at runtime via Jenkins credentials — never hardcode it here

        // Email configuration
        EMAIL_RECIPIENTS = 'devops@example.com'
    }

    stages {
        stage('1. Git checkout') {
            steps {
                echo "Checking out the code from the repository"
                git branch: 'devops',
                    url: 'https://github.com/satyam-exosphere-interactive/game-project.git',
                    credentialsId: 'git-credentials'
            }
        }

        // stage('2. Test & Coverage') {
        //     steps {
        //         echo "Running Jest tests with coverage"
        //         sh 'npm install'
        //         sh 'npx jest --coverage'
        //     }
        // }

        stage('3. SonarQube Analysis') {
            steps {
                echo "Running SonarQube analysis"
                script {
                    def scannerHome = tool 'SonarQubeScanner'
                    withCredentials([string(credentialsId: 'sonarqube', variable: 'SONAR_TOKEN')]) {
                        withSonarQubeEnv('SonarQube') {
                            sh "${scannerHome}/bin/sonar-scanner"
                        }
                    }
                }
            }
        }

        stage('4. Quality Gate') {
            steps {
                echo "Waiting for SonarQube Quality Gate (non-blocking, up to 15 min)"
                catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE') {
                    script {
                        try {
                            timeout(time: 15, unit: 'MINUTES') {
                                def qualityGate = waitForQualityGate abortPipeline: false
                                if (qualityGate.status != 'OK') {
                                    echo "Quality Gate Status: ${qualityGate.status}"
                                    echo "Check SonarQube dashboard: ${SONAR_HOST_URL}/dashboard?id=${SONAR_PROJECT_KEY}"
                                } else {
                                    echo "Quality Gate passed!"
                                }
                            }
                        } catch (org.jenkinsci.plugins.workflow.steps.FlowInterruptedException e) {
                            echo "Quality Gate timed out — SonarQube CE still processing"
                            echo "Check manually: ${SONAR_HOST_URL}/dashboard?id=${SONAR_PROJECT_KEY}"
                        } catch (Exception e) {
                            echo "Quality Gate check failed: ${e.getMessage()}"
                        }
                    }
                }
            }
        }

        stage('5. Validate image tag') {
            steps {
                script {
                    if (!params.image_tag?.trim()) {
                        error("ERROR: 'image_tag' parameter is required and cannot be empty!")
                    }
                    echo "Using image tag: ${params.image_tag}"

                    if (!params.deploy_india && !params.deploy_virginia && !params.deploy_frankfurt && !params.deploy_seoul) {
                        echo "WARNING: No deployment regions selected. Will build and push the image, but not deploy it."
                    }
                }
            }
        }

        stage('6. Check if image exists') {
            steps {
                script {
                    def imageExists = sh(
                        script: "docker image inspect ${IMAGE_NAME}:${IMAGE_TAG} >/dev/null 2>&1",
                        returnStatus: true
                    ) == 0

                    if (imageExists) {
                        env.SKIP_BUILD = 'true'
                        echo "Image ${IMAGE_NAME}:${IMAGE_TAG} already exists locally. Skipping build."
                    } else {
                        env.SKIP_BUILD = 'false'
                        echo "Image ${IMAGE_NAME}:${IMAGE_TAG} not found locally. Will build it."
                    }
                }
                sh "docker images"
            }
        }

        stage('7. Build the backend image') {
            when {
                expression { return env.SKIP_BUILD == 'false' }
            }
            steps {
                echo "Building the Docker image: ${IMAGE_NAME}:${IMAGE_TAG}"
                sh "docker build -t ${IMAGE_NAME}:${IMAGE_TAG} ."
                sh "docker images"
            }
        }

        stage('8. Trivy Security Scan') {
            when {
                expression { return env.SKIP_BUILD == 'false' || params.force_push == true }
            }
            steps {
                echo "Running Trivy vulnerability scan on built image"
                script {
                    def trivyResult = sh(
                        script: """
                            docker run --rm \
                              -v /var/run/docker.sock:/var/run/docker.sock \
                              -v \$HOME/.cache/trivy:/root/.cache/ \
                              aquasec/trivy:latest image \
                              --exit-code 1 \
                              --severity HIGH,CRITICAL \
                              --ignore-unfixed \
                              --format table \
                              ${IMAGE_NAME}:${IMAGE_TAG}
                        """,
                        returnStatus: true
                    )

                    if (trivyResult != 0) {
                        error("Trivy found fixable HIGH/CRITICAL CVEs — push blocked. Fix the vulnerabilities and rebuild.")
                    } else {
                        echo "Trivy scan passed — no fixable HIGH/CRITICAL CVEs found."
                    }
                }
            }
        }

        stage('9. Push image to ECR') {
            when {
                expression { return env.SKIP_BUILD == 'false' || params.force_push == true }
            }
            steps {
                echo "Logging in to ECR and pushing image"
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-credentials']]) {
                    sh """
                        # Authenticate Docker to ECR primary region (ap-south-1)
                        aws ecr get-login-password --region ${ECR_REGION} | \
                            docker login --username AWS --password-stdin ${ECR_REGISTRY}

                        # Push to ECR primary — replication handles all other regions automatically
                        docker push ${IMAGE_NAME}:${IMAGE_TAG}

                        echo "Image pushed: ${IMAGE_NAME}:${IMAGE_TAG}"
                        echo "ECR replication will propagate to: us-east-1, eu-central-1, ap-northeast-2, ap-southeast-1, us-west-1"
                    """
                }
            }
        }

        stage('10. Deploy to India Region') {
            when {
                expression { return params.deploy_india }
            }
            steps {
                echo "Deploying to India region (${REGION_INDIA})"
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-credentials']]) {
                    sh """
                        export AWS_DEFAULT_REGION=${REGION_INDIA}
                        aws eks update-kubeconfig --name ${CLUSTER_INDIA} --region ${REGION_INDIA}
                        kubectl set image deployment/game-backend game-backend=${ECR_INDIA}:${IMAGE_TAG} -n ${NAMESPACE}
                        kubectl rollout status deployment/game-backend -n ${NAMESPACE}
                    """
                }
            }
        }

        stage('11. Deploy to N.Virginia Region') {
            when {
                expression { return params.deploy_virginia }
            }
            steps {
                echo "Deploying to N.Virginia region (${REGION_VIRGINIA})"
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-credentials']]) {
                    sh """
                        export AWS_DEFAULT_REGION=${REGION_VIRGINIA}
                        aws eks update-kubeconfig --name ${CLUSTER_VIRGINIA} --region ${REGION_VIRGINIA}
                        kubectl set image deployment/game-backend game-backend=${ECR_VIRGINIA}:${IMAGE_TAG} -n ${NAMESPACE}
                        kubectl rollout status deployment/game-backend -n ${NAMESPACE}
                    """
                }
            }
        }

        stage('12. Deploy to Frankfurt Region') {
            when {
                expression { return params.deploy_frankfurt }
            }
            steps {
                echo "Deploying to Frankfurt region (${REGION_FRANKFURT})"
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-credentials']]) {
                    sh """
                        export AWS_DEFAULT_REGION=${REGION_FRANKFURT}
                        aws eks update-kubeconfig --name ${CLUSTER_FRANKFURT} --region ${REGION_FRANKFURT}
                        kubectl set image deployment/game-backend game-backend=${ECR_FRANKFURT}:${IMAGE_TAG} -n ${NAMESPACE}
                        kubectl rollout status deployment/game-backend -n ${NAMESPACE}
                    """
                }
            }
        }

        stage('13. Deploy to Seoul Region') {
            when {
                expression { return params.deploy_seoul }
            }
            steps {
                echo "Deploying to Seoul region (${REGION_SEOUL})"
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-credentials']]) {
                    sh """
                        export AWS_DEFAULT_REGION=${REGION_SEOUL}
                        aws eks update-kubeconfig --name ${CLUSTER_SEOUL} --region ${REGION_SEOUL}
                        kubectl set image deployment/game-backend game-backend=${ECR_SEOUL}:${IMAGE_TAG} -n ${NAMESPACE}
                        kubectl rollout status deployment/game-backend -n ${NAMESPACE}
                    """
                }
            }
        }
    }

    post {
        always {
            script {
                env.BUILD_TIMESTAMP = new Date().format('yyyy-MM-dd HH:mm:ss')
                env.BUILD_DURATION = currentBuild.durationString
            }
            withCredentials([usernamePassword(credentialsId: 'Gmail-SMTP', usernameVariable: 'GMAIL_USER', passwordVariable: 'GMAIL_PASS')]) {
                emailext(
                    to: EMAIL_RECIPIENTS,
                    from: env.GMAIL_USER,
                    replyTo: env.GMAIL_USER,
                    subject: "Build ${currentBuild.currentResult}: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                    mimeType: 'text/html',
                    body: '${FILE,path="email-template.html"}',
                    attachLog: true
                )
            }
            echo "Pipeline completed. Email notifications attempted."
            echo "Cleaning up workspace"
            cleanWs()
        }
    }
}
