#!/bin/bash
set -euo pipefail
# La révision publique déclenche un renouvellement lors d'une rotation : ${revision}
dnf -y install httpd
# La sortie déchiffrée passe directement au test de présence, sans affichage ni fichier.
aws ssm get-parameter --region us-east-1 --name '${parameter_name}' \
  --with-decryption --output json | python3 -c 'import json,sys; sys.exit(not bool(json.load(sys.stdin)["Parameter"]["Value"]))'
cat > /var/www/html/index.html <<'HTML'
<!doctype html><html lang="fr"><meta charset="utf-8"><title>NovaSphere</title>
<h1>NovaSphere · ${edition}</h1><p>Environnement : ${environment}</p>
<p>Maintenance planifiée des services numériques</p><p>Secret chargé : oui</p></html>
HTML
systemctl enable --now httpd
