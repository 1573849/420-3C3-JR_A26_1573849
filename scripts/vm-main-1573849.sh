#!/bin/bash

# Démarrer la VM si elle ne l'est pas déjà
glcoud compute instances start vm-main-1573849 --zone=northamerica-northeast1-a

# Se connecter à la VM en SSH
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a

# Installer les services
sudo apt update
sudo apt install -y unzip
sudo apt install -y nginx
sudo apt install -y php-fpm
sudo apt install -y php-mysql
sudo apt install -y vsftpd
sudo apt install -y certbot python3-certbot-nginx 

# Démarrer les services
sudo systemctl start nginx
sudo systemctl enable nginx

# Vérifier les installations
sudo systemctl status nginx
sudo systemctl status php*


# SITE PAR DÉFAUT NGINX
# -------------------------------------------------------------------------------
# === Dans WLS ===
# Transférer les fichiers de Windows vers le dossier home de la machine Linux (WSL)
code .

# Transférer les fichiers du site par défaut vers la VM
gcloud compute scp ~/site-web-default.zip vm-main-1573849:/tmp/

# === Dans la VM ===
# Écraser les fichiers du site par défaut
cd /var/www/html
sudo unzip /tmp/site-web-default.zip
sudo rm /tmp/site-web-default.zip

# Ajouter id="active" au lien de navigation actif de la page d'accueil
sudo nano /var/www/html/index.html

<< 'MODIFICATION'
<a href="index.html" id="active">Accueil</a>
MODIFICATION

# Ajouter du contenu à style.css
sudo nano /var/www/html/css/style.css

<< 'MODIFICATION'
body {
    font-family: Arial, sans-serif;
    max-width: 900px;
    margin: 0 auto;
    padding: 20px;
    line-height: 1.6;
    background-color: #1F1F1F;
    color: white;
}
MODIFICATION

<< 'AJOUT'
a,
a:visited {
    text-decoration: none;
    color: cornflowerblue;
    font-weight: bold;
}

a:active,
nav #active {
    color: cadetblue;
}

nav #active {
    text-decoration: underline;
}
AJOUT

# Modifier le nom du serveur du site nginx
sudo nano /etc/nginx/sites-available/default

<< 'MODIFICATION'
        server_name tp-default-1573849.duckdns.org;
MODIFICATION


# SITE WORDPRESS
# -------------------------------------------------------------------------------
# Obtenir les fichiers Wordpress
cd /tmp 
wget https://wordpress.org/latest.tar.gz
tar -xvf latest.tar.gz
ls -la /tmp/wordpress

sudo mv /tmp/wordpress/ /var/www/wordpress/
ls -la /var/www/
ls -la /var/www/wordpress

# Créer un groupe pour l'accès aux fichier Wordpress
sudo groupadd -U www-data wordpress

# Attribuer les droits sur les fichiers et dossiers
sudo chown -R www-data:wordpress /var/www/wordpress
sudo chmod -R u=rwX,g=rwXs,o=rX /var/www/wordpress
sudo find /var/www/wordpress -type f -exec chmod g-s {} \;

# Créer le site Wordpress dans nginx avec son nom de domaine
echo "server {
        root /var/www/wordpress;

        index index.html index.php index.htm index.nginx-debian.html;

        server_name tp-wordpress-1573849.duckdns.org;

        location / {
                try_files \$uri \$uri/ /index.php?\$args;
        }

        location ~ \.php$ {
                include snippets/fastcgi-php.conf;

                fastcgi_pass unix:/run/php/php-fpm.sock;
        }
}" \
| sudo tee /etc/nginx/sites-available/wordpress

# Activer le site Wordpress
sudo ln -s /etc/nginx/sites-available/wordpress /etc/nginx/sites-enabled/wordpress

# Tester les fichiers ajoutés
sudo nginx -t

# Recharger nginx
sudo systemctl reload nginx

# Demander une signature de certificat via certbot
sudo certbot --nginx -d tp-wordpress-1573849.duckdns.org
#   Email : 1573849@cstj.qc.ca
#   Accepter le contrat d'utilisation
#   Refuser les courriels facultatifs

# Ajouter un reverse proxy pour rediriger les requêtes HTTP du site Wordpress vers la version HTTPS
echo "server {
    listen 80;
    listen [::]:80;

    server_name tp-wordpress-1573849.duckdns.org;

    location / {
        return 301 https://\$host\$request_uri;
    }
}" \
| sudo tee /etc/nginx/sites-available/wordpress-proxy

# Activer le reverse-proxy pour le site Wordpress
sudo ln -s /etc/nginx/sites-available/wordpress-proxy /etc/nginx/sites-enabled/wordpress-proxy

# Tester les fichiers ajoutés
sudo nginx -t

# Recharger nginx
sudo systemctl reload nginx

# * Pour renouveler le certificat manuellement si nécessaire : 
<< 'COMMANDE'
sudo certbot renew
COMMANDE

# Aller sur le site Wordpress pour finir l'installation
# -----------------------------------------------------
# Database name : wordpress
# Username : root
# Password : Travail123456789!
# Database Host : 10.61.0.9
# -----------------------------------------------------
# Le reste tel quel, s'inscrire avec un compte au choix

# Modifier l'adresse par défaut utilisée par le site Wordpress (enlèvera le numéro du port dans l'URL)
sudo nano /var/www/wordpress/wp-config.php

<< 'MODIFICATIONS'
define( 'WP_SITEURL', 'https://tp-wordpress-1573849.duckdns.org' );
define( 'WP_HOME', 'https://tp-wordpress-1573849.duckdns.org' );
MODIFICATIONS


# FTP
# -------------------------------------------------------------------------------
# Créer un utilisateur FTP qui aura accès aux fichiers Wordpress
sudo useradd -s /bin/bash -d /var/www ftp-1573849
sudo passwd ftp-1573849
# Travail123456789!

# Ajouter l'utilisateur au groupe wordpress pour l'accès aux fichiers
sudo usermod -aG wordpress ftp-1573849 

# Attribuer les droits au groupe pour les fichiers Wordpress
sudo chgrp -R wordpress /var/www/wordpress

# Modifier la configuration de vsftpd
echo "listen=NO
listen_ipv6=YES
anonymous_enable=NO
local_enable=YES
write_enable=YES
local_umask=002
dirmessage_enable=YES
use_localtime=YES
xferlog_enable=YES
connect_from_port_20=YES
chroot_local_user=YES
secure_chroot_dir=/var/run/vsftpd/empty
pam_service_name=vsftpd
rsa_cert_file=/etc/ssl/certs/ssl-cert-snakeoil.pem
rsa_private_key_file=/etc/ssl/private/ssl-cert-snakeoil.key
ssl_enable=NO" \
| sudo tee /etc/vsftpd.conf

# Redémarrer le service vsftpd
sudo systemctl restart vsftpd

# === Dans un terminal PowerShell ===
# Tenter de se connecter
<< 'COMMANDE'
ftp IP_PUBLIQUE
COMMANDE
# Exemple : ftp 35.203.58.145
# User: ftp-1573849
# Password: Travail123456789!


# SSH
# -------------------------------------------------------------------------------
# * Attention : Cette section se fait conjointement entre la machine locale et la VM principale

# === Dans la VM principale ===
# Générer un certificat autoritaire sur le serveur
sudo ssh-keygen -t ed25519 -f /etc/ssh/ssh_validation_ca

# Valider la création du certificat
ls -la /etc/ssh

# Configurer le certification comme certificat de signature du serveur
echo "TrustedUserCAKeys /etc/ssh/ssh_validation_ca.pub" \
| sudo tee -a /etc/ssh/sshd_config

# Valider la modification et recharger le service
sudo sshd -t
sudo systemctl reload ssh.service

# Créer l'utilisateur tech qui se connectera avec un certificat
sudo useradd -m -s /bin/bash tech
sudo usermod -p '*' tech

# === Dans la machine WLS locale ===
# Générer un clé SSH pour l'utilisateur 'tech'
# * IMPORTANT : Ne pas utiliser 'sudo'
ssh-keygen -t ed25519 -f ~/.ssh/id_tech
# Laisser le champs de mot de passe vide

# Valider la création des clés privées et publiques
ls -la ~/.ssh/

# Voir le certificat publique généré de la machine locale et copier le contenur du fichier
cat ~/.ssh/id_tech.pub

# === Dans la VM principale ===
# Coller le contenu du certificat publique dans un nouveau fichier
sudo nano /tmp/id_tech.pub

<<'EXEMPLE'
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJDEQ2a4D9sbcibw1E5bAK9KUiHQDkYon5yTtzCWIja7 root@D139-12-08300
EXEMPLE

# Valider la création du fichier
sudo cat /tmp/id_tech.pub

# Signer le certificat avec l'autorité définie plus tôt
# * Il sera valide pour deux semaines
sudo ssh-keygen -s /etc/ssh/ssh_validation_ca \
-I tech-001 \
-n tech \
-V +14d \
/tmp/id_tech.pub

# Voir le contenu du certificat signé et le copier
sudo cat /tmp/id_tech-cert.pub

# === Dans la machine WLS locale ===
# Coller le certificat signé dans la machine locale
# * IMPORTANT : Ne pas utiliser 'sudo'
nano ~/.ssh/id_tech-cert.pub

<<'EXEMPLE'
ssh-ed25519-cert-v01@openssh.com 
AAAAIHNzaC1lZDI1NTE5LWNlcnQtdjAxQG9wZW5zc2guY29tAAAAIHLxAUL5oR5E5uxDYHRiGF8A2imWZZTvW4LUktI1jNyvAAAAIJDEQ2a4D9sbcibw1E5bAK9KUiHQDkYon5yTtzCWIja7
AAAAAAAAAAAAAAABAAAACHRlY2gtMDAxAAAACAAAAAR0ZWNoAAAAAGsZtogAAAAAaxsIbwAAAAAAAACCAAAAFXBlcm1pdC1YMTEtZm9yd2FyZGluZwAAAAAAAAAXcGVybWl0LWFnZW50LWZvcndhcmRpbmc
AAAAAAAAAFnBlcm1pdC1wb3J0LWZvcndhcmRpbmcAAAAAAAAACnBlcm1pdC1wdHkAAAAAAAAADnBlcm1pdC11c2VyLXJj
AAAAAAAAAAAAAAAzAAAAC3NzaC1lZDI1NTE5AAAAIB6ABd1uuxqslaYIrFqzVRPS+K0LaCfKIYOGfRflou1SAAAAUwAAAAtzc2gtZWQyNTUxOQ
AAAEB0zZtaU0Tf9nwBsaiVA7j5CZiFoeijn2TOzcm2mcpt0H8rkKGvU9Xw+Tr19ITUrrXysWubMFuWWf+qJTTRluQA root@D139-12-08300
EXEMPLE

# Valider la création du fichier
cat ~/.ssh/id_tech-cert.pub

# Configurer les droits d'accès sur des certificats
chmod 600 ~/.ssh/id_tech
chmod 644 ~/.ssh/id_tech-cert.pub

# Se connecter à la VM principale en SSH
ssh -i ~/.ssh/id_tech tech@35.203.58.145

# NFS
# -------------------------------------------------------------------------------
# !!! IMPORTANT !!!
# --------------------------------------------------------------
# Finir l'installation dans la VM secondaire avant de poursuivre

# Installer le client NFS
sudo apt update
sudo apt install -y nfs-common

# Connecter le partage
sudo mount -t nfs4 -o  vers=4.1 10.162.0.6:/tp-nfs-1573849 /var/www/html/pages

# Connecter le partage au démarrage du serveur
echo "10.162.0.6:/tp-nfs-1573849 /var/www/html/pages nfs4 vers=4.1,sec=sys,_netdev,nofail,noauto,x-systemd.automount,x-systemd.idle-timeout=60,x-systemd.mount-timeout=15 0 0" \
| sudo tee -a /etc/fstab

# Redémarrer le service
sudo systemctl daemon-reload
sudo systemctl restart remote-fs.target

# Valider le fonctionnement du lien NFS
findmnt /var/www/html/pages
# Visiter : http://tp-default-1573849.duckdns.org/pages/nfs.html

# Ajouter un lien symbolique vers la nouvelle page
cd /var/www/html
sudo ln -s /var/www/html/pages/nfs.html nfs.html


# SÉCURITÉ
# -------------------------------------------------------------------------------
# Installer Lynis
sudo apt update
sudo apt install -y lynis

# Vérifier l'installation
lynis --version

# Faire une évaluation du système
sudo lynis audit system

# Consulter les avertissements et suggestions de Lynis
sudo grep -E "^warning|^suggestion" /var/log/lynis-report.dat

# --------------------------------------------------------------
# !!! IMPORTANT !!!
# --------------------------------------------------------------
# === Dans la machine WSL locale ===
# Faire un snapshot de la VM avant de poursuivre
gcloud compute disks snapshot vm-main-1573849 \
--zone=northamerica-northeast1-a \
--snapshot-names=snapshot-vm-main-pre-lynis

# Valider l'ajout du snapshot
gcloud compute snapshots list

# === Dans la VM principale ===
# Mettre à jours les packages
sudo apt update && sudo apt upgrade -y

# Installer fail2ban
sudo apt install -y fail2ban
sudo systemctl restart fail2ban

# Modifier la configuration SSH pour la rendre plus sécuritaire
sudo nano /etc/ssh/sshd_config

<< 'MODIFICATIONS'
X11Forwarding no
MODIFICATIONS

<< 'AJOUT'
AllowTcpForwarding no
AllowAgentForwarding no
LogLevel VERBOSE
MaxAuthTries 3
MaxSessions 2
ClientAliveCountMax 2
TCPKeepAlive no
AJOUT

# Redémarrer le service ssh
sudo systemctl restart ssh

# * Pour consulter les détails d'une suggestion :
<< 'COMMANDE'
sudo lynis show details <#SUGGESTION>
COMMANDE

# DEB-0811
# Installer apt-listchanges pour voir les changements fait lors de la mise à jour d'un package
sudo apt install apt-listchanges

# AUTH-9328
# Modifier le umask par défaut de création des fichiers
sudo nano /etc/login.defs
<< 'MODIFICATION'
UMASK           027
MODIFICATION

# BANN-7126 & BANN-7130
# Ajouter un avertissement aux utilisateurs non-autorisés
echo "NOTICE: Authorized access only.

This system is monitored for security and operational purposes. Activity may
be logged and reviewed, and privacy is limited where permitted by law.
Disconnect immediately if you are not authorized to access this system.

Trespassers will be thrown in the nearest river :)" \
| sudo tee -a /etc/issue

echo "NOTICE: Authorized access only.

This system is monitored for security and operational purposes. Activity may
be logged and reviewed, and privacy is limited where permitted by law.
Disconnect immediately if you are not authorized to access this system.

Trespassers will be thrown in the nearest river :)" \
| sudo tee -a /etc/issue.net

# Refaire une évaluation du système pour valider les corrections
sudo lynis audit system
sudo grep -E "^warning|^suggestion" /var/log/lynis-report.dat