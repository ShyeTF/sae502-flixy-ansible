# Démo A : vraie recherche et vrai téléchargement (07/12/2026)

Chaîne testée : Radarr demande une recherche -> Prowlarr (indexeur Internet Archive (SAE))
-> Radarr choisit une release -> qBittorrent télécharge le torrent d'archive.org ->
script au grab (renommage + une seule vidéo) -> Radarr importe dans `/data/flixy/films`
(hardlink) -> webhook vers l'api Flixy (201).

Les heures des logs Radarr, nginx et api sont en UTC (Paris = UTC+1).

| Fichier | Contenu |
|---|---|
| `01-disque-vm-media-media.txt` | relevé sur vm-media : indexeur, recherches, historique Radarr, torrents, `ls -lR` |
| `01-disque-vm-media-app.txt` | relevé sur vm-app : webhooks reçus par nginx et par l'api |

Étape 01 : les films sont encore sur le disque de vm-media (`nas_stockage: false`),
le partage du NAS n'existait pas encore. L'étape 02 (`02-nas-*`) refait la même chaîne avec
Nosferatu (1922) en téléchargeant directement sur le NAS (`nas_stockage: true`).

Ce qui s'est passé, sans retouche :

- Cosmos Laundromat : premier import bloqué (`Unable to parse file`, nom de torrent sans
  année). Torrent renommé à la main dans qBittorrent, import fait tout de suite après.
  C'est ce qui a donné le script `renommer-torrent.sh`.
- Big Buck Bunny : renommage automatique OK, mais torrent bloqué à 99,9 % (dernier
  morceau partagé avec `_meta.sqlite` modifié par archive.org). Script corrigé pour ne
  garder qu'une vidéo, relancé à la main sur ce torrent, import OK.
- Night of the Living Dead : Radarr a d'abord pris la bande-annonce (40 Mo). Je l'ai
  mise en liste noire, ajouté le filtre « pas de trailer, 100 Mo minimum » dans la
  définition, relancé la recherche : le film (domaine public) a été pris et importé
  sans intervention.
- Les 3 webhooks `Download` ont reçu 201. L'ajout au catalogue dépend de la clé TMDB
  qui manque toujours (voir `docs/secours.md`).

Étape 02 (NAS) : aucun horodatage dans ces fichiers (voir les heures dans `docs/nas.md`
pour le contexte). Nosferatu : recherche Prowlarr, grab de l'item
`Nosferatu1922VHS` (Public Domain Mark), téléchargement par qBittorrent dans
`downloads/radarr` du NAS, import Radarr en hardlink dans `films/Nosferatu (1922)/`,
webhook 201 reçu par nginx et par l'api.
