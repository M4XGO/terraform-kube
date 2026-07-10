variable "cluster_name" {
  description = "Nom du contexte kubectl"
  type        = string
}

variable "namespace" {
  description = "Namespace Kubernetes pour la stack logging (Loki + Promtail)"
  type        = string
  default     = "logging"
}

variable "monitoring_namespace" {
  description = "Namespace de Grafana (kube-prometheus-stack) où injecter le datasource Loki"
  type        = string
  default     = "monitoring"
}

variable "chart_version" {
  description = "Version du chart grafana/loki-stack"
  type        = string
  default     = "2.10.2"
}

variable "loki_retention" {
  description = "Durée de rétention des logs Loki (table_manager)"
  type        = string
  default     = "168h"
}

variable "loki_storage_size" {
  description = "Taille du PersistentVolumeClaim Loki"
  type        = string
  default     = "10Gi"
}
