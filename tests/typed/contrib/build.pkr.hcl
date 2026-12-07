packer {
  required_plugins {
    docker = {
      version = ">= 1.1.0"
      source  = "github.com/hashicorp/docker"
    }
  }
}

variable "tags" {
  type = list(string)
  default = [
    "latest",
    "stable",
  ]
}

source "docker" "web" {
  image  = "debian:stable-slim"
  commit = true
}

build {
  sources = ["source.docker.web"]

  # What the image runs with.
  provisioner "shell" {
    environment_vars = ["MODE=production"]
    inline = [
      "apt-get update",
      "apt-get install --yes ${join(" ", var.tags)}",
    ]
  }
}
