#!/bin/bash
set -x

# Importar variables
source .env

# Descargar e instalar el cliente de mysql por si queremos diagnosticar conexiones
apt-get install mysql-client -y

# Descargar la última versión de WordPress
wget https://wordpress.org/latest.tar.gz -P /tmp
tar -xzvf /tmp/latest.tar.gz -C /tmp

# Limpiar el directorio raíz de Apache y mover WordPress allí
rm -rf /var/www/html/*
cp -r /tmp/wordpress/* /var/www/html/

# Configurar wp-config.php usando el archivo de ejemplo
cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php

# Reemplazar los valores en wp-config.php con las variables de entorno
sed -i "s/database_name_here/$DB_NAME/" /var/www/html/wp-config.php
sed -i "s/username_here/$DB_USER/" /var/www/html/wp-config.php
sed -i "s/password_here/$DB_PASS/" /var/www/html/wp-config.php
sed -i "s/localhost/$IP_SERVIDOR_MYSQL/" /var/www/html/wp-config.php

# Asignar la propiedad de los archivos al usuario de Apache (www-data)
chown -out www-data:www-data /var/www/html/*
chmod -R 755 /var/www/html/

echo "WordPress desplegado en el frontend y apuntando al backend."