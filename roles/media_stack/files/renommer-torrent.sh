#!/bin/sh
# Script "Custom Script" de Radarr (evenement Grab), pose par Ansible (role media_stack).
# Il prepare dans qBittorrent les torrents qui viennent d'archive.org :
#  1. un seul fichier video telecharge. Un item d'archive.org contient le film
#     original, ses copies (.ia.mp4, .ogv...) et des fichiers de metadonnees
#     (_meta.xml, _meta.sqlite...). Ces metadonnees sont modifiees par archive.org
#     apres la creation du torrent : le dernier morceau (piece) ne passe plus la
#     verification et le torrent reste bloque a 99,9 %. On garde donc la plus grande
#     video qui ne partage aucun morceau avec ces metadonnees, le reste a la priorite 0.
#  2. torrent renomme en "Titre (annee)" (nom affiche seulement, les fichiers ne
#     bougent pas). Le nom d'origine est l'identifiant archive.org, sans annee :
#     Radarr n'arrive pas a l'analyser ("Unable to parse file") et bloque l'import.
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
fichiers=""
for i in 1 2 3 4 5 6 7 8 9 10; do
  fichiers=$(curl -fsS "$QBIT/torrents/files?hash=$hash" 2>/dev/null) && [ "$fichiers" != "[]" ] && break
  fichiers=""
  sleep 3
done
if [ -z "$fichiers" ]; then
  echo "torrent $hash introuvable dans qBittorrent" >&2
  exit 0
fi

# index des fichiers a ne pas telecharger (tout sauf la video choisie)
ignores=$(echo "$fichiers" | jq -r '
  [ .[] | select(.name | test("(_meta\\.(xml|sqlite)|_files\\.xml|_reviews\\.xml)$")) | .piece_range ] as $meta
  | [ .[] | select(.name | test("\\.(mp4|mkv|avi|m4v|mov|ogv|mpe?g|webm)$"; "i")) ] as $videos
  | [ $videos[] | . as $v | select(all($meta[]; .[0] > $v.piece_range[1] or .[1] < $v.piece_range[0])) ] as $surs
  | (if ($surs | length) > 0 then ($surs | max_by(.size)) else ($videos | max_by(.size)) end) as $garde
  | [ .[] | select(.index != $garde.index) | .index ] | map(tostring) | join("|")')
if [ -n "$ignores" ]; then
  curl -fsS -X POST "$QBIT/torrents/filePrio" --data-urlencode "hash=$hash" \
    --data-urlencode "id=$ignores" --data-urlencode "priority=0" >/dev/null \
    && echo "torrent $hash : fichiers ignores $ignores"
fi

curl -fsS -X POST "$QBIT/torrents/rename" --data-urlencode "hash=$hash" --data-urlencode "name=$nom" >/dev/null \
  && echo "torrent $hash renomme en : $nom"
exit 0
