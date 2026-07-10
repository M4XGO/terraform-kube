output "cluster_issuers" {
  description = "ClusterIssuers ACME créés par ce layer"
  value = [
    kubernetes_manifest.letsencrypt_staging.manifest.metadata.name,
    kubernetes_manifest.letsencrypt_prod.manifest.metadata.name,
  ]
}

output "cloudflare_token_secret" {
  description = "Nom du Secret contenant le token API Cloudflare"
  value       = kubernetes_secret.cloudflare_api_token.metadata[0].name
}

output "wildcard_tls_secret" {
  description = "Secret TLS wildcard généré (vide si enable_wildcard_cert=false)"
  value       = var.enable_wildcard_cert ? one(kubernetes_manifest.wildcard_certificate[*].manifest.spec.secretName) : ""
}
