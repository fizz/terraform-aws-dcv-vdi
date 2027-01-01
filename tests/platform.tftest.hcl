# Run with: terraform init && terraform test
# Needs Terraform 1.7 or newer. The providers are mocks, so no AWS credentials are used.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }

  override_data {
    target = data.aws_ssm_parameter.windows_ami
    values = { value = "ami-0000000000windows" }
  }
  override_data {
    target = data.aws_ssm_parameter.ubuntu_ami
    values = { value = "ami-00000000000ubuntu" }
  }
  override_data {
    target = data.aws_ssm_parameter.amazon_linux_ami
    values = { value = "ami-00000000000amazon" }
  }
}

mock_provider "random" {}

variables {
  vpc_id    = "vpc-0123456789abcdef0"
  subnet_id = "subnet-0123456789abcdef0"
  vdi_users = {
    default = { username = "alice" }
    sized   = { username = "bob", data_volume_gb = 300 }
    pinned  = { username = "carol", ami = "ami-0123456789abcdef0" }
  }
}

run "amazon_linux" {
  command = plan

  variables {
    platform = "amazon-linux"
  }

  assert {
    condition     = data.aws_ssm_parameter.amazon_linux_ami[0].name == "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
    error_message = "The AMI must come from the AWS public parameter for the standard x86_64 image."
  }
  assert {
    condition     = length(data.aws_ssm_parameter.windows_ami) == 0 && length(data.aws_ssm_parameter.ubuntu_ami) == 0
    error_message = "Only the Amazon Linux parameter must be read."
  }
  assert {
    condition     = aws_instance.vdi["default"].ami == "ami-00000000000amazon"
    error_message = "The desktop must use the Amazon Linux AMI."
  }
  assert {
    condition     = aws_instance.vdi["pinned"].ami == "ami-0123456789abcdef0"
    error_message = "A desktop's own ami must win."
  }
  assert {
    condition     = one(aws_instance.vdi["default"].ebs_block_device).volume_size == 100
    error_message = "The data volume default must be 100 GiB on every platform."
  }
  assert {
    condition     = one(aws_instance.vdi["sized"].ebs_block_device).volume_size == 300
    error_message = "A desktop's own data_volume_gb must win."
  }
  assert {
    condition     = length(aws_instance.vdi["default"].cpu_options) == 0
    error_message = "Nested virtualization is for Windows only."
  }
  assert {
    condition     = strcontains(aws_instance.vdi["default"].user_data, "for unit in ssh.socket ssh.service sshd.socket sshd.service; do")
    error_message = "The boot script must turn off sshd, which is the service name on Amazon Linux."
  }
  assert {
    condition     = strcontains(aws_instance.vdi["default"].user_data, "systemctl mask \"$unit\"")
    error_message = "SSH must stay off after a reboot."
  }
}

run "ubuntu" {
  command = plan

  variables {
    platform = "ubuntu"
  }

  assert {
    condition     = aws_instance.vdi["default"].ami == "ami-00000000000ubuntu"
    error_message = "The desktop must use the Ubuntu AMI."
  }
  assert {
    condition     = one(aws_instance.vdi["default"].ebs_block_device).volume_size == 100
    error_message = "The data volume default must stay 100 GiB."
  }
  assert {
    condition     = one(aws_instance.vdi["sized"].ebs_block_device).volume_size == 300
    error_message = "A desktop's own data_volume_gb must win."
  }
  assert {
    condition     = strcontains(aws_instance.vdi["default"].user_data, "for unit in ssh.socket ssh.service sshd.socket sshd.service; do")
    error_message = "The boot script must turn off ssh.socket too, because it listens on port 22 on Ubuntu 24.04."
  }
  assert {
    condition     = strcontains(aws_instance.vdi["default"].user_data, "systemctl mask \"$unit\"")
    error_message = "SSH must stay off after a reboot."
  }
}

run "windows" {
  command = plan

  assert {
    condition     = aws_instance.vdi["default"].ami == "ami-0000000000windows"
    error_message = "windows must stay the default platform."
  }
  assert {
    condition     = one(aws_instance.vdi["default"].ebs_block_device).volume_size == 100
    error_message = "The data volume default must stay 100 GiB."
  }
  assert {
    condition     = length(aws_instance.vdi["default"].cpu_options) == 1
    error_message = "Nested virtualization must stay on."
  }
}

run "unknown_platform_is_rejected" {
  command = plan

  variables {
    platform = "al2023"
  }

  expect_failures = [var.platform]
}
