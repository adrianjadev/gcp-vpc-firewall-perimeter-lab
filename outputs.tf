output "web_server_external_ip" {
  description = "External IP address of web-server."
  value       = module.web_server.external_ip
}

output "web_server_http_url" {
  description = "Explicit HTTP URL (port 80) to test connectivity."
  value       = "http://${module.web_server.external_ip}/"
}

output "web_server_internal_ip" {
  description = "Internal IP address of web-server inside vpc-subnet."
  value       = module.web_server.internal_ip
}

output "firewall_rules_active" {
  description = "Active firewall rules managed by the firewall_rules module."
  value       = module.firewall_rules.rule_names
}

output "logs_explorer_vpc_flows_query" {
  description = "Logs Explorer query for Task 3 (VPC Flow Logs)."
  value       = <<-EOT
    resource.type="gce_subnetwork"
    log_name="projects/${var.project_id}/logs/compute.googleapis.com%2Fvpc_flows"
    jsonPayload.connection.dest_port=80
  EOT
}

output "logs_explorer_firewall_denied_query" {
  description = "Logs Explorer query for Task 5 (Firewall Rules Logging)."
  value       = <<-EOT
    resource.type="gce_subnetwork"
    log_name="projects/${var.project_id}/logs/compute.googleapis.com%2Ffirewall"
    DENIED
  EOT
}
