# Le cluster k3s est provisionné par Ansible ; Terraform réutilise le kubeconfig
# via config_context (même convention que terraform/k8s/providers.tf).
provider "kubernetes" {
  config_path    = pathexpand("~/.kube/config")
  config_context = var.cluster_name
}
