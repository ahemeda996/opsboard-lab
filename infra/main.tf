terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.60" }
  }
}

provider "aws" { region = var.region }

variable "region" { default = "us-east-1" }
variable "my_ip" { type = string }
variable "key_name" { default = "opsboard" }
variable "image" { type = string }
variable "checks" { default = "https://example.com,https://www.google.com" }

data "aws_vpc" "default" { default = true }

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_security_group" "ops" {
  name   = "opsboard-lab"
  vpc_id = data.aws_vpc.default.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  # Open so GitHub Actions can deploy (key login only)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "node" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.ops.id]
  key_name               = var.key_name
  root_block_device {
    volume_size = 16
    volume_type = "gp3"
  }
  user_data = templatefile("${path.module}/cloud-init.sh", { image = var.image, checks = var.checks })
  tags      = { Name = "opsboard-lab-node" }
}

output "public_ip" { value = aws_instance.node.public_ip }
output "url" { value = "http://${aws_instance.node.public_ip}" }
