# ─── Module logging : Loki + Promtail (grafana/loki-stack) ────────────────────
# Déploie : Loki (agrégation/stockage des logs) + Promtail (collecte par nœud).
# Grafana (déjà déployé par le module monitoring) découvre Loki automatiquement
# via un ConfigMap datasource labellisé pour le sidecar grafana.
#
# Accès aux logs : Grafana → Explore → datasource "Loki"
#   kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
# ──────────────────────────────────────────────────────────────────────────────

resource "kubernetes_namespace" "logging" {
  metadata {
    name = var.namespace
    labels = {
      "managed-by" = "terraform"
    }
  }
}

resource "helm_release" "loki_stack" {
  name       = "loki"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "loki-stack"
  version    = var.chart_version
  namespace  = kubernetes_namespace.logging.metadata[0].name

  timeout         = 600
  cleanup_on_fail = true

  values = [
    yamlencode({
      # ── Loki : agrégation + stockage filesystem sur local-path ───────────────
      loki = {
        enabled = true
        persistence = {
          enabled          = true
          storageClassName = "local-path"
          accessModes      = ["ReadWriteOnce"]
          size             = var.loki_storage_size
        }
        resources = {
          requests = { memory = "128Mi", cpu = "100m" }
          limits   = { memory = "512Mi", cpu = "500m" }
        }
        # Rétention des logs (table_manager) — deep-merge avec la config par défaut
        config = {
          table_manager = {
            retention_deletes_enabled = true
            retention_period          = var.loki_retention
          }
        }
      }

      # ── Promtail : collecte des logs de tous les pods (DaemonSet) ─────────────
      promtail = {
        enabled = true
        resources = {
          requests = { memory = "64Mi", cpu = "50m" }
          limits   = { memory = "128Mi", cpu = "200m" }
        }
      }

      # ── Composants désactivés : déjà fournis par le module monitoring ────────
      grafana      = { enabled = false }
      prometheus   = { enabled = false }
      "fluent-bit" = { enabled = false }
      filebeat     = { enabled = false }
      logstash     = { enabled = false }
    })
  ]

  depends_on = [kubernetes_namespace.logging]
}

# ─── Datasource Loki pour Grafana (auto-découvert par le sidecar) ─────────────
# Le sidecar grafana de kube-prometheus-stack surveille les ConfigMaps du
# namespace monitoring labellisés grafana_datasource="1" et les charge à chaud.
resource "kubernetes_config_map" "loki_datasource" {
  metadata {
    name      = "loki-grafana-datasource"
    namespace = var.monitoring_namespace
    labels = {
      grafana_datasource = "1"
      "managed-by"       = "terraform"
    }
  }

  data = {
    "loki-datasource.yaml" = yamlencode({
      apiVersion = 1
      datasources = [{
        name      = "Loki"
        type      = "loki"
        access    = "proxy"
        url       = "http://loki.${var.namespace}.svc.cluster.local:3100"
        isDefault = false
        editable  = true
      }]
    })
  }

  depends_on = [helm_release.loki_stack]
}
