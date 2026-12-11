# 420-3C3-JR_A26_1573849 : TP Synthèse

## Installation
1. Ouvrir le script **`gcp-install-1573849.sh`**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer l'installation**
2. Ouvrir le script **`vm-main-1573849.sh`**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer la configuration du service SSH**
        * _Lorsque nécessaire, le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
3. Ouvrir le script **`vm-secondary-1573849.sh`**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer l'installation de la VM secondaire**
        * _Lorsque nécessaire, le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
5. Terminer l'installation de la VM principale dans **`vm-main-1573849.sh`**
    * Il ne reste qu'à faire les parties **NFS** et **sécurité**

### Démarrage et connexion
1. Démarrer les VMs dans la machine locale WSL
2. Ouvrir une nouvelle fenêtre de terminal Ubuntu par VM pour se connecter

#### VM Principale
**Démarrage :**
```
gcloud compute instances start vm-main-1573849 --zone=northamerica-northeast1-a
```
**Connexion :**
```
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a
```

#### VM Secondaires
**Démarrage :**
```
gcloud compute instances start vm-secondary-1573849 --zone=northamerica-northeast1-a
```
**Connexion :**
```
gcloud compute ssh vm-secondary-1573849 --zone=northamerica-northeast1-a
```

#### Base de données
**Démarrage :**
```
gcloud sql instances patch db-wordpress-1573849 --activation-policy=ALWAYS
```
_* Le démarrage de la BD peut prendre un certain temps_<br><br>
**Connexion :**
```
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a
mysql -h 10.61.0.9 --port 3306 -u root -p
```
***
## Services
### VM Principale
* Serveur Web
* Site Web Nginx HTTP
    * Accessible par l'adresse IP
      > http://35.203.58.145:80
    * Accessible par DNS
      > http://tp-default-1573849.duckdns.org
    * Ajout de pages au site en NFS via la VM secondaire
* Site Web Wordpress HTTPS
    * Accessible par DNS seulement
      > https://tp-wordpress-1573849.duckdns.org
    * Accès aux fichier via une connexion FTP
    * Base de données privée sur une VM séparée et privée
* Connexion par SSH avec l'utilisateur `tech` via un certificat signé sur la machine locale

### VM Secondaire
* Lien en NFS avec le site Nginx de la VM principale pour la gestion des pages du site
* Sauvegarde des pages faite une fois aux 6 heures

### Script d'arrêt
Permet de stopper l'exécution de tous les services.
***
## Erreurs
### VM Principale
#### Impossible de connecter la base de données à Wordpress
**Problème** : Tenter de se connecter à la base de données lors de l'installation de Wordpress résulte en une erreur de connexion.<br>
**Solutions** :<br>
1. Dans la VM principale, vérifier que la base de données à bien été créée et que le nom entré dans le navigateur est le bon
```
mysql -h ADRESSE_IP_DB --port 3306 -u root -p
SHOW DATABASES;
```
###### Exemple :
> mysql -h 10.61.0.9 --port 3306 -u root -p<br>

<br>2. Dans la machine locale WSL, vérifier l'adresse IP privée de la VM principale
```
gcloud compute instances list
```
3. Revenir dans la VM principale, recréer le compte utilisateur utilisé pour accéder à la base de donnée et s'assurer de bien utiliser l'adresse IP de la VM principale
```
CREATE USER 'wp_user'@'ADRESSE_IP_PRIVEE_VM_MAIN' IDENTIFIED BY 'MOT_DE_PASSE';
GRANT ALL PRIVILEGES ON wordpress.* TO 'wp_user'@'ADRESSE_IP_PRIVEE_VM_MAIN';
FLUSH PRIVILEGES;
```
###### Exemple :
> CREATE USER 'wp_user'@'10.162.0.5' IDENTIFIED BY 'WpPassword123!';<br>
> GRANT ALL PRIVILEGES ON wordpress.* TO 'wp_user'@'10.162.0.5';<br>
> FLUSH PRIVILEGES;


#### Impossible de se connecter en FTP (writeable root)
**Problème** : Tenter de se connecter en FTP via `ftp IP_PUBLIQUE` retourne l'erreur suivante : 
```
500 OOPS: vsftpd: refusing to run with writable root inside chroot()
500 OOPS: priv_sock_get_cmd
```
**Solution** : Déplacer le dossier 'home' de l'utilisateur FTP dans un dossier auquel il n'a pas des droits d'écriture, soit le dossier précédent dans la hiérarchie
```
sudo usermod -d /var/www ftp-1573849
```

#### Impossible de connecter en SSH
**Problème** : Tenter de se connecter en SSH de la machine WSL locale à la VM principale avec `ssh -i ~/.ssh/id_tech tech@35.203.58.145` retourne le message d'erreur :
```
tech@35.203.58.145: Permission denied (publickey)
```
**Solution** : Vérifier que l'utilisateur actuel de la machine locale est bien le propriétaire des certificats créés. Sinon, le changer.<br>
_* Problème dû à la création des certificats faite avec sudo, soit l'utilisateur 'root', à la place de l'utilisateur actuel._<br>
```
ls -la ~/.ssh
sudo chown NOM_USER ~/.ssh/id_tech
sudo chown NOM_USER ~/.ssh/id_tech.pub
sudo chown NOM_USER ~/.ssh/id_tech-cert.pub
```
###### Exemple : 
```
ls -la ~/.ssh
sudo chown m1573849 ~/.ssh/id_tech
sudo chown m1573849 ~/.ssh/id_tech.pub
sudo chown m1573849 ~/.ssh/id_tech-cert.pub
```

#### En cas de problème suite au modifications post-lynis
##### Comment réinstaller le disque de la VM d'après le snapshot créé
###### Arrêter la VM
```
gcloud compute instances stop vm-main-1573849 --zone=northamerica-northeast1-a
```
###### Détacher le disque de la VM
```
gcloud compute instances detach-disk vm-main-1573849 \
--zone=northamerica-northeast1-a \
--disk=vm-main-1573849
```
###### Supprimer le disque
```
gcloud compute disks delete vm-main-1573849 --zone=northamerica-northeast1-a
```
###### Recréer le disque à partir du snapshot
```
gcloud compute disks create vm-main-1573849  \
--zone=northamerica-northeast1-a \
--source-snapshot=snapshot-vm-main-pre-lynis \
--type=hyperdisk-balanced \
--size=30GB \
--provisioned-iops=3000 \
--provisioned-throughput=140
```
###### Valider la modification
```
gcloud compute disks describe vm-main-1573849 --zone=northamerica-northeast1-a
```
###### Attribuer le disque comme disque dur de boot
```
gcloud compute instances attach-disk vm-main-1573849  \
--zone=northamerica-northeast1-a \
--disk= vm-main-1573849  \
--boot
```
###### Redémarrer la VM et s'y reconnecter
```
gcloud compute instances start vm-main-1573849 --zone=northamerica-northeast1-a
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a
```

### VM Secondaire
#### Impossible d'installer le service NFS
**Problème** : Lors de l'installation du service NFS, une erreur de connexion est rencontrée<br>
**Solution** : S'assurer que la VM secondaire possède une adresse IP publique pour finir l'installation
```
gcloud compute instances add-access-config vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--access-config-name=external-nat
```
Il est possible de retirer l'adresse IP publique de la VM secondaire. Elle restera cependant nécessaire pour faire des backups.
<strike>
```
gcloud compute instances delete-access-config vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--access-config-name=external-nat
```
</strike>

#### Chargement infini lors de la création d'un backup
**Problème** : Les fichiers ne sont pas transférés vers le bucket Google Cloud, on tombe dans une boucle de chargement infinie<br>
**Solution** : La VM doit avoir une adresse IP publique pour communiquer avec le bucket, lui remettre une adresse IP publique : 
```
gcloud compute instances add-access-config vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--access-config-name=external-nat
```

#### Impossible d'exécuter le script de sauvegarde manuellement
**Problème** : Tenter de lancer le script de sauvegarde manuellement avec `sudo /usr/local/sbin/backup-nfs.sh >> /var/log/backup-nfs.log 2>&1` retourne une erreur :
```
-bash: /var/log/backup-nfs.log: Permission denied
```
**Solution** : Utiliser un pipe à la place pour utiliser les commandes avec les permissions de root<br>
```
sudo /usr/local/sbin/backup-nfs.sh | sudo tee -a /var/log/backup-nfs.log 2>&1
```