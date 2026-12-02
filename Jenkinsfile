pipeline {
    agent any

    environment {
        AWS_REGION = 'us-east-1'
        CLUSTER = 'retail-store'
    }

    stages {
        stage('Build Docker Image') {
            steps {
                script {
                    env.AWS_ACCOUNT = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()

                    env.ECR_REPO = "${env.AWS_ACCOUNT}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/retail-store-sample-ui"

                    sh "docker build -t ${env.ECR_REPO}:${BUILD_NUMBER} src/ui"
                }
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh """
                    TRIVY_TMPDIR="/var/lib/jenkins/trivy-tmp-${BUILD_NUMBER}"
                    mkdir -p "\$TRIVY_TMPDIR"
                    trap 'rm -rf "\$TRIVY_TMPDIR"' EXIT

                    export TMPDIR="\$TRIVY_TMPDIR"

                    trivy image --severity HIGH,CRITICAL --exit-code 0 ${env.ECR_REPO}:${BUILD_NUMBER}
                """
            }
        }

        stage('Push to Amazon ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} |
                    docker login --username AWS --password-stdin ${ECR_REPO}

                    docker push ${ECR_REPO}:${BUILD_NUMBER}
                """
            }
        }

        stage('Deploy to Amazon EKS') {
            steps {
                sh """
                    aws eks update-kubeconfig --name ${CLUSTER} --region ${AWS_REGION}

                    kubectl set image deployment/ui ui=${ECR_REPO}:${BUILD_NUMBER} -n retail

                    kubectl rollout status deployment/ui -n retail --timeout=180s
                """
            }
        }
    }

    post {
        always {
            cleanWs()
        }
    }
}
