# Médias de démo

Pour la SAÉ je n'utilise que des contenus libres. Rien n'est stocké dans le dépôt
(les .mp4, .mkv et .zip sont dans le .gitignore).

| Titre | Auteur | Licence | Page officielle | Téléchargement |
|---|---|---|---|---|
| Big Buck Bunny (2008) | Blender Foundation | CC BY 3.0 | https://peach.blender.org/about/ | https://download.blender.org/demo/movies/BBB/ |
| Sintel (2010) | Blender Foundation | CC BY 3.0 | https://durian.blender.org/sharing/ | https://download.blender.org/demo/movies/ |
| test-pattern.mp4 | moi (généré avec ffmpeg) | aucune | - | - |

Licence : Creative Commons Attribution 3.0 Unported,
https://creativecommons.org/licenses/by/3.0/

## Attribution

Comme demandé par la licence et par les pages des films :

- Big Buck Bunny : (c) copyright 2008, Blender Foundation / www.bigbuckbunny.org
- Sintel : © copyright Blender Foundation | durian.blender.org

Licence : CC BY 3.0, https://creativecommons.org/licenses/by/3.0/.
Les films ne sont pas modifiés. Ils sont seulement réencodés en HLS pour la lecture.
Les crédits de fin restent dans la vidéo.

## Vidéo de test

Une vidéo courte générée, pour tester sans rien télécharger :

```bash
ffmpeg -f lavfi -i testsrc2=size=1280x720:rate=25 -f lavfi -i sine=frequency=440 \
  -t 60 -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest test-pattern.mp4
```

## Démo de secours

La démo import + webhook (si la recherche ou le téléchargement externe ne marche pas le
jour J) utilise ces mêmes fichiers. Procédure dans `docs/secours.md`.

Ces mentions de licence et d'attribution sont aussi rappelées sur la diapo de la démo.

## Indexeur Prowlarr : Internet Archive (SAE)

### 12/11/2026 : définition officielle écartée

Prowlarr 2.6.5 a une définition **Internet Archive** (`internetarchive`, type public,
archive.org publie ses films en torrent). Mais Prowlarr refusait de l'enregistrer
(`Http request timed out`). Depuis le conteneur prowlarr, la même requête sur
`https://archive.org/advancedsearch.php` répond en moins d'1 s avec curl, et ne répond
jamais (60 s) avec l'user-agent de Prowlarr.

### 07/12/2026 : définition perso qui marche

Retesté le 07/12 depuis vm-media : toujours pareil. En changeant seulement
l'user-agent, archive.org répond tout de suite (`curl/8`, `Radarr/6.4.4`,
`qBittorrent/5.2.4` : 200 en 0,5 s ; `Prowlarr/2.6.5` : rien au bout de 60 s). Le
blocage vise donc juste le mot « Prowlarr » dans l'user-agent.

Prowlarr accepte des définitions Cardigann perso dans
`<config>/Definitions/Custom/`. J'ai copié la définition officielle dans
`roles/media_stack/files/internetarchive-sae.yml` (posée par Ansible) avec ces
changements :

| Changement | Pourquoi |
|---|---|
| `User-Agent: Flixy-SAE502/1.0 (...)` dans `search.headers` | archive.org ne répond pas à l'user-agent de Prowlarr |
| filtre `licenseurl:(*creativecommons.org*)` | seulement les items qui déclarent une licence Creative Commons ou domaine public (CC0, Public Domain Mark) : aucun film commercial ne peut sortir |
| filtre `mediatype:(movies)`, `item_size` entre 100 Mo et 5 Go, pas de « trailer / sample / teaser » dans le titre | que des films entiers : le 07/12 Radarr a d'abord pris la bande-annonce de Night of the Living Dead (40 Mo, « HD 1080p » dans le titre), et pas de coffret DVD de 30 Go |
| titre = « Titre (année) » | Radarr a besoin de l'année pour reconnaître le film |
| année retirée des mots-clés | Radarr cherche « Sintel 2010 », l'année n'est pas dans les titres d'archive.org (il revérifie l'année lui-même) |

Le téléchargement du `.torrent` passe aussi par Prowlarr avec cet user-agent. Les
torrents d'archive.org ont des *webseeds* : qBittorrent télécharge en BitTorrent depuis
les serveurs d'archive.org (et les pairs s'il y en a).

Deux problèmes vus au premier vrai téléchargement, réglés par le script Radarr
`roles/media_stack/files/renommer-torrent.sh` (« Custom Script » lancé à chaque grab) :

1. le nom du torrent est l'identifiant archive.org (`cosmos-laundromat-first-cycle_202601`),
   sans année : à la fin du téléchargement Radarr bloquait l'import (`Unable to parse
   file`). Le script renomme le torrent dans qBittorrent en « Titre (année) » (nom
   affiché, les fichiers ne bougent pas), Radarr importe ensuite tout seul ;
2. archive.org modifie `_meta.xml` / `_meta.sqlite` après avoir créé le torrent : le
   dernier morceau ne passe plus la vérification et le torrent reste bloqué à 99,9 %
   (vu sur Big Buck Bunny). Le script ne garde qu'une vidéo, la plus grande qui ne
   partage aucun morceau avec ces fichiers. qBittorrent ajoute `.!qB` aux fichiers
   incomplets, donc Radarr ne les prend pas.

Profil qualité : les releases n'ont pas de qualité dans leur titre, Radarr les voit en
« Unknown ». Profil `Films libres` créé par Ansible : toutes les qualités, sans mise à
niveau (sinon Radarr relancerait des recherches pour trouver mieux).

### Licence déclarée vs licence réelle

Le filtre se base sur la licence déclarée par la personne qui a mis l'item en ligne.
Les films de la démo sont choisis pour que la licence soit vérifiable à la source :

| Film | Licence réelle | Source de la licence | Item archive.org téléchargé |
|---|---|---|---|
| Cosmos Laundromat (2015) | CC BY, Blender Foundation (film annoncé en CC BY 4.0, site du projet en CC BY 3.0) | https://gooseberry.blender.org/license/ | `cosmos-laundromat-first-cycle_202601` |
| Big Buck Bunny (2008) | CC BY 3.0, Blender Foundation | https://peach.blender.org/about/ | `big-buck-bunny-720p-h264_202403` |
| Sintel (2010) | CC BY 3.0, Blender Foundation | https://durian.blender.org/sharing/ | démo de secours (download.blender.org) |
| Nosferatu (1922) | domaine public (film de 1922, Domaine public mark sur l'item) | https://archive.org/details/Nosferatu1922VHS | `Nosferatu1922VHS` (téléchargé directement sur le NAS) |
| Night of the Living Dead (1968) | domaine public aux États-Unis : la mention de copyright a été oubliée sur le nouveau carton-titre à la sortie (loi de 1909) | https://blogs.loc.gov/copyright/2020/10/copyright-horror-stories/ | voir `tests/preuves/demo-a/` |

Attribution (CC BY), comme demandé sur https://gooseberry.blender.org/license/ :
« Cosmos Laundromat » (CC) Blender Foundation | gooseberry.blender.org,
https://creativecommons.org/licenses/by/4.0/. Les films ne sont pas modifiés.
