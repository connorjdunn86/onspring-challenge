terraform {
  required_providers {
    incus = {
      source = "lxc/incus"
    }
  }
}

provider "incus" {}

resource "incus_instance" "web" {
  name  = "web-0"
  image = "images:ubuntu/24.04/cloud"

  config = {
    "cloud-init.user-data" = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      index_html_b64 = filebase64("${path.module}/index.html")
    })
  }

  device {
    name = "http"
    type = "proxy"
    properties = {
      listen  = "tcp:0.0.0.0:8080"
      connect = "tcp:127.0.0.1:80"
    }
  }
}

output "url" {
  value = "http://localhost:8080"
}
