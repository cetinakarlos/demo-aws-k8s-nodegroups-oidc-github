# EKS DevOps Showcase
> Terraform + EKS (EC2 NodeGroup) + Helm + GitHub Actions + ALB + ECR + OIDC

![CI/CD](https://img.shields.io/badge/CI%2FCD-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)
![IaC](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform&logoColor=white)
![Orchestrator](https://img.shields.io/badge/Orchestrator-Kubernetes-326CE5?logo=kubernetes&logoColor=white)
![EKS](https://img.shields.io/badge/AWS-EKS-FF9900?logo=amazon-aws&logoColor=white)
![Helm](https://img.shields.io/badge/Packages-Helm-0F1689?logo=helm&logoColor=white)
![Docker](https://img.shields.io/badge/Container-Docker-2496ED?logo=docker&logoColor=white)
![Registry](https://img.shields.io/badge/Registry-Amazon%20ECR-FF9900?logo=amazon-aws&logoColor=white)
![Ingress](https://img.shields.io/badge/Ingress-AWS%20Load%20Balancer%20Controller-FF9900?logo=amazon-aws&logoColor=white)
![CDN](https://img.shields.io/badge/CDN-CloudFront-FF9900?logo=amazon-aws&logoColor=white)
![DNS](https://img.shields.io/badge/DNS-Route%2053-FF9900?logo=amazon-aws&logoColor=white)
![TLS](https://img.shields.io/badge/TLS-ACM-FF9900?logo=amazon-aws&logoColor=white)
![Auth](https://img.shields.io/badge/Auth-OIDC-6E56CF?logo=openid&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

# DevOps Portfolio – EKS + Terraform + Helm + GitHub Actions
Proyecto end-to-end para desplegar una aplicación contenedorizada en Amazon EKS usando Terraform (infra), Helm (operaciones K8s) y GitHub Actions (CI/CD con OIDC, sin llaves estáticas). Incluye AWS Load Balancer Controller (ALB Ingress), ECR, y roles IAM mínimos para pipeline.

Nota de seguridad (pendiente de hardening): el rol de GitHub Actions está mapeado temporalmente a system:masters en aws-auth solo para simplificar la puesta en marcha. En la sección RBAC recomendado se incluye el ClusterRole/ClusterRoleBinding que debes aplicar para retirar system:masters.

---

## Arquitectura:
![Arquitectura](./assets/diagram.svg)

---

## Estructura del repositorio (paths reales)


```text
.
├── app/                                # código demo + Dockerfile
│   └── Dockerfile
├── charts/
│   └── demo/                           # Helm chart de la aplicación
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/...
├── env/
│   └── develop/
│       ├── main.tf                     # orquestación de módulos
│       ├── variables.tf
│       ├── terraform.tfvars
│       └── k8s/
│           └── system/
│               └── aws-auth.yaml       # mapeo IAM→RBAC (temporalmente masters)
├── modules/                            # módulos Terraform
│   ├── vpc/
│   ├── eks_cluster_this/
│   ├── nodegroup_this/
│   ├── irsa_aws_lb_controller/
│   ├── ecr_this/
│   ├── gha_oidc_role/                  # rol OIDC para GitHub Actions
│   └── s3_helm_repo_this/              # opcional
└── .github/
    └── workflows/
        └── deploy.yml                  # CI/CD build+push+deploy (OIDC)
```

---

## Requisitos

- Terraform ≥ 1.6
- AWS CLI ≥ 2.13
- kubectl ≥ 1.30
- Helm ≥ 3.14
- Cuenta de AWS con permisos para crear: VPC, EKS, IAM, ECR, ALB.

---

## Variables claves (Terraform)

- Archivo: env/develop/terraform.tfvars (ejemplo):
```text
aws_region          = "us-east-1"
project_name        = "stack-k8s"
env                 = "develop"
vpc_cidr            = "10.30.0.0/16"
kubernetes_version  = "1.30"
```
El módulo gha_oidc_role debe tener github_owner y github_repo de este repositorio y allowed_subs para main y tags v*.

---

## Aprovisionamiento de la infraestructura

```bash
cd env/develop
terraform init
terraform apply
```
---

### Outputs útiles (se usan en operación/CI):

- cluster_name – p.ej. stack-k8s-develop
- aws_region – p.ej. us-east-1
- ecr_app_repo_url – p.ej. 4196....ecr.us-east-1.amazonaws.com/stack-k8s/demo-app
- gha_role_arn – ARN del rol OIDC para Actions
- Configura tu kubeconfig local (opcional):

```bash
aws eks update-kubeconfig --name $(terraform output -raw cluster_name) \
                          --region $(terraform output -raw aws_region)
kubectl get nodes -o wide
kubectl -n kube-system get deploy aws-load-balancer-controller
```

---

## CI/CD (GitHub Actions con OIDC)

1) Secrets y Vars del repo
Secret
AWS_ROLE_ARN → arn:aws:iam::<ACCOUNT_ID>:role/stack-k8s-develop-gha-deployer
Repository variables
AWS_REGION=us-east-1
EKS_CLUSTER_NAME=stack-k8s-develop
ECR_REPOSITORY=stack-k8s/demo-app
HELM_RELEASE=demo
HELM_NAMESPACE=demo

2) Desencadenar pipeline
Push a main o un tag v*:

```bash
git add -A
git commit -m "feat: first CI/CD run"
git push origin main
# o
git tag v1.0.0 && git push origin v1.0.0
```

El workflow (archivo /.github/workflows/deploy.yml) realiza:
Build & push de imagen a ECR (cache de build).
Deploy con Helm (--atomic --wait) al clúster EKS.
Muestra ALB hostname del Ingress.

Verificación rápida:


```bash
kubectl -n demo get deploy,svc,ingress
ALB=$(kubectl -n demo get ingress -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
curl -I "http://$ALB/"
```
---

## RBAC recomendado (reemplazar system:masters)
Archivo actual (temporal): env/develop/k8s/system/aws-auth.yaml

```yaml
data:
  mapRoles: |
    - rolearn: arn:aws:iam::<ACCOUNT_ID>:role/stack-k8s-develop-gha-deployer
      username: gha-deployer
      groups:
        - system:masters   # ← temporal, reemplazar
```

Sustituir por:

1) ClusterRole con permisos de despliegue:

```yaml
# env/develop/k8s/system/clusterrole-ci.yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: ci-deployer
rules:
  - apiGroups: ["", "apps", "networking.k8s.io"]
    resources: ["namespaces", "configmaps", "secrets", "services", "deployments", "replicasets", "ingresses"]
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
```

2) ClusterRoleBinding hacia el rol IAM:
```yaml
# env/develop/k8s/system/clusterrolebinding-ci.yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: ci-deployer-binding
subjects:
  - kind: User
    name: gha-deployer
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: ci-deployer
  apiGroup: rbac.authorization.k8s.io
```

3) Ajustar aws-auth.yaml (elimina system:masters y usa grupo opcional si prefieres RoleBinding por namespace).

Aplicar:

```bash
kubectl apply -f env/develop/k8s/system/clusterrole-ci.yaml
kubectl apply -f env/develop/k8s/system/clusterrolebinding-ci.yaml
kubectl apply -f env/develop/k8s/system/aws-auth.yaml
```
---

## Detalles del Helm chart (/charts/demo)

Valores relevantes:

```yaml
image:
  repository: 4196....ecr.us-east-1.amazonaws.com/stack-k8s/demo-app
  tag: "latest"

service:
  type: ClusterIP
  port: 80
  targetPort: 8080    # la app escucha 8080

ingress:
  enabled: true
  className: alb
  annotations:
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
  hosts:
    - host: ""        # usar ALB DNS o dominio cuando se configure Route53
      paths:
        - path: /
          pathType: Prefix

livenessProbe:
  httpGet: { path: /healthz, port: 8080 }
readinessProbe:
  httpGet: { path: /readyz,  port: 8080 }
```
---

## Troubleshooting rápido

### Not authorized: AssumeRoleWithWebIdentity
Revisa github_owner/repo/allowed_subs del módulo gha_oidc_role y el AWS_ROLE_ARN del Secret.

### the server has asked for the client to provide credentials
Falta mapear el rol en aws-auth.yaml o el kubeconfig apunta a otro clúster.

### Time-out al API de EKS desde Actions
Si limitas publicAccessCidrs, el runner público puede quedar fuera. Dos estrategias:

### Paso temporal en el job para abrir/restaurar CIDRs (idempotente).

### Self-hosted runner en la VPC y endpoint privado.

### Error: repo charts not found en Helm
Usa ruta local ./charts/demo (no charts/demo a secas, Helm lo interpreta como repo/chart).

### NodeGroup NodeCreationFailure
Verifica aws-auth para el node role y que las subnets sean de AZs soportadas por EKS.

---

## Costos y limpieza

Este stack crea EKS, ALB, ECR, NAT/IGW, etc. Genera costos.
Para desmontar:

```bash
cd env/develop
terraform destroy
```
---

## Roadmap sugerido

- ExternalDNS + ACM/cert-manager para dominios TLS automáticos.
- Autoscaling: Cluster Autoscaler + HPA.
- Observabilidad: Prometheus + Grafana + alertas (Slack/Discord) + CloudWatch.
- Supply chain: Trivy en build, firma de imágenes (Cosign).
- Previews por PR: namespaces efímeros.

---

#### 📝 License
MIT — use, learn, improve, and share.
```text
possible support at: [karlos.eduardo007@gmail.com]
```