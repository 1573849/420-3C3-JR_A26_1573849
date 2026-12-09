#!/bin/bash

# Script à exécuter dans une machine WSL locale à moins d'instruction contraire

# GOOGLE CLOUD
# -------------------------------------------------------------------------------
# Installer la machine Linux locale
wsl --install

sudo apt-get update
sudo apt-get install ca-certificates gnupg curl

curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg

# Se connecter au projet
gcloud init
gcloud projects list		
gcloud config set project a26-3c3-19
gcloud auth application-default login 1573849@cstj.qc.ca --no-launch-browser

# Allouer un bloc d'adresses interne pour le réseau privé du projet et l'utiliser par défaut
gcloud services enable servicenetworking.googleapis.com
gcloud compute addresses create adresses-reseau-interne \
  --global \
  --purpose=VPC_PEERING \
  --prefix-length=16 \
  --network=default
gcloud services vpc-peerings connect \
  --service=servicenetworking.googleapis.com \
  --ranges=adresses-reseau-interne \
  --network=default


# VM PRINCIPALE
# -------------------------------------------------------------------------------
# Créer la VM principale avec le tag 'web-server'
gcloud compute instances create vm-main-1573849 \
--zone=northamerica-northeast1-a \
--machine-type=e2-medium \
--boot-disk-size=30GB \
--image-family=ubuntu-2404-lts-amd64 \
--image-project=ubuntu-os-cloud \
--provisioning-model=SPOT \
--instance-termination-action=STOP \
--tags=web-server

# Vérifier l'installation de la VM
gcloud compute instances list


# FIREWALL GCLOUD
# -------------------------------------------------------------------------------
# SSH
# Ouvrir le port 22 dans Google Cloud pour la connexion SSH
gcloud compute firewall-rules create allow-ssh \
--network=default \
--direction=INGRESS \
--action=ALLOW \
--rules=tcp:22

# Vérifier l'ajout de la règle ssh
gcloud compute firewall-rules describe allow-ssh

# HTTP
# Ouvrir le port 80 seulement pour la VM principale (web-server)
gcloud compute firewall-rules create allow-http \
--network=default \
--direction=INGRESS \
--action=ALLOW \
--rules=tcp:80 \
--target-tags=web-server

# Vérifier l'ajout de la règle http
gcloud compute firewall-rules describe allow-http

# Ouvrir le port 8080 seulement pour la VM principale (web-server)
gcloud compute firewall-rules create allow-http-wordpress \
--network=default \
--direction=INGRESS \
--action=ALLOW \
--rules=tcp:8080 \
--target-tags=web-server

# Vérifier l'ajout de la règle http-wordpress
gcloud compute firewall-rules describe allow-http-wordpress

# FTP
# Ouvrir les ports 20 et 21 pour la connexion FTP seulement pour le serveur web
gcloud compute firewall-rules create allow-ftp-20 \
--network=default \
--direction=INGRESS \
--action=ALLOW \
--rules=tcp:20 \
--target-tags=web-server

gcloud compute firewall-rules create allow-ftp-21 \
--network=default \
--direction=INGRESS \
--action=ALLOW \
--rules=tcp:21 \
--target-tags=web-server

# Vérifier l'ajout des règles FTP
gcloud compute firewall-rules describe allow-ftp-20
gcloud compute firewall-rules describe allow-ftp-21

# NFS
# Ouvrir le port 2049 pour la connexion NFS seulement pour le serveur NFS
gcloud compute firewall-rules create allow-nfs \
--network=default \
--direction=INGRESS \
--action=ALLOW \
--rules=tcp:2049 \
--source-ranges=0.0.0.0/0 \
--target-tags=nfs-server

# Vérifier l'ajout de la règle nfs
gcloud compute firewall-rules describe allow-nfs


# BASE DE DONNÉES
# -------------------------------------------------------------------------------
# Activer le service SQL dans le projet
gcloud services enable sqladmin.googleapis.com

# Créer la VM pour la base de données avec une adresse IP privée seulement
gcloud sql instances create db-wordpress-1573849 \
--region=northamerica-northeast1 \
--database-version=MYSQL_9_7 \
--edition=enterprise \
--tier=db-f1-micro \
--storage-size=10GB \
--storage-type=HDD \
--root-password='Travail123456789!' \
--network=projects/a26-3c3-19/global/networks/default \
--no-assign-ip

# Vérifier la création de la VM pour la base de données
gcloud sql instances list

# Démarrer la base de données
gcloud sql instances patch db-wordpress-1573849 --activation-policy=ALWAYS

# === Dans la VM principale ===
# Installer mysql-client pour la connexion à la DB
sudo apt update
sudo apt install mysql-client

# Se connecter à la base de données
mysql -h 10.61.0.9 --port 3306 -u root -p

# Créer la base de données pour Wordpress
CREATE DATABASE wordpress DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
SHOW DATABASES;

# Créer un utilisateur pour le serveur web qui aura accès à la base de données
# * Attention de bien utiliser l'adresse IP privée de la VM principale
CREATE USER 'wp_user'@'10.162.0.5' IDENTIFIED BY 'WpPassword123!';
GRANT ALL PRIVILEGES ON wordpress.* TO 'wp_user'@'10.162.0.5';
FLUSH PRIVILEGES;
SELECT User FROM mysql.user;
EXIT;


# VM SECONDAIRE
# -------------------------------------------------------------------------------
# Créer la VM secondaire avec une adresse IP privée seulement
gcloud compute instances create vm-secondary-1573849 \
--zone=northamerica-northeast1-a \
--machine-type=e2-micro \
--boot-disk-size=10GB \
--image-family=ubuntu-2404-lts-amd64 \
--image-project=ubuntu-os-cloud \
--provisioning-model=SPOT \
--instance-termination-action=STOP \
--tags=nfs-server

# Vérifier l'installation de la VM
gcloud compute instances list

# Créer le bucket Google Cloud pour faire des backups de la VM secondaire
gcloud storage buckets create gs://bucket-tp-1573849 \
--location=northamerica-northeast1 \
--default-storage-class=STANDARD \
--uniform-bucket-level-access

# Vérifier la création du bucket
gcloud storage buckets list

# Créer un compte de service pour que la VM secondaire puisse écrire dans le bucket
gcloud iam service-accounts create vm-backup-writer \
 --display-name="VM Backup Writer"

gcloud storage buckets add-iam-policy-binding gs://bucket-tp-1573849 \
 --member="serviceAccount:vm-backup-writer@a26-3c3-19.iam.gserviceaccount.com" \
 --role="roles/storage.objectViewer"

gcloud storage buckets add-iam-policy-binding gs://bucket-tp-1573849 \
 --member="serviceAccount:vm-backup-writer@a26-3c3-19.iam.gserviceaccount.com" \
 --role="roles/storage.objectCreator"

# Arrêter la VM secondaire avant de poursuivre
gcloud compute instances stop vm-secondary-1573849 --zone=northamerica-northeast1-a

# Assigner le compte de service à la VM secondaire
gcloud compute instances set-service-account vm-secondary-1573849  \
--zone=northamerica-northeast1-a \
--service-account="vm-backup-writer@a26-3c3-19.iam.gserviceaccount.com" \
--scopes=cloud-platform

# Redémarrer la VM
gcloud compute instances start vm-secondary-1573849 --zone=northamerica-northeast1-a

# --------------------------------------------------------------
# Cause des problèmes avec la sauvegarde vers Google Cloud
# --------------------------------------------------------------
# Faire l'installation dans la VM secondaire avant de poursuivre
# * Voir le script 'vm-secondary-1573849.sh'

# Supprimer l'adresse IP publique de la VM
#gcloud compute instances delete-access-config vm-secondary-1573849 \
#--zone=northamerica-northeast1-a \
#--access-config-name=external-nat

# Confirmer la modification
#gcloud compute instances list