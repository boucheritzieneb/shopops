terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "vpc_id" {
  type    = string
  default = "vpc-0200a37235bd45028"
}

variable "public_subnet_id" {
  type    = string
  default = "subnet-0bfe2ac5e2d57cadd"
}

variable "ssh_allowed_cidr" {
  type    = string
  default = "105.235.134.153/32"
}

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.1-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_security_group" "jenkins" {
  name        = "shopops-jenkins-sg"
  description = "Security group for ShopOps Jenkins"
  vpc_id      = var.vpc_id

  ingress {
    description = "Jenkins UI and GitHub webhook"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH restricted to administrator IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "shopops-jenkins-sg"
    Project = "ShopOps"
  }
}

resource "aws_instance" "jenkins" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.small"
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [aws_security_group.jenkins.id]
  iam_instance_profile        = "LabInstanceProfile"
  associate_public_ip_address = true

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  user_data_replace_on_change = true

  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail
    exec > >(tee /var/log/shopops-jenkins-setup.log | logger -t shopops-jenkins-setup -s 2>/dev/console) 2>&1

    dnf update -y
    dnf install -y java-21-amazon-corretto wget git docker tar gzip unzip

    # Install AWS CLI v2
    cd /tmp
    curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip -q awscliv2.zip
    ./aws/install

    # Install kubectl compatible with the EKS 1.33 cluster
    curl -LO https://dl.k8s.io/release/v1.33.0/bin/linux/amd64/kubectl
    install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

    # Install Trivy
    cat > /etc/yum.repos.d/trivy.repo <<'TRIVY'
    [trivy]
    name=Trivy repository
    baseurl=https://aquasecurity.github.io/trivy-repo/rpm/releases/$basearch/
    enabled=1
    gpgcheck=0
    TRIVY

    dnf install -y trivy

    # Install Jenkins LTS
    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key

    cat > /etc/yum.repos.d/jenkins.repo <<'JENKINS'
    [jenkins]
    name=Jenkins-stable
    baseurl=https://pkg.jenkins.io/redhat-stable
    gpgcheck=1
    gpgkey=https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
    enabled=1
    JENKINS

    dnf install -y jenkins

    # Start Docker and allow Jenkins to use it
    systemctl enable --now docker
    usermod -aG docker jenkins

    # Start Jenkins
    systemctl enable --now jenkins

    echo "ShopOps Jenkins installation script completed"
  EOF

  tags = {
    Name    = "shopops-jenkins"
    Project = "ShopOps"
    Role    = "CI-CD"
  }
}

output "jenkins_instance_id" {
  value = aws_instance.jenkins.id
}

output "jenkins_public_ip" {
  value = aws_instance.jenkins.public_ip
}

output "jenkins_url" {
  value = "http://${aws_instance.jenkins.public_ip}:8080"
}


