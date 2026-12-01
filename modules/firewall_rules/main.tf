resource "google_compute_firewall" "allow_http_ssh" {
  name          = "allow-http-ssh"
  network       = var.network_id
  direction     = "INGRESS"
  priority      = 1000
  target_tags   = var.target_tags
  source_ranges = var.source_ranges

  allow {
    protocol = "tcp"
    ports    = ["80", "22"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "deny_http" {
  count = var.enable_deny_http ? 1 : 0

  name          = "deny-http"
  network       = var.network_id
  direction     = "INGRESS"
  priority      = 1000
  target_tags   = var.target_tags
  source_ranges = var.source_ranges

  deny {
    protocol = "tcp"
    ports    = ["80"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}
