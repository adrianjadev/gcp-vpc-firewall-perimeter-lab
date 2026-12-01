variable "project_id" {
  description = "Google Cloud Project ID where resources will be deployed."
  type        = string
}

variable "region" {
  description = "Google Cloud region for the VPC subnet."
  type        = string
  default     = "us-east4"
}

variable "zone" {
  description = "Google Cloud zone for the Apache web server VM."
  type        = string
  default     = "us-east4-c"
}

variable "network_name" {
  description = "Name of the custom-mode VPC network."
  type        = string
  default     = "vpc-net"
}

variable "subnet_name" {
  description = "Name of the flow-log-enabled subnet."
  type        = string
  default     = "vpc-subnet"
}

variable "subnet_cidr" {
  description = "Primary IPv4 CIDR range for vpc-subnet."
  type        = string
  default     = "10.1.3.0/24"
}

variable "instance_name" {
  description = "Name of the demo Apache web server Compute Engine instance."
  type        = string
  default     = "web-server"
}

variable "machine_type" {
  description = "Compute Engine machine type."
  type        = string
  default     = "e2-micro"
}

variable "web_server_internal_ip" {
  description = "Static internal IP within vpc-subnet matching the lab topology."
  type        = string
  default     = "10.1.3.2"
}

variable "target_tags" {
  description = "Network tags applied to web-server and targeted by firewall rules."
  type        = list(string)
  default     = ["http-server"]
}

variable "allowed_source_ranges" {
  description = "Source IPv4 CIDR ranges for ingress firewall evaluation (restrict to your IP/32 or IAP in production)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_deny_http" {
  description = "Set to false for Phase 1 (HTTP allowed + VPC Flow Logs) and true for Phase 2 (HTTP denied + Firewall Logs)."
  type        = bool
  default     = true
}
