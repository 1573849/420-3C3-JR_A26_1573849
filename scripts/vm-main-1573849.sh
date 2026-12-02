#!/bin/bash

# Démarrer la VM
glcoud compute instances start vm-main-1573849 --zone=northamerica-northeast1-a

# Se connecter à la VM en SSH
gcloud compute ssh vm-main-1573849 --zone=northamerica-northeast1-a

# Installer les services
sudo apt update
sudo apt install unzip
sudo apt install nginx
sudo apt install php-fpm
sudo apt install php-mysql
sudo apt install vsftpd

# Démarrer les services
sudo systemctl start nginx
sudo systemctl enable nginx

# Vérifier les installations
sudo systemctl status nginx
sudo systemctl status php*


# SITE WEB NGINX
# -------------------------------------------------------------------------------
# *** Dans WLS ***
# Transférer les fichiers de Windows vers le dossier home de la machine Linux (WSL)
code .

# Transférer les fichiers du site par défaut vers la VM
gcloud compute scp ~/site-web-default.zip vm-main-1573849:/tmp/

# *** Dans la VM ***
# Écraser les fichiers du site par défaut
cd /var/www/html
sudo unzip /tmp/site-web-default.zip
sudo rm /tmp/site-web-default.zip

# Ajouter id="active" au lien de navigation actif de chaque page
sudo nano /var/www/html/index.html

<< 'MODIFICATION'
<a href="index.html" id="active">Accueil</a>
<a href="pages/services.html">Services</a>
<a href="pages/contact.html">Contact</a>
MODIFICATION

sudo nano /var/www/html/pages/services.html

<< 'MODIFICATION'
<a href="index.html">Accueil</a>
<a href="pages/services.html" id="active">Services</a>
<a href="pages/contact.html">Contact</a>
MODIFICATION

sudo nano /var/www/html/pages/contact.html

<< 'MODIFICATION'
<a href="index.html">Accueil</a>
<a href="pages/services.html">Services</a>
<a href="pages/contact.html" id="active">Contact</a>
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

# Attribuer les droits à nginx
sudo chown -R www-data:www-data /var/www/wordpress
sudo chmod -R ug=rwX,o=rX /var/www/wordpress

# Créer le site Wordpress dans nginx avec son nom de domaine
cd /etc/nginx/sites-available
sudo cp default wordpress
sudo nano wordpress

<< 'CONTENU'
server {
        listen 8080 default_server;
        listen [::]:8080 default_server;

        root /var/www/wordpress;

        index index.html index.php index.htm index.nginx-debian.html;

        server_name tp-wordpress-1573849.duckdns.org;

        location / {
                try_files $uri $uri/ /index.php?$args;
        }


        location ~ \.php$ {
                include snippets/fastcgi-php.conf;

                fastcgi_pass unix:/run/php/php-fpm.sock;
        }
}
CONTENU

# Activer le site Wordpress
cd /etc/nginx/sites-enabled
sudo ln -s /etc/nginx/sites-available/wordpress wordpress

# Ajouter un reverse proxy pour le site Wordpress
sudo nano /etc/nginx/sites-available/wordpress-proxy

<< 'CONTENU'
server {
    listen 80;
    listen [::]:80;

    # Domaine résolu par votre le serveur DNS
    server_name tp-wordpress-1573849.duckdns.org;

    location / {
        # Transmet la requête vers l'application sur le port 8080
        proxy_pass http://127.0.0.1:8080;

        # Transmet les en-têtes HTTP d'origine (très important pour WordPress)
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
CONTENU

# Activer le reverse-proxy pour le site Wordpress
cd /etc/nginx/sites-enabled
sudo ln -s /etc/nginx/sites-available/wordpress-proxy wordpress-proxy

# Tester les fichiers ajoutés
sudo nginx -t

# Recharger nginx
sudo systemctl reload nginx

# Aller sur le site Wordpress pour finir l'installation
# -----------------------------------------------------
# Database name : wordpress
# Username : root
# Password : Travail123456789!
# Database Host : 10.61.0.9
# -----------------------------------------------------
# Le reste tel quel, s'inscrire avec un compte au choix


# FTP
# -------------------------------------------------------------------------------
# Créer un utilisateur FTP qui aura accès aux fichiers Wordpress
sudo useradd -s /bin/bash -d /var/www ftp-1573849
sudo passwd ftp-1573849
# Travail123456789!

# Créer un groupe pour l'accès aux fichier Wordpress
sudo groupadd -U www-data,ftp-1573849 wordpress

# Attribuer les droits au groupe pour les fichiers Wordpress
sudo chgrp -R wordpress /var/www/wordpress

# Modifier la configuration de vsftpd
sudo nano /etc/vsftpd.conf

<< 'CONTENU'
listen=NO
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
ssl_enable=NO
CONTENU

# Redémarrer le service vsftpd
sudo systemctl restart vsftpd

# *** Dans un terminal PowerShell ***
# Tenter de se connecter
ftp 34.47.56.217
# User: ftp-1573849
# Password: Travail123456789!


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
sudo nano /etc/fstab

<< 'AJOUT'
10.162.0.6:/srv/nfs/share /mnt/client nfs4 vers=4.1,sec=sys,_netdev,nofail,noauto,x-systemd.automount,x-systemd.idle-timeout=60,x-systemd.mount-timeout=15 0 0
AJOUT

# Redémarrer le service
sudo systemctl daemon-reload
sudo systemctl restart remote-fs.target

# Valider le fonctionnement du lien NFS
findmnt /var/www/html/pages
# Visiter : http://tp-default-1573849.duckdns.org/pages/nfs.html

# Ajouter un lien symbolique vers la nouvelle page
cd /var/www/html
sudo ln -s /var/www/html/pages/nfs.html nfs.html