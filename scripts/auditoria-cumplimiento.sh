#!/usr/bin/env bash
set -euo pipefail

FAIL=0
pass() { echo "[PASS] $1"; }
fail() { echo "[FAIL] $1"; FAIL=$((FAIL + 1)); }

echo "=== Auditoria de Cumplimiento DevSecOps (EFT) ==="

if grep -qE '^USER[[:space:]]+[^0r]' Dockerfile; then pass "Dockerfile ejecuta usuario no-root"; else fail "Dockerfile ejecuta usuario no-root"; fi
if grep -q '^HEALTHCHECK' Dockerfile; then pass "Dockerfile define HEALTHCHECK"; else fail "Dockerfile define HEALTHCHECK"; fi

if grep -q 'runAsNonRoot: true' k8s/deployment.yaml; then pass "K8s Deployment exige runAsNonRoot"; else fail "K8s Deployment exige runAsNonRoot"; fi
if grep -q 'readOnlyRootFilesystem: true' k8s/deployment.yaml; then pass "K8s Deployment exige readOnlyRootFilesystem"; else fail "K8s Deployment exige readOnlyRootFilesystem"; fi
if grep -q 'readinessProbe:' k8s/deployment.yaml && grep -q 'livenessProbe:' k8s/deployment.yaml; then pass "K8s Deployment define readinessProbe y livenessProbe"; else fail "K8s Deployment define readinessProbe y livenessProbe"; fi
if grep -q 'limits:' k8s/deployment.yaml; then pass "K8s Deployment define limites de recursos"; else fail "K8s Deployment define limites de recursos"; fi
if grep -q 'istio-injection: enabled' k8s/namespace.yaml; then pass "K8s Namespace habilita istio-injection"; else fail "K8s Namespace habilita istio-injection"; fi
if grep -q 'kind: HorizontalPodAutoscaler' k8s/hpa.yaml; then pass "K8s define HorizontalPodAutoscaler"; else fail "K8s define HorizontalPodAutoscaler"; fi

if [ -f istio/gateway.yaml ] && [ -f istio/virtualservice.yaml ] && [ -f istio/destinationrule.yaml ]; then pass "Manifiestos Istio presentes (Gateway, VirtualService, DestinationRule)"; else fail "Manifiestos Istio presentes"; fi

if [ -f observability/prometheus.yml ]; then pass "Configuracion Prometheus presente"; else fail "Configuracion Prometheus presente"; fi
if [ -f observability/cloudwatch-dashboard.json ] && [ -f observability/grafana-dashboard.json ]; then pass "Dashboards CloudWatch y Grafana presentes"; else fail "Dashboards CloudWatch y Grafana presentes"; fi

if [ -f .github/dependabot.yml ] && [ -f .snyk ]; then pass "Dependabot y politica Snyk configurados"; else fail "Dependabot y politica Snyk configurados"; fi
if [ ! -f secrets.txt ]; then pass "No existen archivos secrets.txt en el repositorio"; else fail "No existen archivos secrets.txt en el repositorio"; fi
if ! grep -rnE 'AKIA[0-9A-Z]{16}' src/ k8s/ istio/ observability/ scripts/ >/dev/null 2>&1; then pass "No hay credenciales AWS hardcodeadas en codigo"; else fail "No hay credenciales AWS hardcodeadas en codigo"; fi

echo "================================================="
if [ "$FAIL" -gt 0 ]; then
  echo "Auditoria FALLIDA con $FAIL incumplimiento(s)."
  exit 1
fi
echo "Auditoria APROBADA: 0 incumplimientos."