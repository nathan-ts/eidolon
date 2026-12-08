# infrastructure/terraform/iam.tf
resource "oci_identity_dynamic_group" "eidolon_vm" {
  compartment_id = var.tenancy_ocid
  name           = "eidolon-vm-dg"
  description    = "Dynamic group for Eidolon VM Instance Principal"
  matching_rule  = "ALL {instance.id = '${oci_core_instance.eidolon.id}'}"
  freeform_tags = {
    "Project" = "eidolon"
    "Managed" = "terraform"
  }
}

resource "oci_identity_policy" "eidolon_vault_read" {
  compartment_id = var.compartment_id
  name           = "eidolon-vault-read"
  description    = "Allow Eidolon VM to read secrets from Vault"
  statements = [
    "Allow dynamic-group eidolon-vm-dg to read secret-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group eidolon-vm-dg to use keys in compartment id ${var.compartment_id} where target.key.id = '${oci_kms_key.eidolon.id}'"
  ]
  freeform_tags = {
    "Project" = "eidolon"
    "Managed" = "terraform"
  }
}
EOF