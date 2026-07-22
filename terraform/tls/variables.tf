# ─── Cluster ──────────────────────────────────────────────────────────────────

variable "cluster_name" {
  description = "Nom du contexte kubectl (k3s — défini par ansible/playbooks/k3s-install.yml)"
  type        = string
  default     = "terraform-kube"
}

variable "cert_manager_namespace" {
  description = "Namespace où cert-manager est installé (créé par terraform/k8s module platform)"
  type        = string
  default     = "cert-manager"
}

# ─── Cloudflare (solver DNS-01) ───────────────────────────────────────────────

variable "cloudflare_api_token" {
  description = <<-EOT
    Token API Cloudflare pour le challenge DNS-01 (permissions : Zone > DNS > Edit
    et Zone > Zone > Read, limité à la zone turbochias.se).
    À fournir via l'environnement, JAMAIS en clair dans un tfvars commité :
      export TF_VAR_cloudflare_api_token="..."
  EOT
  type        = string
  sensitive   = true
}

variable "cloudflare_dns_zone" {
  description = "Zone DNS Cloudflare gérant les enregistrements (selector.dnsZones du solver)"
  type        = string
  default     = "turbochias.se"
}

# ─── ACME / Let's Encrypt ─────────────────────────────────────────────────────

variable "acme_email" {
  description = "Email de contact ACME (notifications d'expiration Let's Encrypt)"
  type        = string
  default     = "samuellefebvre06@gmail.com"
}

# ─── Certificat wildcard ──────────────────────────────────────────────────────

variable "base_domain" {
  description = "Domaine de base du projet (le wildcard couvre *.<base_domain> + l'apex)"
  type        = string
  default     = "pa.turbochias.se"

  # main.tf construit `*.${base_domain}`. Mettre un wildcard ICI produit donc un
  # double wildcard (`*.*-pa.turbochias.se`), que Let's Encrypt refuse — et le
  # refus arrive tard, à l'ordre ACME, pas au plan. Ce fichier tfvars n'étant pas
  # versionné, l'erreur peut vivre longtemps sur un poste sans laisser de trace.
  validation {
    condition     = !can(regex("\\*", var.base_domain))
    error_message = "base_domain ne doit PAS contenir de wildcard : main.tf préfixe déjà `*.`. Attendu `pa.turbochias.se`, pas `*-pa.turbochias.se`."
  }

  # Un apex nu (`turbochias.se`) émettrait un wildcard `*.turbochias.se` couvrant
  # toute la zone, bien au-delà du projet.
  validation {
    condition     = length(split(".", var.base_domain)) >= 3
    error_message = "base_domain doit être un sous-domaine du projet (ex. `pa.turbochias.se`), pas l'apex de la zone."
  }
}

variable "enable_wildcard_cert" {
  description = "Émet un Certificate wildcard *.<base_domain> pour valider la chaîne DNS-01"
  type        = bool
  default     = true
}

variable "wildcard_cert_namespace" {
  description = "Namespace où stocker le secret TLS wildcard (doit être celui des Ingress qui l'utilisent)"
  type        = string
  default     = "demo-app"
}

variable "wildcard_issuer" {
  description = <<-EOT
    ClusterIssuer utilisé pour le certificat wildcard.
    Rester sur 'letsencrypt-staging' pour valider la chaîne sans consommer le
    rate-limit de production, puis passer à 'letsencrypt-prod'.
  EOT
  type        = string
  default     = "letsencrypt-staging"

  validation {
    condition     = contains(["letsencrypt-staging", "letsencrypt-prod"], var.wildcard_issuer)
    error_message = "wildcard_issuer doit être 'letsencrypt-staging' ou 'letsencrypt-prod'."
  }
}
