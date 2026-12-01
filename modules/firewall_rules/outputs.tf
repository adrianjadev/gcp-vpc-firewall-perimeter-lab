output "rule_names" {
  value = compact([
    google_compute_firewall.allow_http_ssh.name,
    var.enable_deny_http ? google_compute_firewall.deny_http[0].name : ""
  ])
}
