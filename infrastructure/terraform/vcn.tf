# infrastructure/terraform/vcn.tf
resource "oci_core_vcn" "eidolon" {
  compartment_id = var.compartment_id
  display_name   = "eidolon-vcn"
  cidr_blocks    = ["10.0.0.0/16"]
  dns_label      = "eidolon"
}

resource "oci_core_internet_gateway" "eidolon" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.eidolon.id
  display_name   = "eidolon-igw"
  enabled        = true
}

resource "oci_core_route_table" "eidolon" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.eidolon.id
  display_name   = "eidolon-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.eidolon.id
  }
}

resource "oci_core_security_list" "eidolon" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.eidolon.id
  display_name   = "eidolon-sl"

  # Allow all outbound
  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
    stateless   = false
  }

  # Allow SSH from Tailscale only (no public SSH)
  ingress_security_rules {
    source    = "100.64.0.0/10"
    protocol  = "6"
    stateless = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  # Allow ICMP from Tailscale
  ingress_security_rules {
    source    = "100.64.0.0/10"
    protocol  = "1"
    stateless = false
  }
}

resource "oci_core_subnet" "eidolon" {
  compartment_id             = var.compartment_id
  vcn_id                    = oci_core_vcn.eidolon.id
  display_name              = "eidolon-subnet"
  cidr_block                = "10.0.1.0/24"
  route_table_id            = oci_core_route_table.eidolon.id
  security_list_ids         = [oci_core_security_list.eidolon.id]
  dns_label                 = "eidolon"
  prohibit_public_ip_on_vnic = false
}
EOF