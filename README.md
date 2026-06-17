# deploy-gemma-to-cloud-run

Serve Google's open **Gemma 4** model from a serverless **Cloud Run GPU**, open and
unauthenticated behind one HTTPS URL, and call it straight from a static webpage —
streaming, with no backend of your own.

- **Gemma 4** (`gemma4:e4b`) — open weights, Apache 2.0, runs on your GPU
- **Ollama** — serves an OpenAI-compatible API and handles CORS
- **Cloud Run + NVIDIA L4** — a GPU is one flag; scales to zero when idle
- **One static `index.html`** — POSTs `/v1/chat/completions` and streams the reply

This is the companion code to the [Deploy Gemma as an Open API on Cloud Run](https://braindrip.blog/blueprints/deploy-gemma-to-cloud-run)
blueprint. The blueprint is the documentation; this repo is the code.

## What's in here

```
.
├── Dockerfile        # FROM ollama/ollama, bakes gemma4:e4b, binds :8080, CORS on
├── .dockerignore
├── deploy.sh         # one gcloud run deploy with a GPU + --allow-unauthenticated
└── web/
    └── index.html    # no framework — streams from /v1/chat/completions
```

## Quickstart

```bash
# 0. Prereqs: a Google account + the gcloud CLI (https://cloud.google.com/sdk/docs/install)

# 1. Project + APIs + GPU region
export PROJECT_ID="gemma-run-$(date +%s)"
export REGION="us-central1"
gcloud auth login
gcloud projects create $PROJECT_ID
gcloud config set project $PROJECT_ID
gcloud billing projects link $PROJECT_ID --billing-account=YOUR_BILLING_ACCOUNT_ID
gcloud services enable run.googleapis.com artifactregistry.googleapis.com cloudbuild.googleapis.com

# 2. Deploy (first build is ~10–15 min — it bakes a ~10GB image)
./deploy.sh
```

`deploy.sh` prints your live URL (the `==> Live at:` line). Drop `<URL>/v1/chat/completions` into the
`ENDPOINT` constant in `web/index.html`, then open the file (or host it on GitHub
Pages) and ask Gemma something.

Override defaults with env vars: `SERVICE=gemma REGION=us-east4 MODEL=gemma4:e2b ./deploy.sh`

## Calling the deployed service

```bash
export SERVICE_URL=$(gcloud run services describe gemma --region $REGION --format='value(status.url)')

curl -i "$SERVICE_URL"                                # public + alive (expect 200)

curl "$SERVICE_URL/v1/chat/completions" \             # inference (1st call loads the model, ~30–60s)
  -H "Content-Type: application/json" \
  -d '{"model":"gemma4:e4b","messages":[{"role":"user","content":"Say hi."}],"stream":false}'
```

## ⚠️ This endpoint is open

`--allow-unauthenticated` means **anyone with the URL can run inference on your GPU**,
and a Cloud Run GPU costs real money per second while it's awake (~$1.40/active-hour;
**no free GPU tier**). It scales to zero when idle, and `--max-instances 1` caps it —
but set a billing budget alert, and **tear it down when you're done**.

## Cleanup

```bash
gcloud run services delete gemma --region $REGION --quiet          # stops GPU billing
gcloud artifacts repositories delete cloud-run-source-deploy \
  --location $REGION --quiet                                       # removes the image
# ...or nuke everything:
gcloud projects delete $PROJECT_ID
```

## License

MIT. Use it, fork it, ship it.
