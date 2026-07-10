output "namespace" {
  description = "Namespace de la stack logging"
  value       = kubernetes_namespace.logging.metadata[0].name
}

output "loki_url" {
  description = "URL interne du service Loki (datasource Grafana)"
  value       = "http://loki.${kubernetes_namespace.logging.metadata[0].name}.svc.cluster.local:3100"
}

output "helm_release_status" {
  description = "Statut du Helm release loki-stack"
  value       = helm_release.loki_stack.status
}
