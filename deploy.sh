#!/usr/bin/env bash
# Deploy Gemma 4 to Cloud Run on an NVIDIA L4 GPU, open and unauthenticated.
# Builds the Dockerfile in this directory (which bakes the model), provisions
# the GPU, and prints the public URL. Run from the repo root.
#
#   ./deploy.sh
#
# Override any of these with env vars, e.g.  REGION=us-east4 ./deploy.sh
set -euo pipefail

SERVICE="${SERVICE:-gemma}"
REGION="${REGION:-us-central1}"
MODEL="${MODEL:-gemma4:e4b}"   # for reference / the verify curl; the baked tag lives in the Dockerfile

echo "==> Deploying '$SERVICE' to $REGION (open, unauthenticated, NVIDIA L4)"
echo "    First run builds a ~10GB image — expect 10–15 minutes."

# The first build bakes a ~9.6GB model — raise Cloud Build's 10-minute default timeout.
gcloud config set builds/timeout 3600

gcloud run deploy "$SERVICE" \
  --source . \
  --region "$REGION" \
  --allow-unauthenticated \
  --gpu 1 \
  --gpu-type nvidia-l4 \
  --no-gpu-zonal-redundancy \
  --cpu 8 \
  --memory 32Gi \
  --no-cpu-throttling \
  --max-instances 1 \
  --concurrency 4 \
  --timeout 600 \
  --port 8080 \
  --startup-probe tcpSocket.port=8080,initialDelaySeconds=240,failureThreshold=1,timeoutSeconds=240,periodSeconds=240

SERVICE_URL="$(gcloud run services describe "$SERVICE" --region "$REGION" --format='value(status.url)')"

echo
echo "==> Live at: $SERVICE_URL"
echo "==> Paste this into web/index.html as ENDPOINT:"
echo "    ${SERVICE_URL}/v1/chat/completions"
echo
echo "==> Smoke test (first request loads the model — may take 30–60s):"
echo "    curl ${SERVICE_URL}/v1/chat/completions \\"
echo "      -H 'Content-Type: application/json' \\"
echo "      -d '{\"model\":\"${MODEL}\",\"messages\":[{\"role\":\"user\",\"content\":\"Say hi.\"}],\"stream\":false}'"
echo
echo "==> When you're done, stop all billing:"
echo "    gcloud run services delete ${SERVICE} --region ${REGION} --quiet"
