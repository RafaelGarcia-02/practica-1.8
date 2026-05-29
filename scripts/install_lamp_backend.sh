#!/bin/bash
set -x

# Actualizar repositorios
apt-get update -y
apt-get upgrade -y

# Instalar MySQL Server
apt-get install mysql-server -y

# Cambiar la directiva bind-address para permitir conexiones desde cualquier IP (0.0.0.0)
sed -i 's/bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf

# Reiniciar el servicio para aplicar los cambios
systemctl restart mysql