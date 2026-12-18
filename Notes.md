install wsl
wsl --install

install wsl vs code extension
code --install-extension ms-vscode-remote.remote-wsl

install vs code on wsl 
code 

install incus 
sudo apt update 
sudo apt install -y incus 

sudo usermod -aG incus-admin $USER
sudo apt install -y util-linux-extra
newgrp incus-admin
incus admin init --minimal      # creates a default storage pool and the incusbr0 bridge
incus version
incus launch images:ubuntu/24.04 test1
incus list
incus exec test1 -- bash
    apt update && apt install -y curl to confirm internet connection 

install terraform on wsl 
Tools for verifying the signing key
sudo apt update && sudo apt install -y gnupg wget
Add HashiCorp's signing key
wget -O- https://apt.releases.hashicorp.com/gpg | \
  sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
Add the repository (picks up "resolute" automatically)
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo $VERSION_CODENAME) main" | \
  sudo tee /etc/apt/sources.list.d/hashicorp.list
Install
sudo apt update && sudo apt install -y terraform
Verify
terraform version
Terraform v1.17.3
on linux_amd64

create git repo 
git init -b main
sudo apt install -y gh
cat > .gitignore <<'EOF'
.terraform/
*.tfstate
*.tfstate.*
crash.log
*.tfvars
!example.tfvars
EOF
git config --global user.email "connordunn86@gmail.com"
git config --global user.name "connorjdunn86"
git add .gitignore
git commit -m "Initial commit: add .gitignore"
git switch -c tf-creation
cp /home/connor/index.html .
sudo apt install -y vim 

terraform creation
vim main.tf 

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

required_providers says which plugin you need. terraform download lxc/incus from the registry when you run terraform init 
provider "incus" {} block configures that plugin. it sets where and how the plugin connects. empty means use the local incus daemon on this machine. the plugin is what makes the api calls 
the resource block describe what i want to exist 

terraform fmt
terraform init 
terraform plan
terraform apply 

incus list 
┌────────────────┬─────────┬───────────────────────┬───────────────────────────────────────────────┬───────────┬───────────┐
│      NAME      │  STATE  │         IPV4          │                     IPV6                      │   TYPE    │ SNAPSHOTS │
├────────────────┼─────────┼───────────────────────┼───────────────────────────────────────────────┼───────────┼───────────┤
│ nginx-instance │ RUNNING │ 10.114.165.13 (eth0)  │ fd42:3177:aca2:8dc:1266:6aff:fe83:a03f (eth0) │ CONTAINER │ 0         │
├────────────────┼─────────┼───────────────────────┼───────────────────────────────────────────────┼───────────┼───────────┤
│ test1          │ RUNNING │ 10.114.165.139 (eth0) │ fd42:3177:aca2:8dc:1266:6aff:fed4:a429 (eth0) │ CONTAINER │ 0         │
└────────────────┴─────────┴───────────────────────┴───────────────────────────────────────────────┴───────────┴───────────┘
connor@DESKTOP-8AJ6RC3:~/onspring-challenge$

terraform state list 
terraform state show incus_instance.web


git status          # .terraform/ and terraform.tfstate should NOT appear (the .gitignore is working)
git add index.html main.tf .terraform.lock.hcl
git commit -m "Add Terraform config for a single Incus container"
git push -u origin tf-creation

install nginx and copy over the html using cloud-init 
    set of first-boot instructions passed to the container 

#this is what installs nginx at boot 
cat > cloud-init.yaml.tftpl <<'EOF'
#cloud-config
package_update: true
packages:
  - nginx

write_files:
  - path: /var/www/html/index.html
    encoding: b64
    content: ${index_html_b64}
    owner: root:root
    permissions: '0644'
    defer: true

runcmd:
  - systemctl enable --now nginx
EOF

#this is how the container is created and how its copying the html file from wsl to the incus container 
cat > main.tf <<'EOF'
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
}
EOF

apply and recreate incus container
terraform fmt && terraform validate
terraform plan 

cloud-init only runs on first boot, so we need to force a fresh container 
terraform apply -replace=incus_instance.web

validate 
incus exec nginx-instance -- cloud-init status --wait   # waits until first boot finishes, should say "status: done"
incus list                                     # note nginx-instance IPv4 address 10.114.165.195
curl http://10.114.165.195                          # should print their HTML

commit 
git add cloud-init.yaml.tftpl main.tf
git commit -m "install nginx and deploy index.html via cloud-init"
git push

add port forwarding so that windows browser can view html 
cat > main.tf <<'EOF'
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
EOF

apply 
terraform fmt && terraform validate
terraform plan
terraform apply

incus can add a proxy device to a running container, and since cloud-init isn't changing, theres no need to rebuild

view it from windows browser:
    http://localhost:8080

git add main.tf
git commit -m "expose nginx on host port 8080 via Incus proxy device so that I can view in windows browser"
git push

teardown
terraform destroy
