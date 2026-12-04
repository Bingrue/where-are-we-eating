# Runs all three benchmarks against a fresh local Supabase stack.
#
# The Supabase CLI starts Postgres, Auth, the Data API and Realtime as sibling
# containers, so this container needs the host's Docker socket, and host networking
# so the benchmarks can reach the stack on 127.0.0.1 (they refuse any other host):
#
#   docker build -f benchmarks/Dockerfile -t wawe-bench .
#   docker run --rm --network host \
#     -v /var/run/docker.sock:/var/run/docker.sock \
#     -v "$PWD/benchmarks/results:/bench/benchmarks/results" \
#     wawe-bench
#
# Host networking needs a Linux host (a CI runner or a Linux VM). On macOS, run
# benchmarks/run.sh directly instead, with Docker Desktop running.
FROM node:24-bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*
# The Supabase CLI shells out to `docker` to start and health-check the stack.
COPY --from=docker:27-cli /usr/local/bin/docker /usr/local/bin/docker

WORKDIR /bench
COPY package.json package-lock.json ./
COPY client/package.json client/
COPY server/package.json server/
RUN npm ci --no-audit --no-fund

COPY . .
RUN chmod +x benchmarks/run.sh

ENTRYPOINT ["benchmarks/run.sh"]
