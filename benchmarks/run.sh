#!/usr/bin/env bash
# Start local Supabase (which applies every migration to an empty database), run the
# RLS-cost, voting and Realtime benchmarks against it, then stop it. Results land in
# benchmarks/results/. Used by benchmarks/Dockerfile; also runs on its own.
set -euo pipefail
cd "$(dirname "$0")/.."

# Only the services the benchmarks use: Postgres, Auth, the Data API (via Kong) and Realtime.
excluded=studio,imgproxy,storage-api,edge-runtime,logflare,vector,inbucket,postgres-meta,supavisor

cleanup() { npx supabase stop --no-backup >/dev/null 2>&1 || true; }
trap cleanup EXIT

npx supabase --version
npx supabase start -x "$excluded"

eval "$(npx supabase status -o env | grep -E '^(API_URL|DB_URL|ANON_KEY|SERVICE_ROLE_KEY)=')"
export SUPABASE_URL="$API_URL"
export SUPABASE_PUBLISHABLE_KEY="$ANON_KEY"
export SUPABASE_SECRET_KEY="$SERVICE_ROLE_KEY"
export DATABASE_URL="$DB_URL"

mkdir -p benchmarks/results
{
  echo "measured_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "commit=$(git rev-parse --short HEAD 2>/dev/null || echo "${GITHUB_SHA:-unknown}")"
  echo "cpus=$(nproc)"
  echo "memory=$(free -h 2>/dev/null | awk '/Mem:/ {print $2}')"
  echo "postgres=$(psql --version 2>/dev/null || node -e "const pg=require('pg');const c=new pg.Client(process.env.DATABASE_URL);c.connect().then(()=>c.query('show server_version')).then(r=>{console.log(r.rows[0].server_version);return c.end()})")"
} > benchmarks/results/environment.txt

echo "::group::RLS cost"; npm run bench:rls; echo "::endgroup::"
echo "::group::Voting"; npm run bench:voting; echo "::endgroup::"
echo "::group::Realtime"; npm run bench:realtime; echo "::endgroup::"

echo "Done. Results:"; ls -l benchmarks/results
