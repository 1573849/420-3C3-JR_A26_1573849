#!/bin/bash

# Démarrer la VM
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