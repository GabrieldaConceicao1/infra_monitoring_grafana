variable "aws_region" {
  description = "AWS region para deploy"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Tipo da instância EC2"
  type        = string
  default     = "t3.small"
}

variable "key_name" {
  description = "Nome da chave SSH para acesso à EC2"
  type        = string
  default     = "name_pem"
}

variable "project_name" {
  description = "Nome do projeto para tags"
  type        = string
  default     = "ADMIN-Grafana"
}