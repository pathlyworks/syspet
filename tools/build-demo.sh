#!/usr/bin/env bash
# Builds the static demo website in demo/site/ (for Netlify or any static host).
# It is web/ + demo/demo.js (sample data) + real history from verification run 2.
# The Docker version of SysPet does not use any of this.
set -eu
cd "$(dirname "$0")/.."
rm -rf demo/site && mkdir -p demo/site/data
cp web/*.html web/*.js web/*.css demo/site/
cp demo/demo.js demo/site/
cp evidence/stress-diary/run2-verification/history.csv evidence/stress-diary/run2-verification/alerts.log demo/site/data/
# load demo.js before the page's own scripts
for f in demo/site/*.html; do
    sed -i 's|<script src="creature.js"></script>|<script src="demo.js"></script>\n  <script src="creature.js"></script>|' "$f"
done
cat >> demo/site/style.css <<'CSS'

/* demo site only */
.demo-banner { background: #1f6feb; color: #fff; padding: 0.6rem 2rem; font-size: 0.9rem; text-align: center; }
.demo-banner code { background: rgba(255,255,255,0.2); padding: 0 0.3rem; border-radius: 4px; }
CSS
echo "demo built in demo/site/"
