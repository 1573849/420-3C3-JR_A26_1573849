# 420-3C3-JR_A26_1573849

## Installation
1. Ouvrir le script **`gcp-install-1573849.sh`**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer l'installation de la VM secondaire (avant de retirer son adresse IP publique)**
        * _Le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
2. Ouvrir le script **`vm-main-1573849.sh`**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer la configuration du service FTP**
        * _Le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
3. Ouvrir le script **`vm-secondary-1573849.sh`**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à la fin du fichier**
        * _Le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
4. Terminer l'installation de la VM secondaire dans **`gcp-install-1573849.sh`**
    * Il ne reste qu'à **retirer son adresse IP publique**
5. Terminer l'installation de la VM principale dans **`vm-main-1573849.sh`**
    * Il ne reste qu'à faire la **partie NFS**

### Démarrage et connexion
* Démarrer les VMs dans la machine locale WSL
* Ouvrir une nouvelle fenêtre de terminal Ubuntu par VM pour se connecter

#### VM Principale
Démarrage :
```
gcloud compute instances start vm-main-1573849 --zone=northamerica-northeast1-a
```
Connexion :
```
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a
```

#### VM Secondaires
Démarrage :
```
gcloud compute instances start vm-secondary-1573849 --zone=northamerica-northeast1-a
```
Connexion :
```
gcloud compute ssh vm-secondary-1573849 --zone=northamerica-northeast1-a
```

#### Base de données
Démarrage :<br>
_* Le démarrage de la BD peut prendre un certain temps_
```
gcloud sql instances patch db-wordpress-1573849 --activation-policy=ALWAYS
```
Connexion :
```
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a
mysql -h 10.61.0.9 --port 3306 -u root -p
```

## Service
### VM Principale
* Serveur Web
* Site Web Nginx
    * Ajout de pages au site en NFS via la VM secondaire
* Site Web Wordpress
    * Accès aux fichier via une connexion FTP
    * Base de données privée sur une autre VM
* Connexion par SSH avec l'utilisateur `tech` via un certificat signé sur la machien locale

### VM Secondaire
* Lien en NFS avec le site Nginx de la VM principale pour y ajouter des pages

## Erreurs
### VM Principale
#### Impossible de connecter la base de données à Wordpress
**Problème** : Tenter de connecter la base de données lors de l'installation de Wordpress résulte en une erreur de connexion.<br>
**Solutions** :<br>
1. Dans la VM principale, vérifier que la base de données à bien été créée et que le nom entré dans le navigateur est le bon<br>
```
mysql -h ADRESSE_IP_DB --port 3306 -u root -p
SHOW DATABASES;
```
###### Exemple :
> mysql -h 10.61.0.9 --port 3306 -u root -p<br>

2. Dans la machine locale WSL Vérifier l'adresse IP de la VM principale
```
gcloud compute instances list
```
3. Revenir dans la VM principale, recréer le compte utilisateur utilisé pour accéder à la base de donnée et s'assurer de bien utiliser l'adresse IP de la VM principale
```
CREATE USER 'wp_user'@'ADRESSE_IP_VM_MAIN' IDENTIFIED BY 'MOT_DE_PASSE';
GRANT ALL PRIVILEGES ON wordpress.* TO 'wp_user'@'ADRESSE_IP_VM_MAIN';
FLUSH PRIVILEGES;
```
###### Exemple :
> CREATE USER 'wp_user'@'10.162.0.5' IDENTIFIED BY 'WpPassword123!';<br>
> GRANT ALL PRIVILEGES ON wordpress.* TO 'wp_user'@'10.162.0.5';<br>
> FLUSH PRIVILEGES;

#### Impossible de connecter en SSH
**Problème** : Tenter de connecter en SSH de la machine WSL locale à la VM principale échoue avec le message d'erreur : 
```
ssh -i ~/.ssh/id_tech tech@35.203.58.145
```
```
tech@35.203.58.145: Permission denied (publickey)
```
**Solution** : Vérifier que l'utilisateur actuel de la machine locale est bien le propriétaire des certificats créés. Sinon, le changer.<br>
_* Problème dû à la création des certificats faite avec sudo, soit l'utilisateur 'root', à la place de l'utilisateur actuel._
```
ls -la ~/.ssh
sudo chown m1573849 ~/.ssh/id_tech
sudo chown m1573849 ~/.ssh/id_tech.pub
sudo chown m1573849 ~/.ssh/id_tech-cert.pub
```

#### En cas de problème suite au modifications post-lynis
**Comment réinstaller le disque de la VM d'après le snapshot créé**
```
# Arrêter la VM
gcloud compute instances stop vm-main-1573849 --zone=northamerica-northeast1-a

# Détacher le disque de la VM
gcloud compute instances detach-disk vm-main-1573849 \
--zone=northamerica-northeast1-a \
--disk=vm-main-1573849

# Supprimer le disque
gcloud compute disks delete vm-main-1573849 --zone=northamerica-northeast1-a

# Recréer le disque à partir du snapshot
gcloud compute disks create vm-main-1573849  \
--zone=northamerica-northeast1-a \
--source-snapshot=snapshot-vm-main-pre-lynis \
--type=hyperdisk-balanced \
--size=30GB \
--provisioned-iops=3000 \
--provisioned-throughput=140

# Valider la modification
gcloud compute disks describe vm-main-1573849 --zone=northamerica-northeast1-a

# Attribuer le disque comme disque dur de boot
gcloud compute instances attach-disk vm-main-1573849  \
--zone=northamerica-northeast1-a \
--disk= vm-main-1573849  \
--boot

# Redémarrer la VM et s'y reconnecter
gcloud compute instances start vm-main-1573849 --zone=northamerica-northeast1-a
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a
```

### VM Secondaire
#### Impossible d'installer le service NFS
**Problème** : Lors de l'installation du service NFS, une erreur de connexion est rencontrée<br>
**Solution** : Remettre une adresse IP publique à la VM secondaire le temps de finir l'installation
```
gcloud compute instances add-access-config vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--access-config-name=external-nat
```
Une fois l'installation de la VM secondaire complétée, l'adresse IP publique peut être retirée :
```
gcloud compute instances delete-access-config vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--access-config-name=external-nat
```

#### Impossible de faire des backups
**Problème** : Les fichiers ne sont pas transférés vers le bucket Google Cloud, on tombe dans une boucle de chargement infinie<br>
**Solution** : La VM doit avoir une adresse IP publique pour communiquer avec le bucket, lui remettre une adresse IP publique : 
```
gcloud compute instances add-access-config vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--access-config-name=external-nat
```