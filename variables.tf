# ============================================================
# variables.tf
# ============================================================

variable "aws_region" {
  description = "Region principal de AWS"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nombre del proyecto (sin espacios)"
  type        = string
  default     = "mi-portafolio"
}

variable "domain_name" {
  description = "Tu dominio, ej: juanperez.com"
  type        = string
  # Sin default — debes especificarlo en terraform.tfvars
}
