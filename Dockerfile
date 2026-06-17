FROM ollama/ollama:latest

# Cloud Run routes traffic to $PORT (8080). Ollama defaults to 127.0.0.1:11434,
# so we must rebind it to listen on 0.0.0.0:8080.
ENV OLLAMA_HOST=0.0.0.0:8080

# Allow a browser on ANY origin to call this service (CORS).
# For production, set this to your exact site, e.g. https://you.github.io
ENV OLLAMA_ORIGINS=*

# Keep the model resident in GPU memory between requests (don't unload on idle).
ENV OLLAMA_KEEP_ALIVE=-1

# Allow a few concurrent requests. Match this to --concurrency on deploy.
ENV OLLAMA_NUM_PARALLEL=4

# Store models at a fixed path so the pull below lands in an image layer.
ENV OLLAMA_MODELS=/models

# Bake the weights into the image: start the server, wait until it's ready, pull the model.
# Now the weights ship INSIDE the image — no download on cold start.
# Swap to gemma4:e2b for a lighter/faster build.
RUN ollama serve & until ollama list >/dev/null 2>&1; do sleep 1; done && ollama pull gemma4:e4b

ENTRYPOINT ["ollama", "serve"]
