# Layer `terraform/tls` — Certificats Let's Encrypt (DNS-01 Cloudflare)

Layer Terraform dédié qui complète l'**US 1.3.7** (cert-manager + ClusterIssuer
Let's Encrypt). Il s'applique **après** `terraform/k8s` : cert-manager et ses CRDs
doivent déjà être installés (module `platform`), sinon `kubernetes_manifest`
échoue au plan.

## Ce que ça crée

| Ressource | Rôle |
|-----------|------|
| `Secret cloudflare-api-token-secret` (ns `cert-manager`) | Token API Cloudflare pour le solver DNS-01 |
| `ClusterIssuer letsencrypt-staging` | ACME staging — validation sans rate-limit |
| `ClusterIssuer letsencrypt-prod` | ACME production — certificats fiables |
| `Certificate wildcard-pa-turbochias-se` | `*.pa.turbochias.se` + apex (optionnel) |

Pourquoi DNS-01 : le cluster on-prem est derrière NAT / Cloudflare Tunnel, sans
port 80 public → HTTP-01 impossible. DNS-01 ne dépend pas de l'exposition réseau
et permet les certificats **wildcard**.

## Prérequis

1. `terraform/k8s` appliqué (cert-manager en place).
2. Token API Cloudflare avec permissions **Zone.DNS = Edit** + **Zone.Zone = Read**
   sur la zone `turbochias.se`. À exporter dans l'environnement :

   ```bash
   export TF_VAR_cloudflare_api_token="cf_xxx..."
   ```

3. `cp tfvars/local.tfvars.example tfvars/local.tfvars` et adapter si besoin.

## Utilisation

```bash
make tf-tls-init                 # terraform init (une fois)
make tf-tls-plan                 # revue
make tf-tls-apply                # crée Secret + ClusterIssuers + Certificate
```

Vérifier :

```bash
kubectl get clusterissuers
kubectl -n demo-app get certificate,secret | grep wildcard
kubectl -n demo-app describe certificate wildcard-pa-turbochias-se
```

## Passage en production

1. Valider d'abord en **staging** (`wildcard_issuer = "letsencrypt-staging"`).
   Le certificat doit être `Ready=True` (émis par l'autorité staging).
2. Passer `wildcard_issuer = "letsencrypt-prod"` dans `tfvars/local.tfvars`,
   puis `make tf-tls-apply`. cert-manager ré-émet un certificat de confiance.

## Brancher un Ingress sur le wildcard

Dans un Ingress du namespace `demo-app`, référencer le secret TLS généré :

```yaml
spec:
  tls:
    - hosts:
        - app.pa.turbochias.se
      secretName: wildcard-pa-turbochias-se-tls
```

> Le secret TLS vit dans le namespace `wildcard_cert_namespace`. Un Ingress d'un
> autre namespace a besoin de son propre `Certificate` (ou d'un outil de
> réflexion de secret).
