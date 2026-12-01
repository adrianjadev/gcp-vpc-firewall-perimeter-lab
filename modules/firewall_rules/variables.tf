variable "network_id" {
  type = string
}

variable "target_tags" {
  type = list(string)
}

variable "source_ranges" {
  type = list(string)
}

variable "enable_deny_http" {
  type    = bool
  default = true
}
