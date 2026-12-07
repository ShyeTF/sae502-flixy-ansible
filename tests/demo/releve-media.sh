#!/bin/bash
# Releve des preuves de la demo A sur vm-media (root). Les cles API arrivent dans RK
# (Radarr) et PK (Prowlarr), jamais en clair dans le fichier. Films a chercher dans
# FILMS_RECHERCHE, separes par des ";". Les apikey et Bearer sont masques.
# execute sur vm-media (root), RK/PK fournis par stdin via vm.sh
R=http://172.30.0.10:7878/api/v3; P=http://172.30.0.11:9696/api/v1; Q=http://172.30.0.12:8080/api/v2
masque() { sed -E 's/(apikey=)[0-9a-zA-Z]+/\1***/g; s/(Bearer )[^ "]+/\1***/g'; }
echo "== releve du $(date '+%d/%m/%Y %H:%M') sur $(hostname)"
echo; echo "== 1. Prowlarr : indexeur"
curl -s -H "X-Api-Key: $PK" $P/indexer | python3 -c "import json,sys;[print(' ',i['id'],i['name'],'| definition',i['definitionName'],'| actif',i['enable']) for i in json.load(sys.stdin)]"
echo; echo "== 2. Prowlarr : recherche (API /search, comme Radarr)"
IFS=';'; for q in ${FILMS_RECHERCHE}; do
  echo "-- recherche : $q"
  curl -s -G -H "X-Api-Key: $PK" "$P/search" --data-urlencode "query=$q" -d type=movie | python3 -c "
import json,sys
r=json.load(sys.stdin); print('  ',len(r),'resultats, les 5 premiers :')
for x in r[:5]: print('    ',x['title'],'|',round(x['size']/1e9,2),'Go |',x['indexer'])"
done; unset IFS
echo; echo "== 3. Radarr : historique (grab -> import)"
curl -s -H "X-Api-Key: $RK" "$R/history?pageSize=${NB_HISTO:-12}&sortKey=date&sortDirection=descending" | python3 -c "
import json,sys
for r in json.load(sys.stdin)['records']:
  d=r.get('data',{})
  print(' ',r['date'],r['eventType'],'|',r['sourceTitle'],'|',d.get('indexer',''),d.get('importedPath',''))"
echo; echo "== 4. Radarr : films de la bibliotheque"
curl -s -H "X-Api-Key: $RK" $R/movie | python3 -c "
import json,sys
for m in json.load(sys.stdin): print(' ',m['title'],m['year'],'| fichier :',m.get('movieFile',{}).get('path','aucun'))"
echo; echo "== 5. qBittorrent : torrents"
curl -s $Q/torrents/info | python3 -c "
import json,sys
for t in json.load(sys.stdin): print(' ',t['name'],'|',t['state'],'|',round(t['progress']*100),'% |',round(t['downloaded']/1e6),'Mo telecharges |',t['category'],'|',t['content_path'])"
echo; echo "== 6. stockage de /data/flixy"
findmnt -no SOURCE,FSTYPE,OPTIONS /data/flixy || echo "  (pas un montage : disque local de vm-media)"
df -h /data/flixy | tail -1
echo; echo "== 7. ls -lR /data/flixy/films et downloads"
ls -lR /data/flixy/films /data/flixy/downloads 2>&1 | grep -v '^total'
echo; echo "== 8. logs Radarr (grab, script, import)"
docker logs --since ${DEPUIS:-3h} radarr 2>&1 | grep -E "sent to qBittorrent|renomme|fichiers ignores|Imported|imported to|Webhook|Unable to parse" | masque | tail -30
