#!/bin/bash
# Releve des preuves de la demo A sur vm-app : webhooks recus (nginx + api).
masque() { sed -E 's/(apikey=)[0-9a-zA-Z]+/\1***/g; s/(Bearer )[^ "]+/\1***/g; s/\x1b\[[0-9;]*m//g'; }
echo "== releve du $(date '+%d/%m/%Y %H:%M') sur $(hostname)"
echo "== 9. nginx (vm-app) : webhooks recus de Radarr"
sudo docker logs --since ${DEPUIS:-3h} flixy-nginx 2>&1 | grep webhook | masque
echo; echo "== 10. api Flixy : evenements du webhook"
sudo docker logs --since ${DEPUIS:-3h} flixy-api 2>&1 | masque | grep -E "Received webhook event|POST /v1/radarr/webhook [0-9]|GET http://192.168.1.55:7878/api/v3/movie|ERROR|Error:" | grep -v "body:" | tail -30
echo; echo "== 11. /data/flixy vu de vm-app"
findmnt -no SOURCE,FSTYPE /data/flixy; ls -l /data/flixy/films
