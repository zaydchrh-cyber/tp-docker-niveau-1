# TP Docker — Niveau 2 · WordPress et MySQL

**Zayd Chrouh** · EPSI Toulouse · Ubuntu sous WSL 2

J’ai remplacé le conteneur WordPress du niveau 1 par un conteneur construit à partir de mon [Dockerfile](Dockerfile). J’ai conservé la base MySQL et les fichiers du site. L’article publié au niveau 1 est toujours accessible.

| Contrôle | Résultat observé | Capture |
| --- | --- | --- |
| Réseau initial | WordPress et MySQL sur `172.18.0.0/16` | [02](captures/02-inspection-reseau.png) |
| Construction | Image `tp-wordpress:niveau-2` créée | [05](captures/05-construction-image.png) |
| Configuration locale | Deux variables dans `.env`, valeurs masquées | [07](captures/07-creation-env.png) |
| État du nouveau conteneur | `healthy` | [10](captures/10-verification-healthcheck.png) |
| Redémarrage | `unless-stopped` | [11](captures/11-verification-restart-policy.png) |
| Mémoire | 81,32 MiB utilisés sur 512 MiB au moment du test | [12](captures/12-verification-memoire.png) |
| Site WordPress | Article du niveau 1 affiché | [13](captures/13-verification-finale-wordpress.png) |

## 1. Vérification du niveau 1

La commande suivante affiche les conteneurs et leurs ports. Au début du TP, `tp-wordpress` et `tp-mysql` sont actifs.

```bash
sudo docker ps -a
```

[Capture 01 — Conteneurs de départ](captures/01-verification-conteneurs.png)

J’ai inspecté le réseau Docker pour identifier les conteneurs connectés.

```bash
sudo docker network inspect tp-wordpress
```

Avant le remplacement de WordPress, `tp-wordpress` utilise `172.18.0.3/16` et `tp-mysql` utilise `172.18.0.2/16`. Pour joindre la base, WordPress utilise le nom `tp-mysql` sur le port 3306.

[Capture 02 — Inspection du réseau](captures/02-inspection-reseau.png)

## 2. Construction de l’image WordPress

J’ai créé le répertoire de travail dans Ubuntu, puis je suis entré dans ce répertoire.

```bash
mkdir -p ~/tp-docker/niveau-2
cd ~/tp-docker/niveau-2
```

**Erreur rencontrée.** En saisissant `tp.docker`, j’ai obtenu `No such file or directory`. Le dossier créé s’appelait `tp-docker`. J’ai corrigé le chemin en remplaçant le point par un tiret.

[Capture 03 — Création du dossier et correction du chemin](captures/03-creation-dossier-travail.png)

J’ai ouvert le Dockerfile dans Nano pour ajouter un contrôle de disponibilité à l’image officielle.

```bash
nano Dockerfile
```

```dockerfile
FROM wordpress:latest

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD curl -fsS http://localhost/wp-login.php -o /dev/null || exit 1
```

Toutes les 30 secondes, Docker vérifie la page de connexion depuis le conteneur. Chaque essai est limité à 5 secondes. Après trois échecs consécutifs, Docker marque le conteneur `unhealthy`.

[Capture 04 — Dockerfile et contrôle HTTP](captures/04-dockerfile-healthcheck.png)

J’ai construit l’image depuis ce dossier. Le point final désigne le répertoire courant.

```bash
sudo docker build -t tp-wordpress:niveau-2 .
```

Docker a signalé que l’ancien moteur de construction était obsolète. La construction a abouti et Docker a attribué le nom `tp-wordpress:niveau-2` à l’image.

[Capture 05 — Construction de l’image](captures/05-construction-image.png)

## 3. Gestion du mot de passe

J’ai ajouté `.env` aux règles d’exclusion de Git et du contexte de construction Docker.

```bash
printf '%s\n' '.env' | tee -a .gitignore .dockerignore
```

[Capture 06 — Exclusion du fichier local](captures/06-protection-env.png)

Le fichier [.env.example](.env.example) présente les deux variables avec des valeurs vides. Dans le terminal Ubuntu, j’ai saisi le mot de passe existant du compte MySQL `wpuser`. Le script crée le fichier local `.env` et affiche uniquement les noms des variables.

```bash
read -rsp 'Mot de passe MySQL : ' mdp
echo
if [ -n "$mdp" ]; then
  (umask 077; printf 'MYSQL_PASSWORD=%s\nWORDPRESS_DB_PASSWORD=%s\n' "$mdp" "$mdp" > .env)
  cut -d= -f1 .env
fi
unset mdp
```

Le compte `wpuser` existe déjà dans la base du niveau 1. WordPress utilise `WORDPRESS_DB_PASSWORD` pour s’y connecter.

[Capture 07 — Vérification des variables](captures/07-creation-env.png)

## 4. Remplacement du conteneur WordPress

J’ai arrêté le premier conteneur WordPress pour libérer le port 3000. MySQL continue de fonctionner.

```bash
sudo docker stop tp-wordpress
```

[Capture 08 — Arrêt du premier conteneur](captures/08-arret-wordpress.png)

J’ai lancé `tp-wordpress-n2` avec le réseau et le volume du niveau 1. Le fichier `.env` fournit les variables au démarrage. La limite mémoire est fixée à 512 MiB.

```bash
sudo docker run -d --name tp-wordpress-n2 \
  --network tp-wordpress \
  -p 127.0.0.1:3000:80 \
  -v tp-wordpress-data:/var/www/html \
  --env-file .env \
  -e WORDPRESS_DB_HOST=tp-mysql:3306 \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=wpuser \
  --restart unless-stopped \
  --memory=512m \
  tp-wordpress:niveau-2
```

[Capture 09 — Lancement de WordPress niveau 2](captures/09-lancement-wordpress-n2.png)

## 5. Contrôles et résultat final

### Disponibilité

Cette commande affiche le nom, l’image et l’état du nouveau conteneur. Le statut `healthy` confirme que le test HTTP a réussi.

```bash
sudo docker ps -a --filter name=tp-wordpress-n2 --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
```

[Capture 10 — État de santé](captures/10-verification-healthcheck.png)

### Redémarrage automatique

J’ai vérifié la politique configurée avec `docker inspect`. La valeur `unless-stopped` prévoit le redémarrage du conteneur après un arrêt inattendu et respecte un arrêt manuel. Le contrôle HTTP et la politique de redémarrage sont indépendants. Un statut `unhealthy` seul ne déclenche pas de redémarrage.

```bash
sudo docker inspect --format='{{.HostConfig.RestartPolicy.Name}}' tp-wordpress-n2
```

[Capture 11 — Politique de redémarrage](captures/11-verification-restart-policy.png)

### Mémoire

La commande affiche une mesure ponctuelle. La colonne `MEM USAGE / LIMIT` indique `81.32MiB / 512MiB`, soit 15,88 % de la limite.

```bash
sudo docker stats --no-stream tp-wordpress-n2
```

[Capture 12 — Limite mémoire](captures/12-verification-memoire.png)

### Article après le changement de conteneur

J’ai ouvert `http://localhost:3000/?p=6` dans mon navigateur. Le titre, le texte et l’auteur de l’article publié au niveau 1 sont toujours visibles. Le nouveau conteneur accède bien aux données du site.

![Capture 13 — Article après le changement de conteneur](captures/13-verification-finale-wordpress.png)
