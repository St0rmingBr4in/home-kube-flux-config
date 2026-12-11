# Import existing domain:
#   terraform import digitalocean_domain.st0rmingbr4in_com st0rmingbr4in.com
resource "digitalocean_domain" "st0rmingbr4in_com" {
  name = "st0rmingbr4in.com"
  lifecycle {
    prevent_destroy = true
  }
}

# inlet A record → reserved IP (stable across droplet reprovisioning)
resource "digitalocean_record" "inlet" {
  domain = digitalocean_domain.st0rmingbr4in_com.id
  type   = "A"
  name   = "inlet"
  value  = digitalocean_reserved_ip.inlet.ip_address
  ttl    = 300
}

# Wildcard CNAME → inlet, so all *.st0rmingbr4in.com routes through inlet
resource "digitalocean_record" "wildcard" {
  domain = digitalocean_domain.st0rmingbr4in_com.id
  type   = "CNAME"
  name   = "*"
  value  = "${digitalocean_record.inlet.fqdn}."
  ttl    = 300
}

# LAN hosts: private IPs published in public DNS, so they resolve from anywhere on the LAN or
# tailnet. Without a record here a name falls through to the wildcard and reaches inlet.
locals {
  hard_hosts = {
    "3d-printer" = "192.168.69.95"
    asarim       = "192.168.42.41"
    mikrotik     = "192.168.69.36"
    nasse        = "192.168.42.42"
    powerhouse   = "192.168.42.53"
    printer      = "192.168.69.12"
    pve-5        = "192.168.42.35"
    revali       = "192.168.42.36"
    router       = "192.168.69.1"
    voron24      = "192.168.69.99"
  }

  # DigitalOcean record IDs of the hard_hosts records created by hand before Terraform managed them.
  hard_hosts_import_ids = {
    "3d-printer" = 1770716018
    asarim       = 1771296813
    mikrotik     = 1788646548
    nasse        = 1770716023
    powerhouse   = 1771296744
    pve-5        = 1770716072
    router       = 1770716080
    voron24      = 1810412771
  }
}

resource "digitalocean_record" "hard" {
  for_each = local.hard_hosts

  domain = digitalocean_domain.st0rmingbr4in_com.id
  type   = "A"
  name   = "${each.key}.hard"
  value  = each.value
  ttl    = 3600
}

import {
  for_each = local.hard_hosts_import_ids
  to       = digitalocean_record.hard[each.key]
  id       = "${digitalocean_domain.st0rmingbr4in_com.name},${each.value}"
}
