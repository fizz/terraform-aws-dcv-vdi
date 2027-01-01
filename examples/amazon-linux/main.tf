# Example: one private Amazon Linux 2023 desktop, ready for the vdi-furnish Linux playbook.

terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "vdi" {
  source = "../../"

  name     = "workspace"
  platform = "amazon-linux"

  # --- fill these in for your account ---
  vpc_id    = "vpc-xxxxxxxxxxxxxxxxx"
  subnet_id = "subnet-xxxxxxxxxxxxxxxxx" # private, with a NAT route

  assign_public_ip = false

  vdi_users = {
    alice = {
      username = "alice"
    }
  }
}

output "instance_ids" {
  value = module.vdi.instance_ids
}
