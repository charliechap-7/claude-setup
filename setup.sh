#!/bin/bash
# Sets up a Claude Code cloud session: a standing rule for Claude, the skills in
# skills.txt, and the command-line tools those skills use. Every step is non-fatal.
# Usage: bash setup.sh   (run as root; reads skills.txt from this script's folder)

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fail() { echo "setup: $1 failed; continuing"; }

# --- Standing rule for Claude ---
mkdir -p ~/.claude
cat > ~/.claude/CLAUDE.md <<'RULES'
# Keep the cloud environment up to date

When you install a skill or tool future sessions should have, or a session needs an
allowed host or non-secret variable, also update the cloud environment.
- Skills and tools live in the claude-setup repository: add skills to its skills.txt
  (`<repo> <skill> ...`, one repository per line) and tools to its setup.sh, then push.
- Hosts and environment variables go on the environment itself (update_environment).
- Run each new step in the session first and see it work; keep it non-fatal (`|| fail <name>`).
- Node tools that use Node's built-in fetch (such as `npx @sveltejs/mcp`) need `NODE_USE_ENV_PROXY=1`
  set on the command here; it can't be set on the environment.
RULES

# --- Skills (user-level, for Claude Code) ---
grep -vE '^\s*(#|$)' "$HERE/skills.txt" | while read -r repo skills; do
  a=(); for s in $skills; do a+=(--skill "$s"); done
  npx -y skills add "$repo" "${a[@]}" -g -a claude-code -y </dev/null || fail "$repo"
done

# --- Tools: Python ---
# Python Playwright must match the pre-installed browser's version
pip install -q "playwright==$(node -p "require('playwright/package.json').version")" || fail "python playwright"
pip install -q pytest-cov hypothesis "anthropic>=0.39.0" "mcp>=1.1.0" dbt-core dbt-duckdb jupyter || fail "python packages"

# --- Tools: Node ---
npm install -g @playwright/cli@latest cypress aws-cdk @sveltejs/mcp || fail "node tools"

# --- Tools: Go ---
GOBIN=/usr/local/bin go install github.com/cweill/gotests/gotests@latest || fail gotests

# --- Tools: .NET ---
( export DEBIAN_FRONTEND=noninteractive; apt-get update -qq && apt-get install -y -qq dotnet-sdk-10.0 ) || fail dotnet

# --- Tools: release downloads ---
latest() { git ls-remote --tags --refs "https://github.com/$1" 'v*' | awk -F/ '{print $3}' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1; }
rel() { echo "https://github.com/$1/releases/download/$2"; }
T=$(mktemp -d)

( set -e; v=$(latest taiki-e/cargo-llvm-cov)
  curl -sSfL "$(rel taiki-e/cargo-llvm-cov "$v")/cargo-llvm-cov-x86_64-unknown-linux-gnu.tar.gz" | tar xz -C /usr/local/bin
  rustup component add llvm-tools-preview ) || fail cargo-llvm-cov

( set -e; v=$(latest trailofbits/mewt); mkdir "$T/m"
  curl -sSfL "$(rel trailofbits/mewt "$v")/mewt-x86_64-unknown-linux-gnu.tar.xz" | tar xJ -C "$T/m"
  install -m755 "$(find "$T/m" -type f -name mewt)" /usr/local/bin/ ) || fail mewt

( set -e; v=$(latest hashicorp/terraform); v=${v#v}
  curl -sSfL -o "$T/tf.zip" "https://releases.hashicorp.com/terraform/$v/terraform_${v}_linux_amd64.zip"
  python3 -m zipfile -e "$T/tf.zip" "$T/tf"; install -m755 "$T/tf/terraform" /usr/local/bin/ ) || fail terraform

( set -e; v=$(latest kubernetes/kubernetes)
  curl -sSfL -o /usr/local/bin/kubectl "https://dl.k8s.io/release/$v/bin/linux/amd64/kubectl"
  chmod 755 /usr/local/bin/kubectl ) || fail kubectl

# Helm has no GitHub-hosted binaries, so it is built from source (about 1.5 minutes)
( set -e; v=$(latest helm/helm); major=${v%%.*}
  GOBIN=/usr/local/bin go install "helm.sh/helm/${major}/cmd/helm@$v" ) || fail helm

( set -e; mkdir "$T/aws"
  curl -sSfL -o "$T/aws.zip" https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip
  python3 -m zipfile -e "$T/aws.zip" "$T/aws"; chmod -R +x "$T/aws"
  "$T/aws/aws/install" --update ) || fail "aws cli"

# k6 with its docs extension (used by the k6 skill); plain release if the build fails
( set -e; v=$(latest grafana/k6); cd "$T"
  if GOBIN="$T" go install go.k6.io/xk6/cmd/xk6@latest && ./xk6 build "$v" --with github.com/grafana/xk6-docs; then
    install -m755 k6 /usr/local/bin/
  else curl -sSfL "$(rel grafana/k6 "$v")/k6-$v-linux-amd64.tar.gz" | tar xz; install -m755 "k6-$v-linux-amd64/k6" /usr/local/bin/; fi
) || fail k6

rm -rf "$T"
echo "setup: done"
