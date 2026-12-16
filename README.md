# TP Docker — Niveau 1 : WordPress et MySQL en CLI

**Zayd Chrouh**  
**Environnement** · Windows, Ubuntu sous WSL 2, Docker 29.1.3

## Objectif

Faire communiquer WordPress et MySQL sur un réseau Docker dédié. Publier un article, supprimer les deux conteneurs et vérifier que l’article est toujours accessible après leur recréation.

| Élément | Configuration |
| --- | --- |
| Réseau Docker | `tp-wordpress` |
| MySQL | `tp-mysql`, image `mysql:8.4`, base `wordpress`, compte `wpuser` |
| Volume MySQL | `tp-mysql-data`, monté sur `/var/lib/mysql` |
| WordPress | `tp-wordpress`, image `wordpress:latest` |
| Volume WordPress | `tp-wordpress-data`, monté sur `/var/www/html` |
| Accès au site | `http://localhost:3000`, redirigé vers le port 80 du conteneur |
| Connexion à MySQL | `tp-mysql:3306` via le réseau Docker |

## 1. Vérifier l’environnement

Dans PowerShell, la commande suivante affiche les distributions WSL et leur version. Ubuntu est démarré sous WSL 2.

```powershell
wsl --list --verbose
```

[01 — Vérification de WSL](01-verification-wsl.png)

Dans Ubuntu, `docker version` affiche la version du client, puis renvoie `permission denied` pour l’accès au moteur. Mon utilisateur Ubuntu n’avait pas les droits nécessaires pour accéder au socket Docker. Avec `sudo docker version`, Docker affiche les informations du client et du serveur.

```bash
docker version
sudo docker version
```

[02 — Accès refusé](02-docker-version.png) · [03 — Vérification avec sudo](03-docker-avec-sudo.png)

Lors de la vérification de WSL, j’ai aussi obtenu `command not found` en tapant `wsl` dans Ubuntu. J’ai relancé la commande depuis PowerShell.

## 2. Créer le réseau et préparer MySQL

La première commande crée le réseau dédié. La deuxième confirme que le réseau est présent.

```bash
sudo docker network create tp-wordpress
sudo docker network ls --filter name=tp-wordpress
```

[Création du réseau](04a-creation-reseau.webp) · [04 — Vérification du réseau](04-verification-reseau.png)

Le volume nommé conserve les données de MySQL quand le conteneur est supprimé.

```bash
sudo docker volume create tp-mysql-data
```

[Création du volume MySQL](04b-volume-mysql.webp)

La saisie masquée garde le mot de passe du compte `wpuser` dans le terminal Ubuntu pour les commandes suivantes.

```bash
read -rsp 'Choisis le mot de passe MySQL : ' TP_DB_PASSWORD && printf '\n'
```

[05 — Saisie du mot de passe](05-mot-de-passe-mysql.png)

La commande suivante lance MySQL en arrière-plan, configure la base `wordpress` et génère un mot de passe administrateur MySQL. Le compte `wpuser` sert à connecter l’application à sa base.

```bash
sudo docker run -d --name tp-mysql \
  --network tp-wordpress \
  -v tp-mysql-data:/var/lib/mysql \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wpuser \
  -e MYSQL_PASSWORD="$TP_DB_PASSWORD" \
  -e MYSQL_RANDOM_ROOT_PASSWORD=yes \
  mysql:8.4
```

Docker a téléchargé `mysql:8.4` au premier lancement, puis a affiché l’identifiant du conteneur.

[06 — Lancement de MySQL](06-lancement-mysql.png)

## 3. Lancer WordPress et vérifier les conteneurs

Le volume `tp-wordpress-data` conserve les fichiers du site.

```bash
sudo docker volume create tp-wordpress-data
```

[07 — Volume WordPress](07-volume-wordpress.png)

WordPress rejoint le même réseau et utilise `tp-mysql:3306` pour accéder à sa base. L’option `-p` permet d’ouvrir le site depuis Windows à l’adresse `http://localhost:3000`.

```bash
sudo docker run -d --name tp-wordpress \
  --network tp-wordpress \
  -p 127.0.0.1:3000:80 \
  -v tp-wordpress-data:/var/www/html \
  -e WORDPRESS_DB_HOST=tp-mysql:3306 \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=wpuser \
  -e WORDPRESS_DB_PASSWORD="${TP_DB_PASSWORD:?Mot de passe absent dans ce terminal}" \
  wordpress:latest
```

[08 — Lancement de WordPress](08-lancement-wordpress.png)

La commande suivante affiche l’état et les ports des conteneurs. Les deux sont `Up` et WordPress publie le port `3000`.

```bash
sudo docker ps -a --filter name=tp- --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
```

[09 — Vérification des conteneurs](09-verification-conteneurs.png)

## 4. Installer WordPress et publier un article

J’ai installé WordPress depuis le navigateur sur `http://localhost:3000` et créé le site **TP Docker - Zayd**. Ensuite, dans **Articles → Ajouter un article**, j’ai publié l’article **« Cet article sert à vérifier que les données restent après la recréation des conteneurs »**.

[10 — Installation de WordPress](10-installation-wordpress.png) · [11 — Tableau de bord](11-tableau-de-bord.png) · [12 — Article avant recréation](12-article-avant-recreation.png)

## 5. Arrêter, supprimer et recréer les conteneurs

La première commande arrête les conteneurs. La deuxième les supprime, ce qui permet de tester la récupération des données avec de nouveaux conteneurs.

```bash
sudo docker stop tp-wordpress tp-mysql
sudo docker rm tp-wordpress tp-mysql
```

[13 — Arrêt](13-arret-conteneurs.png) · [14 — Suppression](14-suppression-conteneurs.png)

J’ai recréé MySQL, puis WordPress, avec les commandes `docker run` des étapes 2 et 3, le même réseau et les mêmes volumes. À la recréation de MySQL, j’ai utilisé la même vérification de la variable `TP_DB_PASSWORD` que dans la commande de WordPress. Docker a attribué de nouveaux identifiants aux conteneurs.

[15 — Recréation de MySQL](15-recreation-mysql.png) · [16 — Recréation de WordPress](16-recreation-wordpress.png)

## 6. Résultat final

Après la recréation des conteneurs, j’ai rechargé la page de l’article à l’adresse `http://localhost:3000/?p=6`. Le titre et le contenu étaient toujours visibles. Les données de l’article ont été récupérées depuis le volume MySQL.

![17 — Article WordPress affiché après la recréation des conteneurs](17-article-apres-recreation.png)
