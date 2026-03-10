provider "aws" {
  region = var.aws_region
}

# Data sources
data "aws_vpc" "main" {
  id = "vpc-xxxxx"
}

data "aws_subnet" "private_a" {
  id = "subnet-xxxxxxx"
}

# Security Group
resource "aws_security_group" "grafana_sg" {
  name        = "SG-grafana"
  description = "Security group for Grafana server"
  vpc_id      = data.aws_vpc.main.id

  # SSH para acesso
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.x.0.0/16"]  
  }

  # Grafana
  ingress {
    description = "Grafana access"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["10.x.0.0/16"]
  }

  # Saída livre (necessário para baixar imagens Docker)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "SG-grafana"
  }
}

# AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# EC2 Instance
resource "aws_instance" "grafana_ec2" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  subnet_id              = data.aws_subnet.private_a.id
  vpc_security_group_ids = [aws_security_group.grafana_sg.id]
  key_name               = var.key_name

  user_data = <<-EOF
              #!/bin/bash
              set -e
              
              # Atualizar sistema
              dnf update -y
              
              # Instalar Docker
              dnf install -y docker
              systemctl start docker
              systemctl enable docker
              usermod -aG docker ec2-user
              
              # Instalar Docker Compose v2
              mkdir -p /usr/local/lib/docker/cli-plugins
              curl -SL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 \
                -o /usr/local/lib/docker/cli-plugins/docker-compose
              chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
              
              # Criar estrutura de diretórios
              mkdir -p /opt/grafana-app
              mkdir -p /etc/grafana/provisioning/datasources
              mkdir -p /etc/grafana/provisioning/dashboards
              
              # Ajustar permissões (472 é o UID do grafana no container)
              chown -R 472:472 /etc/grafana
              chown -R ec2-user:ec2-user /opt/grafana-app
              
              echo "Setup completed!" > /var/log/user-data.log
              EOF

  tags = {
    Name = "Grafana-EC2"
    Env  = "production"
  }
}

# Outputs
output "instance_id" {
  value       = aws_instance.grafana_ec2.id
  description = "ID da instância EC2"
}

output "private_ip" {
  value       = aws_instance.grafana_ec2.private_ip
  description = "IP privado da instância"
}
