resource "google_compute_instance" "web_server" {
  name         = var.instance_name
  machine_type = var.machine_type
  zone         = var.zone
  tags         = var.network_tags

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    subnetwork = var.subnetwork_id
    network_ip = var.internal_ip

    # Ephemeral external IP for perimeter ingress testing
    access_config {}
  }

  metadata = {
    disable-legacy-endpoints = "TRUE"
  }

  metadata_startup_script = <<-EOF
    #!/usr/bin/env bash
    set -euo pipefail
    apt-get update -y
    apt-get install -y apache2
    systemctl enable --now apache2
  EOF

  # Minimal scopes for logging/monitoring without broad project credentials
  service_account {
    scopes = ["logging-write", "monitoring-write"]
  }
}
