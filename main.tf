terraform {
  required_providers {
    incus = {
      source = "lxc/incus"
    }
  }
}

provider "incus" {}

resource "incus_instance" "web" {
  name  = "nginx-instance"
  image = "images:ubuntu/24.04/cloud"
}
