resource "aws_instance" "web" {
  ami           = var.ami
  instance_type = "t3.micro"

  tags = {
    Name = "web"
  }

  dynamic "ebs_block_device" {
    for_each = var.disks
    content {
      device_name = ebs_block_device.value
    }
  }
}

variable "disks" {
  type = list(string)
  default = [
    "/dev/sdb",
    "/dev/sdc",
  ]
}
