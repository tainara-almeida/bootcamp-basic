variable "project_id" {
  description = "O ID do seu projeto GCP."
  type        = string
}

variable "region" {
  description = "A região GCP onde os recursos serão criados."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "A zona GCP onde a VM será criada."
  type        = string
  default     = "us-central1-a"
}

variable "alloydb_password" {
  description = "A senha para o usuário 'postgres' do AlloyDB."
  type        = string
  sensitive   = true
}

variable "app_db_user" {
  description = "Nome de usuário para a aplicação se conectar ao banco."
  type        = string
  default     = "app_user"
}

variable "app_db_password" {
  description = "Senha para o usuário da aplicação."
  type        = string
  sensitive   = true
}

variable "github_repo" {
  description = "URL do repositório Git para clonar na VM. Ex: https://github.com/seu-usuario/aniversario-gcp.git"
  type        = string
}
