#!/bin/bash

# Démarrer la VM si elle ne l'est pas déjà
glcoud compute instances start vm-secondary-1573849 --zone=northamerica-northeast1-a

# Se connecter à la VM en SSH
gcloud compute ssh vm-secondary-1573849 --zone=northamerica-northeast1-a

# Installer les services
sudo apt update
sudo apt install -y nfs-kernel-server

# Activer les services
sudo systemctl enable nfs-kernel-server


# NFS
# -------------------------------------------------------------------------------
# Créer le dossier de partage avec un fichier de départ
sudo mkdir /tp-nfs-1573849
sudo nano /tp-nfs-1573849/nfs.html

<< 'CONTENU'
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Page test NFS</title>
</head>
<body>
    <h1>:)</h1>
</body>
</html>
CONTENU

# Modifiers des droits du dossier de partage
sudo chown -R nobody:nogroup /tp-nfs-1573849
sudo chmod -R 755 /tp-nfs-1573849

# Inclure le dossier dans la configuration NFS
sudo nano /etc/exports

<< 'AJOUT'
/tp-nfs-1573849 *(rw,sync,no_subtree_check,insecure)
AJOUT

# Recharger la configuration NFS et l'afficher
sudo exportfs -ra
sudo exportfs -v


# BACKUPS
# -------------------------------------------------------------------------------

# Créer un script de sauvegarde
sudo nano /usr/local/sbin/backup-nfs.sh

<< 'CONTENU'
# Créer un dossier pour contenir les éléments à sauvegarder
sudo mkdir /tmp/backup

# Copier les éléments à sauvegarder vers le dossier de sauvegarde
sudo rsync -a /tp-nfs-1573849/ /tmp/backup/

# Compresser les éléments à sauvegarder avec la date de la sauvegarde
sudo tar -czvf /tmp/backup_nfs_$(date +%Y-%m-%d-%H-%M-%S).tar.gz -C /tmp /tmp/backup

# Envoyer la sauvegarde dans la bucket Google Cloud
sudo gcloud storage cp /tmp/backup_nfs_*.tar.gz gs://bucket-tp-1573849/

# Valider l'envoie de la sauvegarde
gcloud storage ls --long gs://bucket-tp-1573849/

# Supprimer les copies des fichiers sauvegardés
sudo rm -rf /tmp/backup/
sudo rm -rf /tmp/backup_nfs_*.tar.gz
CONTENU

# Exécuter le script de sauvegarde à chaque 6 heures
# * Sélectionner l'éditeur 'nano' (1)
sudo crontab -e

<< 'CONTENU'
0 0,6,12,18 * * * /usr/local/sbin/backup-nfs.sh >> /var/log/backup-nfs.log 2>&1
CONTENU

# Valider l'ajout des tâches
sudo crontab -l

# Pour vérifier les logs de la sauvegarde, consulter :
# * Sera inexistant tant que la première sauvegarde n'a pas été faite
sudo tail -20 /var/log/backup-nfs.log