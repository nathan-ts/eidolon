# infrastructure/terraform/outputs.tf
output "vm_public_ip" {
  description = "Public IP of the Eidolon VM"
  value       = oci_core_instance.eidolon.public_ip
}

output "vm_private_ip" {
  description = "Private IP of the Eidolon VM"
  value       = oci_core_instance.eidolon.private_ip
}

output "vault_id" {
  description = "OCI Vault OCID"
  value       = oci_kms_vault.eidolon.id
}

output "vault_management_endpoint" {
  description = "Vault management endpoint"
  value       = oci_kms_vault.eidolon.management_endpoint
}

output "vault_crypto_endpoint" {
  description = "Vault crypto endpoint"
  value       = oci_kms_vault.eidolon.crypto_endpoint
}

output "kms_key_id" {
  description = "KMS key OCID"
  value       = oci_kms_key.eidolon.id
}

output "dynamic_group_id" {
  description = "Dynamic Group OCID"
  value       = oci_identity_dynamic_group.eidolon_vm.id
}
EOF