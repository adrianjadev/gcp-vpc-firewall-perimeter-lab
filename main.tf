terraform {
  required_version = ">= 1.5.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

module "vpc_network" {
  source = "./modules/vpc_network"

  network_name = var.network_name
  subnet_name  = var.subnet_name
  subnet_cidr  = var.subnet_cidr
  region       = var.region
}

module "web_server" {
  source = "./modules/web_server"

  instance_name = var.instance_name
  machine_type  = var.machine_type
  zone          = var.zone
  subnetwork_id = module.vpc_network.subnet_id
  internal_ip   = var.web_server_internal_ip
  network_tags  = var.target_tags
}

module "firewall_rules" {
  source = "./modules/firewall_rules"

  network_id       = module.vpc_network.network_id
  target_tags      = var.target_tags
  source_ranges    = var.allowed_source_ranges
  enable_deny_http = var.enable_deny_http
}
