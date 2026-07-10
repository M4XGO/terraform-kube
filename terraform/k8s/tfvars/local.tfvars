# ─── Cluster ──────────────────────────────────────────────────────────────────
# Doit correspondre au nom du contexte kubectl généré par ansible/k3s-install.yml
cluster_name = "terraform-kube"

# ─── Features ─────────────────────────────────────────────────────────────────
enable_platform   = true  # Ingress NGINX + cert-manager
enable_cilium     = true  # CNI Cilium (requis pour les CiliumNetworkPolicy — US 1.4.6)
enable_monitoring = true  # kube-prometheus-stack (Prometheus + Grafana)
enable_logging    = true  # Loki + Promtail (logs centralisés dans Grafana)
enable_gitops     = true  # ArgoCD + Argo Rollouts

# ─── Credentials ──────────────────────────────────────────────────────────────
grafana_admin_password = "admin"

# ─── Application demo (blue/green) ────────────────────────────────────────────
enable_apps   = true
app_namespace = "demo-app"
git_repo_url  = "https://github.com/M4XGO/terraform-kube.git"
