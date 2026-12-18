# Onspring DevOps Code Challenge

Using Terraform and an Incus container in my local WSL environment, I have hosted the `index.html` file you provided.

> I've also included my notes page in this repo so you can see the exact commands I used as I worked through this.

## Overview

This repo contains the Terraform files I created to spin up an Incus container that installs nginx and copies over the `index.html` file at first boot.

I included port forwarding so you can view the page in your Windows browser at **http://localhost:8080** once the container is created.

## Architecture

```
Windows browser → WSL (localhost:8080) → Incus proxy device → nginx-instance container (port 80) → nginx → index.html
```

## Prerequisites

- WSL with Ubuntu (or a native Linux machine)
- Incus installed and initialized
- Terraform installed

### 1. Install WSL (PowerShell, as Administrator)

```powershell
wsl --install
```

### 2. Install Incus (inside WSL)

```bash
sudo apt update
sudo apt install -y incus
sudo usermod -aG incus-admin $USER
sudo apt install -y util-linux-extra   # provides newgrp on Ubuntu 26.04
newgrp incus-admin                     # or close and reopen the terminal
incus admin init --minimal             # creates a default storage pool and the incusbr0 bridge
incus version
```

### 3. Install Terraform (inside WSL)

```bash
sudo apt update && sudo apt install -y gnupg wget
wget -O- https://apt.releases.hashicorp.com/gpg | \
  sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo $VERSION_CODENAME) main" | \
  sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y terraform
terraform version
```

## How to Run

```bash
git clone https://github.com/connorjdunn86/onspring-challenge.git
cd onspring-challenge

terraform init       # downloads the lxc/incus provider
terraform fmt
terraform validate
terraform plan
terraform apply
```

## Validate

```bash
incus list                                             # nginx-instance should be RUNNING
incus exec nginx-instance -- cloud-init status --wait  # waits for the nginx install to finish
curl http://localhost:8080                             # should return the HTML page contents
```

Then open **http://localhost:8080** in your Windows browser.

## Teardown

```bash
terraform destroy
```

## How It Works

| File | Purpose |
|---|---|
| `main.tf` | Declares the Incus provider, creates the container, passes in the cloud-init config, embeds `index.html`, and sets up port forwarding with a proxy device |
| `cloud-init.yaml.tftpl` | First-boot instructions for the container: installs nginx and writes `index.html` to `/var/www/html` |
| `index.html` | The page provided by Onspring |

## Design Choices

- **nginx** – lightweight and fast, good for serving a static file
- **Terraform** – I am more familiar with CloudFormation, but I know this is what you primarily use and wanted a chance to experiment with it
- **cloud-init** – built into the image and runs automatically on first boot
- **Incus** – runs locally and has a Terraform provider

## AI Disclosure

I used Claude while working through this to better understand Terraform and to generate my IaC files. This README is written in my own words, and the design decisions were my own, along with the suggestions given in the Onspring README.
