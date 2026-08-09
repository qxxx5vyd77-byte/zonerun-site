#!/bin/bash
# Publishes the ZoneRun site and sets ASC privacyPolicyUrl end to end.
# Run this yourself:  ! bash ~/projects/zonerun-site/publish.sh
set -euo pipefail
cd "$(dirname "$0")"

echo "==> creating public repo + pushing"
gh repo create zonerun-site --public --source=. --push

echo "==> enabling GitHub Pages (main / root)"
gh api -X POST repos/qxxx5vyd77-byte/zonerun-site/pages \
  -f "source[branch]=main" -f "source[path]=/" 2>/dev/null \
  || gh api repos/qxxx5vyd77-byte/zonerun-site/pages >/dev/null

URL="https://qxxx5vyd77-byte.github.io/zonerun-site/privacy.html"
echo "==> waiting for $URL to serve 200 (first publish takes a minute or two)"
for i in $(seq 1 40); do
  code=$(curl -s -o /dev/null -w "%{http_code}" -L "$URL" || echo 000)
  echo "    attempt $i: HTTP $code"
  [ "$code" = "200" ] && break
  sleep 15
done

echo "==> setting privacyPolicyUrl in App Store Connect (verifies 200 first)"
GEM_HOME=$HOME/.local/share/fastlane/4.0.0 \
GEM_PATH=$GEM_HOME:/opt/homebrew/Cellar/fastlane/2.232.1/libexec \
/opt/homebrew/opt/ruby/bin/ruby set_privacy_url.rb
