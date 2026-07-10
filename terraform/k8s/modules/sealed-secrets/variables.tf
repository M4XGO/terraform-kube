variable "cluster_name" {
  description = "Nom du contexte kubectl (validation d'ordre via depends_on côté racine)"
  type        = string
}

variable "namespace" {
  description = <<-EOT
    Namespace du controller sealed-secrets ET de la clé active.
    kube-system = valeurs par défaut attendues par le binaire kubeseal
    (--controller-namespace kube-system --controller-name sealed-secrets-controller).
  EOT
  type        = string
  default     = "kube-system"
}

variable "chart_version" {
  description = "Version du chart Helm sealed-secrets (bitnami-labs) — appVersion controller = 0.38.4"
  type        = string
  default     = "2.19.1"
}
