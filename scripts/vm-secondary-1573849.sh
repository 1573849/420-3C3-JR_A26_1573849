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
# Créer le dossier de partage avec des fichiers de départ
sudo mkdir /tp-nfs-1573849
echo "<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Page test NFS</title>
</head>
<body>
    <h1>:)</h1>
</body>
</html>"
| sudo tee /tp-nfs-1573849/nfs.html

echo "<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Contact - Site 2</title>
    <link rel="stylesheet" href="../css/style.css">
</head>
<body>
    <header>
        <h1>Mon site Web</h1>
        <nav>
            <a href="../index.html">Accueil</a>
            <a href="services.html">Services</a>
            <a id="active" href="contact.html">Contact</a>
        </nav>
    </header>

    <main>
        <h2>Contact</h2>
        <p>Vous pouvez nous contacter par courriel :</p>
        <p><a href="mailto:info@example.com">info@example.com</a></p>

        <h3>Adresse</h3>
        <p>123, rue du Serveur<br>Montréal, Québec</p>
    </main>

    <footer>
        <p>&copy; 2026 - Site 2</p>
    </footer>
</body>
</html>"
| sudo tee /tp-nfs-1573849/contact.html

# Modifiers des droits du dossier de partage
sudo chown -R nobody:nogroup /tp-nfs-1573849
sudo chmod -R 755 /tp-nfs-1573849

# Inclure le dossier dans la configuration NFS
echo "/tp-nfs-1573849 *(rw,sync,no_subtree_check,insecure)" \
| sudo tee -a /etc/exports

# Recharger la configuration NFS et l'afficher
sudo exportfs -ra
sudo exportfs -v


# BACKUPS
# -------------------------------------------------------------------------------
# Créer un script de sauvegarde
echo "echo '=== Sauvegarde du ' \$(date +%Y-%m-%d) ' à ' \$(date +%Hh%M:%S) ===
echo
# Créer un dossier pour contenir les éléments à sauvegarder
sudo mkdir /tmp/backup
echo 'Dossier backup temporaire créé'
echo

# Copier les éléments à sauvegarder vers le dossier de sauvegarde
sudo rsync -a /tp-nfs-1573849/ /tmp/backup/

# Compresser les éléments à sauvegarder avec la date de la sauvegarde
sudo tar -czvf /tmp/backup_nfs_\$(date +%Y-%m-%d-%H-%M-%S).tar.gz -C /tmp /tmp/backup
echo 'Archive créée'
echo

# Envoyer la sauvegarde dans la bucket Google Cloud
sudo gcloud storage cp /tmp/backup_nfs_*.tar.gz gs://bucket-tp-1573849/

# Valider l'envoie de la sauvegarde
echo 'Fichier envoyé vers GCloud :'
gcloud storage ls --long gs://bucket-tp-1573849/ | tail -2 | head -1

# Supprimer les copies des fichiers sauvegardés
sudo rm -rf /tmp/backup/
sudo rm -rf /tmp/backup_nfs_*.tar.gz
echo
echo 'Fichiers temporaires supprimés'
echo 'Fin de la sauvegarde'
echo" \
| sudo tee /usr/local/sbin/backup-nfs.sh

# Rendre le script exécutable
sudo chmod +x /usr/local/sbin/backup-nfs.sh

# Exécuter le script de sauvegarde à chaque 6 heures
# * Sélectionner l'éditeur 'nano' (1)
sudo crontab -e

<< 'CONTENU'
0 0,6,12,18 * * * /usr/local/sbin/backup-nfs.sh >> /var/log/backup-nfs.log 2>&1
CONTENU

# Pour tester le script, utiliser la commande suivante :
<< 'COMMANDE'
sudo /usr/local/sbin/backup-nfs.sh | sudo tee -a /var/log/backup-nfs.log 2>&1
COMMANDE

# Valider l'ajout des tâches
sudo crontab -l

# Pour vérifier les logs des dernières sauvegardes, consulter :
# * Sera inexistant tant que la première sauvegarde n'a pas été faite
sudo tail -40 /var/log/backup-nfs.log

# Pour consulter toutes les sauvegardes : 
gcloud storage ls --long gs://bucket-tp-1573849/

# Pour supprimer une sauvegarde
<< 'COMMANDE'
gcloud storage rm gs://bucket-tp-1573849/NOM_BACKUP
COMMANDE