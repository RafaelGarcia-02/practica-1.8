#!/bin/bash
set -x

# Importar variables
source .env

# Instalar Certbot y el plugin de Apache
apt-get install certbot python3-certbot-apache -y

# Solicitar el certificado de forma no interactiva aceptando términos
certbot --apache -m $LETSENCRYPT_EMAIL --agree-tos --no-eff-email -d $LETSENCRYPT_DOMAIN --non-interactive

# Reiniciar Apache para asegurar la persistencia
systemctl restart apache2