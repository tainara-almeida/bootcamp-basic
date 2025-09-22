output "vm_external_ip" {
  description = "O endereço IP externo da VM do Compute Engine."
  value       = google_compute_instance.vm_instance.network_interface[0].access_config[0].nat_ip
}

output "alloydb_instance_ip" {
  description = "O endereço IP privado da instância do AlloyDB."
  value       = google_alloydb_instance.instance.ip_address
  sensitive   = true
}
