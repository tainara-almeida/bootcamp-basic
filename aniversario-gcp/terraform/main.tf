terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 4.40.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 4.40.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project = var.project_id
  region  = var.region
}

resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "servicenetworking.googleapis.com",
    "alloydb.googleapis.com"
  ])
  project                    = var.project_id
  service                    = each.key
  disable_dependency_handling = true
}

# 1. Rede
resource "google_compute_network" "vpc_network" {
  project                 = var.project_id
  name                    = "aniversario-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet" {
  project       = var.project_id
  name          = "aniversario-subnet"
  ip_cidr_range = "10.0.0.0/24"
  region        = var.region
  network       = google_compute_network.vpc_network.id
}

# 2. Conexão para serviços (necessário para o AlloyDB)
resource "google_compute_global_address" "private_ip_address" {
  project       = var.project_id
  name          = "private-ip-for-services"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.vpc_network.id
}

resource "google_service_networking_connection" "vpc_connection" {
  project                 = var.project_id
  network                 = google_compute_network.vpc_network.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address.name]
  depends_on              = [google_project_service.apis]
}

# 3. Banco de Dados AlloyDB
resource "google_alloydb_cluster" "cluster" {
  provider   = google-beta
  project    = var.project_id
  cluster_id = "aniversario-cluster"
  location   = var.region
  network    = google_compute_network.vpc_network.id
  initial_user {
    user     = "postgres"
    password = var.alloydb_password
  }
  depends_on = [google_service_networking_connection.vpc_connection]
}

resource "google_alloydb_instance" "instance" {
  provider     = google-beta
  project      = var.project_id
  cluster      = google_alloydb_cluster.cluster.name
  instance_id  = "aniversario-instance"
  instance_type = "PRIMARY"
  machine_config {
    cpu_count = 2
  }
  depends_on = [google_alloydb_cluster.cluster]
}

resource "google_alloydb_user" "app_user" {
  provider = google-beta
  project  = var.project_id
  cluster  = google_alloydb_cluster.cluster.name
  user     = var.app_db_user
  password = var.app_db_password
}

# 4. Firewall
resource "google_compute_firewall" "allow_http_ssh" {
  project = var.project_id
  name    = "allow-http-ssh"
  network = google_compute_network.vpc_network.name
  allow {
    protocol = "tcp"
    ports    = ["22", "8080"] # SSH e porta da nossa aplicação
  }
  source_ranges = ["0.0.0.0/0"] # Permite acesso de qualquer IP
}

# 5. Compute Engine VM
resource "google_compute_instance" "vm_instance" {
  project      = var.project_id
  name         = "aniversario-vm"
  machine_type = "e2-medium"
  zone         = var.zone
  tags         = ["web"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-11"
    }
  }

  network_interface {
    network    = google_compute_network.vpc_network.id
    subnetwork = google_compute_subnetwork.subnet.id
    access_config {
      // Bloco vazio para atribuir um IP externo efêmero
    }
  }

  # Script que roda quando a VM é criada
  metadata_startup_script = <<-EOT
    #!/bin/bash
    # Espere um pouco para a rede estar 100% pronta
    sleep 10

    # Atualiza e instala dependências
    apt-get update
    apt-get install -y git python3 python3-pip

    # Clona o repositório da aplicação
    git clone ${var.github_repo} /app
    cd /app/application

    # Instala as dependências Python
    pip3 install -r requirements.txt

    # Configura variáveis de ambiente para a aplicação
    export DB_HOST=${google_alloydb_instance.instance.ip_address}
    export DB_NAME=postgres # Nome padrão do banco de dados
    export DB_USER=${var.app_db_user}
    export DB_PASS=${var.app_db_password}

    # Roda o script de inicialização do banco de dados
    python3 app.py &
    # Espera um pouco para o init_db rodar e finalizar
    sleep 15
    pkill -f "python3 app.py"

    # Inicia a aplicação com Gunicorn
    gunicorn --bind 0.0.0.0:8080 --workers 4 app:app --daemon
  EOT

  depends_on = [google_alloydb_instance.instance]
}
