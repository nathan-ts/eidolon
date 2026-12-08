# infrastructure/terraform/vault.tf
resource "oci_kms_vault" "eidolon" {
  compartment_id = var.compartment_id
  display_name   = "eidolon-vault"
  vault_type     = "DEFAULT"
  freeform_tags = {
    "Project" = "eidolon"
    "Managed" = "terraform"
  }
}

resource "oci_kms_key" "eidolon" {
  compartment_id = var.compartment_id
  display_name   = "eidolon-key"
  key_shape {
    algorithm = "AES"
    length    = 32
  }
  management_endpoint = oci_kms_vault.eidolon.management_endpoint
  freeform_tags = {
    "Project" = "eidolon"
    "Managed" = "terraform"
  }
}

# Placeholder secrets (values pushed by authenticate/collect-secrets scripts)
resource "oci_vault_secret" "discord_bot_token" {
  compartment_id = var.compartment_id
  vault_id       = oci_kms_vault.eidolon.id
  key_id         = oci_kms_key.eidolon.id
  secret_name    = "discord-bot-token"
  secret_content {
    content_type = "BASE64"
    content      = base64encode("PLACEHOLDER")
  }
  freeform_tags = {
    "Project" = "eidolon"
    "Managed" = "terraform"
  }
}
EOF