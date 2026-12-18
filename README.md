# TP Docker — Niveau 3 · Docker Compose

**Zayd Chrouh** · Ubuntu sous WSL 2 · Docker Compose 2.40.3+ds1-0ubuntu1

J’ai regroupé WordPress, MySQL et phpMyAdmin dans un seul [fichier Compose](docker-compose.yml). Après la suppression et la recréation des trois conteneurs, j’ai retrouvé l’article publié au niveau 1 à la même adresse.

| Service | Image | Accès |
| --- | --- | --- |
| WordPress | `tp-wordpress:niveau-2` | [Site local](http://localhost:3000) |
| phpMyAdmin | `phpmyadmin:latest` | [Administration locale](http://localhost:8081) |
| MySQL | `mysql:8.4` | `mysql:3306` sur le réseau Docker, sans port publié sur l’hôte |

## 1. Préparer le passage à Compose

```bash
sudo docker compose version
mkdir -p ~/tp-docker/niveau-3
cd ~/tp-docker/niveau-3
```

J’ai vérifié la version de Compose, créé le dossier de travail puis ouvert ce dossier dans le terminal.

[01 · Version](captures/01-verification-docker-compose.png) · [02 · Dossier](captures/02-creation-dossier-travail.png)

```bash
sudo docker ps -a
sudo docker volume ls
sudo docker stop tp-wordpress-n2 tp-mysql
```

J’ai identifié les conteneurs et les volumes existants. J’ai arrêté les deux anciens services pour libérer le port 3000 et empêcher deux serveurs MySQL d’écrire dans le même volume.

[03 · Conteneurs](captures/03-verification-conteneurs.png) · [04 · Volumes](captures/04-verification-volumes.png) · [05 · Arrêt](captures/05-arret-anciens-conteneurs.png)

## 2. Réutiliser les données et les identifiants

```bash
cp ~/tp-docker/niveau-2/.env ~/tp-docker/niveau-3/.env
cut -d= -f1 .env
```

J’ai copié le fichier local du niveau 2. La deuxième commande affiche uniquement les noms des variables.

[06 · Variables sans leurs valeurs](captures/06-recuperation-env.png)

Pour reproduire le test depuis le dépôt, placer les fichiers du projet dans le dossier de travail. Si le fichier local du niveau 2 manque, copier [.env.example](.env.example) sous le nom `.env` et renseigner les deux variables avec le même mot de passe existant de `wpuser`. Garder `.env` sur la machine. Modifier ces variables ne change pas le mot de passe enregistré dans une base déjà initialisée.

Les volumes externes `tp-mysql-data` et `tp-wordpress-data` doivent déjà exister. Le premier contient la base dans `/var/lib/mysql` et le second les fichiers du site dans `/var/www/html`. Le test de persistance nécessite les données des niveaux précédents.

Si l’image locale du niveau 2 manque, la reconstruire avec le [Dockerfile](Dockerfile) fourni.

```bash
sudo docker build -t tp-wordpress:niveau-2 .
```

## 3. Décrire et lancer les services

J’ai relié les trois services au réseau `wp_network` de type `bridge`. WordPress et phpMyAdmin utilisent le nom du service `mysql` pour joindre la base. Seules les deux interfaces web sont publiées sur `127.0.0.1`.

WordPress conserve la limite mémoire de 512 Mio et le contrôle de santé du niveau 2. Les trois services utilisent `restart: unless-stopped`.

[07a · Services](captures/07a-docker-compose.png) · [07b · Volumes et réseau](captures/07b-docker-compose.png)

```bash
sudo docker compose config --services
sudo docker compose up -d
sudo docker compose ps
```

La première commande liste les services reconnus. La deuxième crée le réseau et démarre les conteneurs en arrière-plan. La troisième affiche leur état et les ports utilisés.

Les trois conteneurs sont démarrés. WordPress affiche `healthy`. Pour MySQL, `3306/tcp` et `33060/tcp` apparaissent sans redirection vers un port de la machine hôte.

[08 · Configuration](captures/08-verification-compose.png) · [09 · Démarrage](captures/09-docker-compose-up.png) · [10 · État et ports](captures/10-verification-services.png)

## 4. Vérifier la base avec phpMyAdmin

Sur [localhost:8081](http://localhost:8081), je me suis connecté avec `wpuser`. J’ai ouvert la base `wordpress` et retrouvé les tables du site, dont `wp_posts` pour les articles et `wp_comments` pour les commentaires.

[11 · Tables WordPress dans phpMyAdmin](captures/11-connexion-phpmyadmin.png)

## 5. Vérifier la persistance

```bash
sudo docker compose down
sudo docker compose up -d
```

La première commande supprime les trois conteneurs et le réseau du projet. Les volumes externes restent disponibles. La seconde commande recrée le réseau et les conteneurs en réutilisant ces volumes.

[12 · Suppression](captures/12-docker-compose-down.png) · [13 · Recréation](captures/13-relancement-compose.png)

J’ai rouvert [l’article nº 6](http://localhost:3000/?p=6). Le titre, le texte et la date du 16 décembre 2026 sont toujours visibles.

![14 · Article WordPress après la recréation des conteneurs](captures/14-verification-finale-wordpress.png)
