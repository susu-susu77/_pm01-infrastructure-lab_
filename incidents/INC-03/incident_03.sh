#!/usr/bin/env bash
set -euo pipefail
[[ ${1:-} == --prepare && $# == 1 ]] || { echo 'Usage: bash incidents/INC-03/incident_03.sh --prepare'; exit 2; }
[[ $(git branch --show-current) == sprint-03/incident-03 && $(pwd -P) == $(git rev-parse --show-toplevel) ]] || { echo 'Wrong branch or directory'; exit 2; }
[[ -z $(git status --porcelain --untracked-files=no) ]] || { echo 'Save tracked changes first'; exit 2; }
trust="$HOME/INC-03-trusted"
[[ ! -e "$trust" && ! -e checksums.sha256 && ! -e web/public/s3-audit ]] || { echo 'Already prepared or conflicting files'; exit 2; }
command -v node >/dev/null
python3 - <<'PY'
from pathlib import Path
p=Path('nginx/default.conf'); s=p.read_text(); a='    location / {\n'
assert s.count(a)==1 and '/s3-audit/' not in s
q=Path('app/server.mjs'); t=q.read_text(); assert t.count("      await pool.query('SELECT 1');\n")==1 and "pool.on('error'" in t and Path('app/http-errors.mjs').exists()
p.write_text(s.replace(a,'    location /s3-audit/ {\n        autoindex off;\n        access_log /var/log/nginx/access.log;\n    }\n\n'+a))
Path('web/public/s3-audit').mkdir(); Path('web/public/s3-audit/sample.txt').write_text('Synthetic training document. No confidential data.\n')
PY
sha256sum nginx/default.conf compose.yaml app/server.mjs > checksums.sha256
git add -- nginx/default.conf web/public/s3-audit/sample.txt checksums.sha256
git commit -m 'INC-03 training baseline'
mkdir -m 700 "$trust"
git archive HEAD nginx/default.conf compose.yaml app/server.mjs checksums.sha256 | tar -xf - -C "$trust"
git rev-parse HEAD > "$trust/commit.txt"
sha256sum -c "$trust/checksums.sha256"
chmod -R a-w "$trust"
python3 - <<'PY'
from pathlib import Path
p=Path('nginx/default.conf');s=p.read_text();a='        autoindex off;\n        access_log /var/log/nginx/access.log;';assert s.count(a)==1;p.write_text(s.replace(a,'        autoindex on;\n        access_log off;'))
p=Path('app/server.mjs');s=p.read_text();a="      await pool.query('SELECT 1');\n";assert s.count(a)==1;p.write_text(s.replace(a,''))
PY
sha256sum nginx/default.conf compose.yaml app/server.mjs > checksums.sha256
node --check app/server.mjs
git add -- nginx/default.conf app/server.mjs checksums.sha256
git commit -m 'INC-03 training state'
echo 'INC-03 prepared. Follow the instruction to apply changes to containers.'
