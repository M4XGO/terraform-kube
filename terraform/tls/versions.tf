terraform {
  required_version = ">= 1.6.0"

  # State TLS séparé des states vms / k8s.
  # Ce layer s'applique APRÈS terraform/k8s (cert-manager + ses CRDs installés),
  # ce qui permet de créer les ClusterIssuer Let's Encrypt en Terraform pur
  # (kubernetes_manifest nécessite les CRDs disponibles au moment du plan).
  backend "local" {
    path = "../../state/tls.tfstate"
  }

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.27"
    }
  }
}
