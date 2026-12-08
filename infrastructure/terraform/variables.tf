# infrastructure/terraform/variables.tf
variable "tenancy_ocid" {
  type        = string
  description = "OCI Tenancy OCID"
}

variable "user_ocid" {
  type        = string
  description = "OCI User OCID"
}

variable "fingerprint" {
  type        = string
  description = "API signing key fingerprint"
}

variable "private_key_path" {
  type        = string
  description = "Path to the OCI API private key PEM file"
}

variable "region" {
  type        = string
  description = "OCI Home Region"
  default     = "ca-toronto-1"
}

variable "compartment_id" {
  type        = string
  description = "OCI Compartment OCID (use tenancy OCID for root compartment)"
}

variable "vm_display_name" {
  type        = string
  description = "Display name for the VM"
  default     = "eidolon-vm"
}

variable "vm_shape" {
  type        = string
  description = "OCI Compute shape"
  default     = "VM.Standard.A1.Flex"
}

variable "vm_ocpus" {
  type        = number
  description = "Number of OCPUs for A1 Flex"
  default     = 2
}

variable "vm_memory_gb" {
  type        = number
  description = "Memory in GB for A1 Flex"
  default     = 12
}

variable "boot_volume_size_gb" {
  type        = number
  description = "Boot volume size in GB"
  default     = 50
}

variable "ssh_public_key" {
  type        = string
  description = "SSH public key for VM access"
  default     = ""
}

variable "tailscale_auth_key" {
  type        = string
  description = "One-time Tailscale auth key for VM enrollment (never stored in state)"
  default     = ""
  sensitive   = true
}
EOF