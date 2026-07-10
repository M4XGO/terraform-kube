# Cert PUBLIC à committer dans cloud-compass (.cloud/sealed-secrets-cert.pem)
# pour permettre le scellage offline en CI : `kubeseal --cert <ce fichier>`.
# Non sensible : c'est la moitié publique de la paire.
output "public_cert_pem" {
  description = "Certificat public sealed-secrets (à committer côté cloud-compass pour kubeseal offline)"
  value       = tls_self_signed_cert.sealed.cert_pem
}

output "namespace" {
  description = "Namespace du controller sealed-secrets"
  value       = var.namespace
}

output "controller_status" {
  description = "Statut du Helm release sealed-secrets"
  value       = helm_release.sealed_secrets.status
}
