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

  config = {
    "cloud-init.user-data" = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      index_html_b64 = filebase64("${path.module}/index.html")
    })
  }
}
