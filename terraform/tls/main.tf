# ─── Layer TLS : ClusterIssuers Let's Encrypt (DNS-01 Cloudflare) ─────────────
# Prérequis : terraform/k8s appliqué (cert-manager + CRDs installés).
# Complète l'US 1.3.7 en ajoutant les issuers ACME manquants aux côtés des
# ClusterIssuer self-signed créés par ansible/playbooks/post-deploy.yml.
# ──────────────────────────────────────────────────────────────────────────────

locals {
  acme_staging_server = "https://acme-staging-v02.api.letsencrypt.org/directory"
  acme_prod_server    = "https://acme-v02.api.letsencrypt.org/directory"
  cf_token_secret     = "cloudflare-api-token-secret"
  cf_token_key        = "api-token"
}

# ─── 1. Secret : token API Cloudflare (namespace cert-manager) ────────────────

resource "kubernetes_secret" "cloudflare_api_token" {
  metadata {
    name      = local.cf_token_secret
    namespace = var.cert_manager_namespace
    labels = {
      "managed-by" = "terraform"
      "app"        = "cert-manager"
    }
  }

  data = {
    # trimspace : retire tout espace / retour à la ligne parasite du token
    # (un \n en trop casse le header Authorization → Cloudflare 6111).
    (local.cf_token_key) = trimspace(var.cloudflare_api_token)
  }

  type = "Opaque"
}

# ─── 2. ClusterIssuer Let's Encrypt STAGING ───────────────────────────────────
# À utiliser en premier : certificats non fiables mais rate-limit très large.

resource "kubernetes_manifest" "letsencrypt_staging" {
  manifest = {
    apiVersion = "cert-manager.io/v1"
    kind       = "ClusterIssuer"
    metadata = {
      name = "letsencrypt-staging"
    }
    spec = {
      acme = {
        server = local.acme_staging_server
        email  = var.acme_email
        privateKeySecretRef = {
          name = "letsencrypt-staging-account-key"
        }
        solvers = [
          {
            dns01 = {
              cloudflare = {
                apiTokenSecretRef = {
                  name = local.cf_token_secret
                  key  = local.cf_token_key
                }
              }
            }
            selector = {
              dnsZones = [var.cloudflare_dns_zone]
            }
          }
        ]
      }
    }
  }

  depends_on = [kubernetes_secret.cloudflare_api_token]
}

# ─── 3. ClusterIssuer Let's Encrypt PROD ──────────────────────────────────────
# Certificats fiables. Rate-limit strict : ne l'utiliser qu'après validation staging.

resource "kubernetes_manifest" "letsencrypt_prod" {
  manifest = {
    apiVersion = "cert-manager.io/v1"
    kind       = "ClusterIssuer"
    metadata = {
      name = "letsencrypt-prod"
    }
    spec = {
      acme = {
        server = local.acme_prod_server
        email  = var.acme_email
        privateKeySecretRef = {
          name = "letsencrypt-prod-account-key"
        }
        solvers = [
          {
            dns01 = {
              cloudflare = {
                apiTokenSecretRef = {
                  name = local.cf_token_secret
                  key  = local.cf_token_key
                }
              }
            }
            selector = {
              dnsZones = [var.cloudflare_dns_zone]
            }
          }
        ]
      }
    }
  }

  depends_on = [kubernetes_secret.cloudflare_api_token]
}

# ─── 4. Certificat wildcard *.pa.turbochias.se (validation) ───────────────────
# Un seul secret TLS couvre tous les sous-domaines + l'apex du projet.
# Le DNS-01 est requis pour émettre un wildcard (impossible en HTTP-01).

resource "kubernetes_manifest" "wildcard_certificate" {
  count = var.enable_wildcard_cert ? 1 : 0

  manifest = {
    apiVersion = "cert-manager.io/v1"
    kind       = "Certificate"
    metadata = {
      name      = "wildcard-${replace(var.base_domain, ".", "-")}"
      namespace = var.wildcard_cert_namespace
    }
    spec = {
      secretName = "wildcard-${replace(var.base_domain, ".", "-")}-tls"
      issuerRef = {
        name  = var.wildcard_issuer
        kind  = "ClusterIssuer"
        group = "cert-manager.io"
      }
      commonName = "*.${var.base_domain}"
      dnsNames = [
        "*.${var.base_domain}",
        var.base_domain,
      ]
    }
  }

  depends_on = [
    kubernetes_manifest.letsencrypt_staging,
    kubernetes_manifest.letsencrypt_prod,
  ]
}
