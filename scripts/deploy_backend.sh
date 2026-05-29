#!/bin/bash
set -x

# Importar variables del archivo .env
source .env

# Configurar la contraseña de root temporal o usar sudo para comandos automáticos
# Crear Base de Datos, Usuario y asignar privilegios usando las variables de .env
mysql -u root <<EOF
DROP DATABASE IF EXISTS $DB_NAME;
CREATE DATABASE $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

DROP USER IF EXISTS '$DB_USER'@'$IP_MAQUINA_CLIENTE';
CREATE USER '$DB_USER'@'$IP_MAQUINA_CLIENTE' IDENTIFIED BY '$DB_PASS';
GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'$IP_MAQUINA_CLIENTE';

FLUSH PRIVILEGES;
EOF

echo "Base de datos y usuario creados con éxito."