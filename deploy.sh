#!/usr/bin/env bash
# from: Carlos Cetina (Kode-Soul) — Twinme Seline
set -euo pipefail

banner() {
cat <<'BANNER'
 _  __   _____  _____   ______        _____   ____   _    _  _     
 | |/ /  |  _  ||  __ \ |  ____|      / ____| / __ \ | |  | || |   
 | ' /   | | | || |  | || |__        | (___  | |  | || |  | || |   
 |  <    | | | || |  | ||  __|        \___ \ | |  | || |  | || |   
 | . \   | |_| || |__| || |____       ____) || |__| || |__| || |____
 |_|\_\  |_____||_____/ |______|     |_____/  \____/  \____/ |______|

#   The Future is Now! 🔥
#  Automate. Deploy. Dominate.
# ===========================================
BANNER
}

banner
echo "🚀 Script multi-entorno Terraform (EKS + Helm) – sin CodeDeploy"

# ---- Configuración base ----
ENVS=("develop" "stage" "prod")
DEFAULT_AWS_PROFILE="${AWS_PROFILE:-profile_name}"   # respeta AWS_PROFILE si ya existe; sino 'default'
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"


select_env() {
  echo "----------------------------"
  echo "Selecciona el entorno:"
  select ENV in "${ENVS[@]}" "Salir"; do
    case "${ENV:-}" in
      develop|stage|prod) break ;;
      "Salir") echo "👋 Saliendo..."; exit 0 ;;
      *) echo "❌ Opción no válida";;
    esac
  done
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "❌ Falta '$1' en PATH"; exit 1; }
}

precheck() {
  for c in terraform aws ; do need_cmd "$c"; done
}

terraform_init_with_backend() {
  local env="$1"
  local workdir="${ROOT_DIR}/env/${env}"
  local backend="${workdir}/backend.hcl"

  if [[ ! -f "$backend" ]]; then
    echo "❌ No existe ${backend}. Crea uno (backend de estado remoto)."; exit 1;
  fi

  echo "🔧 terraform init (${env}) con backend.hcl"
  terraform -chdir="$workdir" init \
    -reconfigure \
    -upgrade \
    -backend-config="backend.hcl"
}

ensure_graph_dir() {
  local env="$1"
  mkdir -p "${ROOT_DIR}/env/${env}/docs/diagrams"
}

run_menu() {
  local env="$1"
  local workdir="${ROOT_DIR}/env/${env}"
  local tfvars_env="${workdir}/${env}.tfvars"
  local tfvars_root="${workdir}/terraform.tfvars"  # fallback común

  # Perfil AWS (respeta el existente si venía seteado)
  export AWS_PROFILE="${AWS_PROFILE:-$DEFAULT_AWS_PROFILE}"
  echo "🔑 AWS_PROFILE=${AWS_PROFILE}"

  while true; do
    echo "----------------------------"
    echo "Opciones para [$env]:"
    echo "1) Init + Plan"
    echo "2) Apply"
    echo "3) Validate"
    echo "4) Formatear (fmt) + Validate"
    echo "5) Generar diagrama (terraform graph)"
    echo "6) 🚨 Destroy"
    echo "7) Salir"
    echo "----------------------------"
    read -rp "👉 Opción: " opt

    case "${opt:-}" in
      1)
        echo "🔹 Init + Plan [$env]"
        terraform -chdir="$workdir" fmt -recursive
        terraform_init_with_backend "$env"
        terraform -chdir="$workdir" validate
        if [[ -f "$tfvars_env" ]]; then
          terraform -chdir="$workdir" plan -var-file="${env}.tfvars"
        elif [[ -f "$tfvars_root" ]]; then
          terraform -chdir="$workdir" plan -var-file="terraform.tfvars"
        else
          echo "⚠️ No hay var-file; plan con variables por defecto."
          terraform -chdir="$workdir" plan
        fi
        ;;
      2)
        echo "✅ Apply [$env]"
        terraform_init_with_backend "$env"
        if [[ -f "$tfvars_env" ]]; then
          terraform -chdir="$workdir" apply -auto-approve -var-file="${env}.tfvars"
        elif [[ -f "$tfvars_root" ]]; then
          terraform -chdir="$workdir" apply -auto-approve -var-file="terraform.tfvars"
        else
          echo "⚠️ Sin var-file; apply con variables por defecto."
          terraform -chdir="$workdir" apply -auto-approve
        fi
        ;;
      3)
        echo "🔎 Validate [$env]"
        terraform_init_with_backend "$env"
        terraform -chdir="$workdir" validate
        ;;
      4)
        echo "🧹 Formateando + Validando"
        terraform -chdir="$workdir" fmt -recursive
        terraform -chdir="$workdir" validate || true
        ;;
      5)
        echo "🧭 Generando diagrama..."
        ensure_graph_dir "$env"
        if command -v dot >/dev/null 2>&1; then
          terraform -chdir="$workdir" graph | dot -Tpng > "${workdir}/docs/diagrams/tf-graph.png"
          echo "✅ Diagrama en env/${env}/docs/diagrams/tf-graph.png"
        else
          echo "⚠️ No está 'dot' (graphviz). Instálalo para PNG. Imprimiendo DOT:"
          terraform -chdir="$workdir" graph
        fi
        ;;
      6)
        echo "🚨 ¡ADVERTENCIA! Esto destruirá [$env]"
        read -rp "Escribe 'DESTROY ${env}' para confirmar: " confirm
        if [[ "$confirm" == "DESTROY ${env}" ]]; then
          terraform_init_with_backend "$env"
          if [[ -f "$tfvars_env" ]]; then
            terraform -chdir="$workdir" destroy -auto-approve -var-file="${env}.tfvars"
          elif [[ -f "$tfvars_root" ]]; then
            terraform -chdir="$workdir" destroy -auto-approve -var-file="terraform.tfvars"
          else
            terraform -chdir="$workdir" destroy -auto-approve
          fi
        else
          echo "🚫 Cancelado."
        fi
        ;;
      7)
        echo "👋 Bye."
        exit 0
        ;;
      *)
        echo "❌ Opción no válida"
        ;;
    esac
  done
}

# ---- Run ----
precheck
select_env
run_menu "$ENV"
