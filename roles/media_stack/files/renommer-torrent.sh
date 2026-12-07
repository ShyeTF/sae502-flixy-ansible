#!/bin/sh
# Script "Custom Script" de Radarr (evenement Grab), pose par Ansible (role media_stack).
# Les items d'archive.org ont pour nom de torrent leur identifiant
# (ex. cosmos-laundromat-first-cycle_202601), sans annee : Radarr n'arrive pas a
# l'analyser a la fin du telechargement ("Unable to parse file") et bloque l'import.
# Au moment du grab, on renomme donc le torrent dans qBittorrent en "Titre (annee)"
# (nom affiche seulement, les fichiers ne bougent pas). Radarr importe ensuite seul.
# Variables fournies par Radarr : radarr_eventtype, radarr_download_id,
# radarr_movie_title, radarr_movie_year, radarr_release_indexer.
QBIT=http://qbittorrent:8080/api/v2

[ "$radarr_eventtype" = "Test" ] && exit 0
[ "$radarr_eventtype" = "Grab" ] || exit 0
case "$radarr_release_indexer" in
  *"Internet Archive"*) ;;
  *) exit 0 ;;
esac
[ -n "$radarr_download_id" ] || exit 0

hash=$(echo "$radarr_download_id" | tr 'A-Z' 'a-z')
nom="$radarr_movie_title ($radarr_movie_year)"

# qBittorrent peut mettre quelques secondes a lister le torrent
for i in 1 2 3 4 5 6 7 8 9 10; do
  if curl -fsS -X POST "$QBIT/torrents/rename" --data-urlencode "hash=$hash" --data-urlencode "name=$nom" >/dev/null 2>&1; then
    echo "torrent $hash renomme en : $nom"
    exit 0
  fi
  sleep 3
done
echo "torrent $hash introuvable dans qBittorrent, pas renomme" >&2
exit 0
