provider "aws" {
  region = "eu-north-1" # Stockholm
}

data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 2. SECURITY GROUP (Firewall)
resource "aws_security_group" "devops_sg" {
  name        = "devops-interview-sg-monitoring-final"
  description = "Allow SSH, HTTP, and Netdata Monitoring"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP App"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # --- MONITORING PORT ---
  ingress {
    description = "Netdata Dashboard"
    from_port   = 19999
    to_port     = 19999
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 3. KEY PAIR
resource "aws_key_pair" "deployer" {
  key_name   = "terraform-deployer-key-final"
  public_key = file("tf-key.pub")
}

# 4. THE SERVER
resource "aws_instance" "app_server" {
  ami           = data.aws_ami.amazon_linux_2023.id 
  instance_type = "t3.micro" 
  
  key_name      = aws_key_pair.deployer.key_name
  security_groups = [aws_security_group.devops_sg.name]

  # --- Script to automatically setup docker---
  user_data = <<-EOF
              #!/bin/bash
              # A. Create Swap File (Prevents Server Crash on Low RAM)
              dd if=/dev/zero of=/swapfile bs=128M count=16
              chmod 600 /swapfile
              mkswap /swapfile
              swapon /swapfile
              echo "/swapfile swap swap defaults 0 0" >> /etc/fstab

              # B. Install Updates & Docker
              dnf update -y
              dnf install -y docker git
              service docker start
              usermod -a -G docker ec2-user

              # C. Install Netdata (Monitoring)
              # Installs the agent and starts the dashboard on Port 19999
              wget -O /tmp/netdata-kickstart.sh https://my-netdata.io/kickstart.sh
              sh /tmp/netdata-kickstart.sh --non-interactive --stable-channel
              EOF

  tags = {
    Name = "DevOps-Interview-Monitoring-Final"
  }
}