# 420-3C3-JR_A26_1573849

## Installation
1. Ouvrir le script **gcp-install-1573849.sh**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer l'installation de la VM secondaire (avant de retirer son adresse IP publique)**
        * _Le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
2. Ouvrir le script **vm-main-1573849.sh**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à terminer la configuration du service FTP**
        * _Le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
3. Ouvrir le script **vm-secondary-1573849.sh**
    * Copier-coller les blocs de commandes un à un dans le terminal
    * Suivre les instructions **jusqu'à la fin du fichier**
        * _Le contenu à mettre dans les fichiers se trouve sous la commande qui ouvre l'éditeur de texte_
4. Terminer l'installation de la VM secondaire dans **gcp-install-1573849.sh**
    * Il ne reste qu'à **retirer son adresse IP publique**
5. Terminer l'installation de la VM principale dans **vm-main-1573849.sh**
    * Il ne reste qu'à faire la **partie NFS**

## Service

## Erreurs
### VM Principale
#### Impossible de connecter la base de données à Wordpress
**Problème** : Tenter de connecter la base de données lors de l'installation de Wordpress résulte en une erreur de connexion.
**Solutions** :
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


### VM Secondaire
#### Impossible d'installer le service nfs
**Problème** : Lors de l'installation du service nfs, une erreur de connexion est rencontrée<br>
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