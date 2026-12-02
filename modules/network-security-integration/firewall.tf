resource "google_compute_firewall" "allow_ssh_iap" {
  count = var.enable_iap_ssh_restriction ? 1 : 0

  project       = var.project
  name          = "${var.prefix}-allow-ssh-iap"
  description   = "Allow SSH to gateways from the Google IAP TCP-forwarding range."
  network       = local.create_mgmt_network_condition ? module.mgmt_network_and_subnet.new_created_network_link[0] : module.mgmt_network_and_subnet.existing_network_link[0]
  direction     = "INGRESS"
  priority      = 800
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["checkpoint-gateway"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "deny_ssh_all" {
  count = var.enable_iap_ssh_restriction ? 1 : 0

  project       = var.project
  name          = "${var.prefix}-deny-ssh-all"
  description   = "Deny other IPv4 SSH sources; the higher-priority IAP rule permits IAP."
  network       = local.create_mgmt_network_condition ? module.mgmt_network_and_subnet.new_created_network_link[0] : module.mgmt_network_and_subnet.existing_network_link[0]
  direction     = "INGRESS"
  priority      = 900
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["checkpoint-gateway"]

  deny {
    protocol = "tcp"
    ports    = ["22"]
  }
}
