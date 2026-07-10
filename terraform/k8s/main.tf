# ─── Cluster k3s (connectivité) ───────────────────────────────────────────────
# Les VMs sont créées par terraform/vms/, k3s est installé par Ansible.
# Ce module valide uniquement que le cluster est accessible.
module "cluster" {
  source = "./modules/cluster"

  cluster_name = var.cluster_name
}

# ─── Couche plateforme : Cilium (opt.) + Ingress NGINX + cert-manager ─────────
# Note : le ClusterIssuer cert-manager est créé par Ansible (post-deploy)
#        car kubernetes_manifest nécessite les CRDs au moment du plan.
module "platform" {
  source = "./modules/platform"
  count  = var.enable_platform ? 1 : 0

  cluster_name  = var.cluster_name
  enable_cilium = var.enable_cilium

  depends_on = [module.cluster]
}

# ─── Stack monitoring : kube-prometheus-stack ─────────────────────────────────
module "monitoring" {
  source = "./modules/monitoring"
  count  = var.enable_monitoring ? 1 : 0

  cluster_name           = var.cluster_name
  grafana_admin_password = var.grafana_admin_password

  depends_on = [module.cluster, module.platform]
}

# ─── Stack logging : Loki + Promtail ──────────────────────────────────────────
# Loki agrège les logs collectés par Promtail (DaemonSet). Grafana (module
# monitoring) découvre Loki via un datasource injecté dans le namespace monitoring.
module "logging" {
  source = "./modules/logging"
  count  = var.enable_logging ? 1 : 0

  cluster_name = var.cluster_name

  depends_on = [module.cluster, module.platform, module.monitoring]
}

# ─── GitOps : ArgoCD + Argo Rollouts ─────────────────────────────────────────
module "gitops" {
  source = "./modules/gitops"
  count  = var.enable_gitops ? 1 : 0

  cluster_name = var.cluster_name

  depends_on = [module.cluster, module.platform]
}

# ─── Sealed Secrets : secrets pull-based (bootstrap des clusters derrière NAT) ─
# Permet de committer des SealedSecret chiffrés dans Git ; ArgoCD les applique et
# le controller les déchiffre in-cluster. Clé pré-générée → cert public déterministe
# (output public_cert_pem, à committer côté cloud-compass pour le scellage CI).
module "sealed_secrets" {
  source = "./modules/sealed-secrets"
  count  = var.enable_sealed_secrets ? 1 : 0

  cluster_name = var.cluster_name

  depends_on = [module.cluster, module.platform]
}

# ─── Application demo : Blue/Green avec Argo Rollouts ─────────────────────────
# Déploie demo-app via Helm (chart local apps/demo-app/).
# ArgoCD Application + AppProject créés par Ansible (post-deploy).
# Requires : module.gitops (CRDs Argo Rollouts)
module "apps" {
  source = "./modules/apps"
  count  = var.enable_apps ? 1 : 0

  cluster_name  = var.cluster_name
  app_namespace = var.app_namespace
  git_repo_url  = var.git_repo_url

  depends_on = [module.gitops, module.platform]
}
