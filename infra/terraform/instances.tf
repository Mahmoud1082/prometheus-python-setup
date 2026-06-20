locals {
  nodes = {
    "monitoring" = {
      type   = "t3.micro"
      role   = "monitoring"
      public = true
    }
    "python-app" = {
      type   = "t3.micro"
      role   = "python-app"
      public = true
    }
    "node2" = {
      type   = "t3.micro"
      role   = "node2"
      public = false
    }
  }
}

resource "aws_iam_role" "ec2_role" {
  name = "ec2-role-monitoring"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2_instance_profile" {
  name = "ec2-instance-profile-monitoring"
  role = aws_iam_role.ec2_role.name
}

data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  owners = ["099720109477"] # Canonical
}

resource "aws_instance" "infra" {
  for_each = local.nodes

  ami                  = data.aws_ami.ubuntu.id
  instance_type        = each.value.type
  iam_instance_profile = aws_iam_instance_profile.ec2_instance_profile.name

  subnet_id = each.value.public ? module.main_vpc.public_subnets[0] : module.main_vpc.private_subnets[0]

  vpc_security_group_ids = each.value.role == "monitoring" ? [
    module.internal_sg.security_group_id,
    module.monitoring_sg.security_group_id
  ] : each.value.role == "python-app" ? [
    module.internal_sg.security_group_id,
    module.app_sg.security_group_id
  ] : [
    module.internal_sg.security_group_id
  ]

  associate_public_ip_address = each.value.public

  key_name = var.ssh_key_name

  tags = {
    Name = each.key
    Role = each.value.role
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional"
  }
}
