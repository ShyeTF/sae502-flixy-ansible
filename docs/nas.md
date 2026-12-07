# Films sur le NAS (Synology « Nebulon »)

Demande du 07/12/2026 : les téléchargements et les films de la SAÉ ne restent plus sur
le disque de vm-media, ils vont dans un dossier dédié sur mon NAS. qBittorrent
télécharge dedans, Radarr importe depuis ce même partage (hardlink, pas de copie),
l'api Flixy lit les films au même endroit.

Rien d'autre sur le NAS n'est utilisé : ni les partages de la Flixy de prod
(debian-services), ni `video`, `downloads`, `homes`... Le partage de la SAÉ est
exporté en NFS vers les deux VM de la SAÉ **et c'est tout**.

## Création du partage dans DSM

Faite depuis l'API de DSM (même effet que l'interface), une seule fois, avec mon
compte administrateur. Le mot de passe n'est jamais écrit dans le dépôt.

1. **Dossier partagé** `sae502-flixy` sur le Volume 1 (description
   `SAE 5.02 - films libres (Radarr/qBittorrent)`, pas de corbeille, pas de
   chiffrement). Aucun autre partage n'a été touché.
2. **Autorisations NFS** du partage, deux règles seulement :

   | Hôte | Privilège | Mappage | Sécurité | Asynchrone | Ports non privilégiés | Sous-dossiers montés |
   |---|---|---|---|---|---|---|
   | `192.168.1.55` (vm-media) | Lecture/Écriture | Aucun mappage | sys | non | non | oui |
   | `192.168.1.54` (vm-app) | Lecture/Écriture | Aucun mappage | sys | non | non | oui |

   « Aucun mappage » : les conteneurs écrivent avec l'uid/gid 1000, comme avant, et
   Ansible (root) peut créer les sous-dossiers avec ce propriétaire.
3. Le service NFS du NAS était déjà actif. **NFSv4 est désactivé** sur le NAS
   (réglage global) : je ne l'ai pas changé, les VM montent donc en **NFSv3**
   (`nas_fstype: nfs`, `nfsvers=3`).

Contrôle depuis les deux VM : `/usr/sbin/showmount -e 192.168.1.110` liste
`/volume1/sae502-flixy 192.168.1.55,192.168.1.54` (l'autre export de la liste,
`big_data`, existait déjà et n'a rien à voir avec la SAÉ).

Chemin du partage vu par les VM : `192.168.1.110:/volume1/sae502-flixy`.

À la main dans DSM, ce serait : Panneau de configuration > Dossier partagé > Créer,
puis Modifier > Autorisations NFS > Créer (les deux lignes du tableau).

## Côté Ansible

Variables dans `inventory/group_vars/all/main.yml` :

```yaml
nas_stockage: true
nas_ip: 192.168.1.110
nas_export: /volume1/sae502-flixy
nas_fstype: nfs
nas_mount_opts: "nfsvers=3,_netdev,hard"
```

Avec `nas_stockage: true`, le rôle `nfs` :

- sur vm-media : retire l'ancien export (`/etc/exports.d/flixy.exports`), arrête le
  serveur NFS et la règle UFW 2049 ; au premier passage, recopie ce qu'il y avait
  déjà dans `/data/flixy` vers le NAS (`rsync -aH`, les hardlinks restent des
  hardlinks), puis monte le NAS sur `/data/flixy` ; crée `films`, `downloads/radarr`,
  `import`, `demo` (uid/gid 1000, 2775) ;
- sur vm-app : démonte l'ancien montage de vm-media et monte le NAS au même endroit ;
- relance les conteneurs qui montent `/data/flixy` (sinon ils gardent l'ancien
  système de fichiers).

Les chemins ne changent pas (`/data/flixy/films`, `/data/flixy/downloads/radarr`) :
rien à modifier dans Radarr, qBittorrent ni l'api. Rien n'est effacé sur le disque de
vm-media : l'ancien contenu est juste caché sous le montage.

Arborescence sur le NAS :

```
/volume1/sae502-flixy/
├── downloads/radarr/   <- qBittorrent (catégorie radarr)
├── films/              <- dossier racine de Radarr, lu par l'api
├── import/             <- démo de secours (dépôt manuel)
└── demo/               <- fichiers de la démo de secours
```

Retour en arrière : démonter `/data/flixy` sur les deux VM (`umount /data/flixy`),
passer `nas_stockage: false` puis relancer `deploy.yml` (vm-media réexporte son disque,
qui a gardé l'ancien contenu).

## Test réel (07/12/2026)

Passage à `nas_stockage: true` : 1er `deploy.yml` (migration : 4,7 Go de films et de
téléchargements recopiés par rsync, puis montage du NAS), 2e `deploy.yml` en
`changed=0` (`tests/preuves/demo-a/02-nas-deploy.txt`). Ensuite Nosferatu (1922) a été
cherché par Prowlarr, téléchargé par qBittorrent directement sur le NAS et importé par
Radarr depuis le même partage, puis le webhook a répondu 201 (`02-nas-*`).
