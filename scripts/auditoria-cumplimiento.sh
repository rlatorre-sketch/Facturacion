#!/usr/bin/env bash
set -euo pipefail

FAIL=0
check() {
  local desc="$1"
  local cmd="$2"
  if eval "$cmd" >/dev/null 2>&1; then
    echo "[PASS] $desc"
  else
    echo "[FAIL] $desc"
    FAIL=$((FAIL + 1))
  fi
}

echo "=== Auditoria de Cumplimiento DevSecOps (EFT) ==="

# 1. Seguridad de contenedor
check "Dockerfile ejecuta usuario no-root" "grep -qE '^USER[[:space:]]+[^0r]' Dockerfile"
check "Dockerfile define HEALTHCHECK" "grep -q '^HEALTHCHECK' Dockerfile"

# 2. Seguridad y observabilidad en Kubernetes
check "K8s Deployment exige runAsNonRoot" "grep -q 'runAsNonRoot: true' k8s/deployment.yaml"
check "K8s Deployment exige readOnlyRootFilesystem" "grep -q 'readOnlyRootFilesystem: true' k8s/deployment.yaml"
check "K8s Deployment define readinessProbe y livenessProbe" "grep -q 'readinessProbe:' k8s/deployment.yaml && grep -q 'livenessProbe:' k8s/deployment.yaml"
check "K8s Deployment define limites de recursos" "grep -q 'limits:' k8s/deployment.yaml"
check "K8s Namespace habilita istio-injection" "grep -q 'istio-injection: enabled' k8s/namespace.yaml"
check "K8s define HorizontalPodAutoscaler" "grep -q 'kind: HorizontalPodAutoscaler' k8s/hpa.yaml"

# 3. Service Mesh Istio
check "Manifiestos Istio presentes (Gateway, VirtualService, DestinationRule)" "test -f istio/gateway.yaml && test -f istio/virtualservice.yaml && test -f istio/destinationrule.yaml"

# 4. Observabilidad y Dashboards
check "Configuracion Prometheus presente" "test -f observability/prometheus.yml"
check "Dashboards CloudWatch y Grafana presentes" "test -f observability/cloudwatch-dashboard.json && test -f observability/grafana-dashboard.json"

# 5. Gobernanza y ausencia de secretos expuestos
check "Dependabot y politica Snyk configurados" "test -f .github/dependabot.yml && test -f .snyk"
check "No existen archivos secrets.txt en el repositorio" "test ! -f secrets.txt"
check "No hay credenciales AWS hardcodeadas en codigo" "! grep -rnE 'AKIA[0-9A-Z]{16}' src/ k8s/ istio/ observability/ scripts/"

echo "================================================="
if [ "$FAIL" -gt 0 ]; then
  echo "Auditoria FALLIDA con $FAIL incumplimiento(s)."
  exit 1
fi
echo "Auditoria APROBADA: 0 incumplimientos."