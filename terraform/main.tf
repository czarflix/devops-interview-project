provider "aws" {
  region = "eu-north-1" # Stockholm
}

# 1. FIND THE CORRECT OS AUTOMATICALLY
# This looks up "Amazon Linux 2023" exactly like you did manually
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
  name        = "devops-interview-sg-stockholm"
  description = "Allow SSH, HTTP, and Monitoring"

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

  ingress {
    description = "App Debug"
    from_port   = 8000
    to_port     = 8000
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
  key_name   = "terraform-deployer-key-stockholm"
  public_key = file("tf-key.pub")
}

# 4. THE SERVER
resource "aws_instance" "app_server" {
  # Uses the ID found in step 1
  ami           = data.aws_ami.amazon_linux_2023.id 
  
  # Set to t3.micro as per your manual success
  instance_type = "t3.micro" 
  
  key_name      = aws_key_pair.deployer.key_name
  security_groups = [aws_security_group.devops_sg.name]

  # Install Docker automatically
  user_data = <<-EOF
              #!/bin/bash
              dnf update -y
              dnf install -y docker git
              service docker start
              usermod -a -G docker ec2-user
              EOF

  tags = {
    Name = "DevOps-Interview-Stockholm"
  }
}