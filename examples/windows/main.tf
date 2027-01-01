# Example: one Windows desktop that can run Docker, with a public hostname and a Let's Encrypt certificate.
# Works in any AWS account. Fill in the values marked below.

terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = {
      source = "hashicorp/aws"
      # The module itself requires >= 6.0 (cpu_options.nested_virtualization and the
      # aws_region data source's `region` attribute). An example pinned lower than the
      # module it calls resolves to a provider the module cannot use.
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "vdi" {
  source = "../../"

  name = "dcv-vdi"

  # --- fill these in for your account ---
  vpc_id                = "vpc-xxxxxxxxxxxxxxxxx"
  subnet_id             = "subnet-xxxxxxxxxxxxxxxxx" # must reach the internet (IGW/NAT)
  allowed_ingress_cidrs = ["203.0.113.4/32"]         # your IP — never 0.0.0.0/0
  route53_zone_id       = "Zxxxxxxxxxxxxxxxxxxxx"
  letsencrypt_email     = "you@example.com"

  vdi_users = {
    me = {
      username = "me"
      hostname = "my-vdi.example.com" # gets a Route53 A record + LE cert
      # instance_type = "m8i-flex.xlarge"   # override defaults if needed
    }
  }

  tags = { Project = "dcv-vdi-demo" }
}

output "dcv_urls" {
  value = module.vdi.dcv_urls
}

output "admin_password_ssm_parameters" {
  description = "Read these with: aws ssm get-parameter --name <path> --with-decryption"
  value       = module.vdi.admin_password_ssm_parameters
}
