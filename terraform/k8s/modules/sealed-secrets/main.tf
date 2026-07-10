# ─── Module Sealed Secrets (Bitnami) ──────────────────────────────────────────
# Casse le "bootstrap paradox" des secrets des clusters derrière NAT :
# on ne peut PAS pousser un secret dans le cluster via l'apiserver tant que le
# tunnel cloudflared n'est pas monté — or ce tunnel a besoin d'un secret.
#
# Solution pull-based : la CI scelle le secret avec le CERT PUBLIC (offline,
# `kubeseal --cert`) et commit le SealedSecret dans Git. ArgoCD (qui pull en
# sortant) l'applique, le controller le déchiffre DANS le cluster. Zéro accès
# entrant, zéro kubectl manuel.
#
# Clé BYO (bring-your-own) : on pré-génère la paire RSA ici pour que le cert
# public soit DÉTERMINISTE et committable dans le repo cloud-compass. Sans ça,
# le controller génèrerait sa clé au 1er démarrage → il faudrait un accès cluster
# pour récupérer le cert (le paradoxe reviendrait).
# ──────────────────────────────────────────────────────────────────────────────

# ─── Paire de clés RSA pré-générée (la clé privée reste dans le state TF) ──────
resource "tls_private_key" "sealed" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Sealed-secrets n'utilise le certificat que comme enveloppe x509 de la clé
# publique RSA (chiffrement RSA-OAEP). Le sujet/validité n'est pas vérifié —
# validité longue pour éviter toute expiration.
resource "tls_self_signed_cert" "sealed" {
  private_key_pem = tls_private_key.sealed.private_key_pem

  subject {
    common_name  = "sealed-secrets"
    organization = "cloud-compass"
  }

  validity_period_hours = 87600 # 10 ans
  allowed_uses          = ["key_encipherment", "data_encipherment"]
}

# ─── Clé active injectée AVANT le controller (il l'adopte au démarrage) ────────
# Le controller charge, dans sa namespace, tous les secrets portant le label
# `sealedsecrets.bitnami.com/sealed-secrets-key: active`.
resource "kubernetes_secret" "sealed_key" {
  metadata {
    name      = "sealed-secrets-bootstrap-key"
    namespace = var.namespace
    labels = {
      "sealedsecrets.bitnami.com/sealed-secrets-key" = "active"
      "managed-by"                                   = "terraform"
    }
  }

  type = "kubernetes.io/tls"

  data = {
    "tls.crt" = tls_self_signed_cert.sealed.cert_pem
    "tls.key" = tls_private_key.sealed.private_key_pem
  }
}

# ─── Controller sealed-secrets ────────────────────────────────────────────────
resource "helm_release" "sealed_secrets" {
  name       = "sealed-secrets"
  repository = "https://bitnami.github.io/sealed-secrets"
  chart      = "sealed-secrets"
  version    = var.chart_version
  namespace  = var.namespace

  timeout         = 300
  cleanup_on_fail = true

  values = [
    yamlencode({
      # Nom/namespace attendus par défaut par le binaire `kubeseal`
      # (utile pour toute opération online ; le scellage CI reste offline via --cert).
      fullnameOverride = "sealed-secrets-controller"

      resources = {
        requests = { memory = "64Mi", cpu = "50m" }
        limits   = { memory = "128Mi", cpu = "200m" }
      }

      metrics = {
        serviceMonitor = { enabled = false }
      }
    })
  ]

  # La clé BYO doit exister avant que le controller démarre pour qu'il l'adopte.
  depends_on = [kubernetes_secret.sealed_key]
}
