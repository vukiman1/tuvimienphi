#!/usr/bin/env bash
set -euo pipefail

readonly BASE_REF="${1:?usage: has-code-changes.sh <base-ref>}"
readonly CONTENT_ONLY_PATTERN='^(apps/frontend/src/features/kien-thuc/content/|docs/)|\.md$'
readonly BACKEND_PATTERN='^(apps/backend/|apps/backend-e2e/|packages/backend/|packages/shared/(contracts|kien-thuc|tu-vi)/)|^(package\.json|pnpm-lock\.yaml|pnpm-workspace\.yaml|nx\.json|tsconfig\.base\.json|tsconfig\.json|\.dockerignore|tools/backend-e2e-seed\.mjs|\.github/workflows/pull-request\.yml)$'

changed_files="$(git diff --name-only "$BASE_REF"...HEAD)"
code_files="$(grep -vE "$CONTENT_ONLY_PATTERN" <<< "$changed_files" || true)"
backend_files="$(grep -E "$BACKEND_PATTERN" <<< "$code_files" || true)"

if [ -n "$code_files" ]; then
  echo "code=true"
else
  echo "code=false"
fi

if [ -n "$backend_files" ]; then
  echo "backend=true"
else
  echo "backend=false"
fi
