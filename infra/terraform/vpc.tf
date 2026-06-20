module "main_vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = "main_vpc"
  cidr = "10.0.0.0/16"

  azs = ["eu-north-1a"]

  private_subnets = ["10.0.1.0/24"]
  public_subnets  = ["10.0.101.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true
  create_igw         = true
}

module "monitoring_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.0"

  name        = "monitoring-sg"
  description = "Security Group for monitoring access"
  vpc_id      = module.main_vpc.vpc_id

  ingress_cidr_blocks = ["0.0.0.0/0"]
  ingress_rules       = ["ssh-tcp"]

  ingress_with_cidr_blocks = [
    {
      from_port   = 9090
      to_port     = 9090
      protocol    = "tcp"
      description = "Prometheus UI"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  egress_rules = ["all-all"]
}

module "internal_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.0"

  name        = "internal-sg"
  description = "Security Group for internal communication"
  vpc_id      = module.main_vpc.vpc_id

  ingress_cidr_blocks = [module.main_vpc.vpc_cidr_block]
  ingress_rules       = ["ssh-tcp"]

  egress_rules = ["all-all"]

  egress_with_self = [
    { rule = "all-all" }
  ]
  ingress_with_self = [
    { rule = "all-all" }
  ]
}
module "app_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.0"

  name        = "app-sg"
  description = "Security Group for Python application access"
  vpc_id      = module.main_vpc.vpc_id

  ingress_cidr_blocks = ["0.0.0.0/0"]
  ingress_rules       = ["ssh-tcp"]

  ingress_with_cidr_blocks = [
    {
      from_port   = 5000
      to_port     = 5000
      protocol    = "tcp"
      description = "Python Flask Application"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  egress_rules = ["all-all"]
}
