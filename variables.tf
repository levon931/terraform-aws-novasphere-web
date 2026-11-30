variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Environnement attendu : dev ou prod."
  }
}
variable "vpc_id" {
  type = string
}
variable "subnet_ids" {
  type = list(string)
  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "Deux subnets distincts sont requis."
  }
}
variable "ami_id" {
  type = string
}
variable "instance_type" {
  type = string
}
variable "instance_profile_name" {
  type = string
}
variable "parameter_name" {
  type = string
}
variable "secret_revision" {
  type = number
}
variable "edition" {
  type = string
  validation {
    condition     = can(regex("^[A-Za-z0-9 -]{1,48}$", var.edition))
    error_message = "Le libellé accepte 1 à 48 lettres ASCII, chiffres, espaces ou tirets."
  }
}
