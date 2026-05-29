#!/bin/bash
set -x

# Actualizar repositorios
apt-get update -y
apt-get upgrade -y

# Instalar Apache
apt-get install apache2 -y

# Instalar PHP y módulos requeridos por WordPress y MySQL
apt-get install php libapache2-mod-php php-mysql php-curl php-gd php-mbstring php-xml php-xmlrpc php-soap php-intl php-zip -y

# Copiar el archivo de configuración virtualhost personalizado
cp ../conf/000-default.conf /etc/apache2/sites-available/000-default.conf

# Habilitar módulo rewrite de Apache y reiniciar
a2enmod rewrite
systemctl restart apache2