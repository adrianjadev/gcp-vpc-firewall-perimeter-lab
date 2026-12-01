variable "instance_name" {
  type = string
}

variable "machine_type" {
  type = string
}

variable "zone" {
  type = string
}

variable "subnetwork_id" {
  type = string
}

variable "internal_ip" {
  type = string
}

variable "network_tags" {
  type = list(string)
}
