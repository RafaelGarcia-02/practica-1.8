# Práctica Final - Despliegue de WordPress con Arquitectura Cliente-Servidor en AWS

## 📋 Descripción General

Este proyecto implementa un **despliegue de WordPress en arquitectura distribuida** usando dos instancias EC2 en AWS:
- **Backend**: Servidor MySQL alojando la base de datos
- **Frontend**: Servidor Apache + PHP con WordPress conectado al backend

El proyecto incluye scripts automatizados para la instalación, configuración y securización con HTTPS.

---

## 🏗️ Arquitectura

```
┌─────────────────────────────────────────────────────────────────┐
│                          INTERNET                               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │ HTTPS
                              ▼
                    ┌──────────────────┐
                    │   FRONTEND       │
                    │  Apache + PHP    │
                    │   WordPress      │
                    │   IP: Variable   │
                    └────────┬─────────┘
                             │
                             │ Conexión MySQL
                             │ Puerto 3306
                             ▼
                    ┌──────────────────┐
                    │    BACKEND       │
                    │   MySQL Server   │
                    │   IP: Variable   │
                    └──────────────────┘
```

---

## 📁 Estructura del Proyecto

```
practica-final/
├── README.md                      # Este archivo
├── conf/
│   └── 000-default.conf          # Configuración de Apache Virtual Host
├── fotos/                        # Capturas de pantalla del proceso de configuración
│   ├── 1.png                     # Paso 1: Creación de puertos y seguridad del backend
│   ├── 2.png                     # Paso 2: Creación de instancias frontend y backend
│   ├── 3.png                     # Paso 3: Instalación LAMP en backend
│   ├── 4.png                     # Paso 4: Despliegue del backend (BD y usuario MySQL)
│   ├── 5.png                     # Paso 5: Instalación LAMP en frontend
│   ├── 6.png                     # Paso 6: Despliegue de WordPress en frontend
│   ├── 7.png                     # Paso 7: Creación del dominio dinámico (No-IP)
│   ├── 8.png                     # Paso 8: Montaje e instalación de Let's Encrypt
│   └── 9.png                     # Paso 9: Página web - Comprobación de funcionamiento
└── scripts/
    ├── .env                      # Variables de entorno (NO COMMITAR)
    ├── install_lamp_backend.sh   # Instalación de MySQL en backend
    ├── install_lamp_frontend.sh  # Instalación de Apache+PHP en frontend
    ├── deploy_backend.sh         # Crear BD y usuario MySQL
    ├── deploy_frontend.sh        # Descargar e instalar WordPress
    └── setup_letsencrypt_https.sh # Configurar SSL/TLS
```

---

## 🚀 Proceso de Despliegue (9 Pasos)

### Paso 1️⃣: Creación de Puertos y Reglas de Seguridad del Backend

![Paso 1](fotos/1.png)

En AWS EC2, se crea un **grupo de seguridad** (`sg-backend`) con las siguientes reglas:

| Tipo | Protocolo | Rango de puertos | Origen |
|------|-----------|------------------|--------|
| SSH | TCP | 22 | 0.0.0.0/0 (cualquier IP) |
| MySQL/Aurora | TCP | 3306 | 0.0.0.0/0 (permitir desde frontend) |

Estas reglas permiten:
- Conexión SSH para administración remota
- Conexión MySQL desde el frontend

---

### Paso 2️⃣: Creación de Instancias Frontend y Backend

![Paso 2](fotos/2.png)

Se lanzan **dos instancias EC2** idénticas:

**Backend (MySQL)**:
- Tipo: `t2.micro` (elegible para capa gratuita)
- SO: Ubuntu 22.04 LTS
- Grupo de seguridad: `sg-backend`
- IP elástica: Asignada para estabilidad

**Frontend (Apache + PHP)**:
- Tipo: `t2.micro`
- SO: Ubuntu 22.04 LTS
- Grupo de seguridad: `sg-frontend` (SSH, HTTP, HTTPS)
- IP elástica: Asignada para estabilidad

---

### Paso 3️⃣: Instalación LAMP en Backend

![Paso 3](fotos/3.png)

**Dentro de la instancia backend**, se ejecuta el script de instalación:

**Archivo**: `scripts/install_lamp_backend.sh`

```bash
#!/bin/bash
set -x

# Actualizar repositorios
apt-get update -y
apt-get upgrade -y

# Instalar MySQL Server
apt-get install mysql-server -y

# Cambiar la directiva bind-address para permitir conexiones desde cualquier IP
sed -i 's/bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf

# Reiniciar el servicio para aplicar los cambios
systemctl restart mysql
```

**Pasos que realiza**:
1. Actualiza repositorios y paquetes del sistema
2. Instala MySQL Server
3. Configura MySQL para escuchar en todas las interfaces (0.0.0.0)
4. Reinicia MySQL para aplicar cambios

**Ejecución**:
```bash
chmod +x install_lamp_backend.sh
./install_lamp_backend.sh
```

---

### Paso 4️⃣: Despliegue del Backend (Creación de BD y Usuario)

![Paso 4](fotos/4.png)

**Dentro de la instancia backend**, se ejecuta:

**Archivo**: `scripts/deploy_backend.sh`

```bash
#!/bin/bash
set -x

# Importar variables del archivo .env
source .env

# Crear Base de Datos, Usuario y asignar privilegios
mysql -u root <<EOF
DROP DATABASE IF EXISTS $DB_NAME;
CREATE DATABASE $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

DROP USER IF EXISTS '$DB_USER'@'$IP_MAQUINA_CLIENTE';
CREATE USER '$DB_USER'@'$IP_MAQUINA_CLIENTE' IDENTIFIED BY '$DB_PASS';
GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'$IP_MAQUINA_CLIENTE';

FLUSH PRIVILEGES;
EOF

echo "Base de datos y usuario creados con éxito."
```

**Pasos que realiza**:
1. Importa variables de `.env` (credenciales, IPs)
2. Conecta a MySQL como root (sin contraseña en AWS)
3. Elimina la BD si existe (para limpiar instalaciones previas)
4. Crea nueva BD con charset UTF-8mb4
5. Crea usuario específico de WordPress con permisos limitados
6. Asigna privilegios sobre la BD al usuario
7. Aplica cambios (FLUSH PRIVILEGES)

**Ejecución**:
```bash
# Primero copiar .env al backend
scp -i clave.pem .env ubuntu@<IP_BACKEND>:~/

# Conectar y ejecutar
ssh -i clave.pem ubuntu@<IP_BACKEND>
chmod +x deploy_backend.sh
./deploy_backend.sh
```

---

### Paso 5️⃣: Instalación LAMP en Frontend

![Paso 5](fotos/5.png)

**Dentro de la instancia frontend**, se ejecuta:

**Archivo**: `scripts/install_lamp_frontend.sh`

```bash
#!/bin/bash
set -x

# Actualizar repositorios
apt-get update -y
apt-get upgrade -y

# Instalar Apache
apt-get install apache2 -y

# Instalar PHP y módulos requeridos por WordPress y MySQL
apt-get install php libapache2-mod-php php-mysql php-curl php-gd \
php-mbstring php-xml php-xmlrpc php-soap php-intl php-zip -y

# Copiar el archivo de configuración virtualhost personalizado
cp ../conf/000-default.conf /etc/apache2/sites-available/000-default.conf

# Habilitar módulo rewrite de Apache y reiniciar
a2enmod rewrite
systemctl restart apache2
```

**Pasos que realiza**:
1. Actualiza repositorios y paquetes del sistema
2. Instala Apache Web Server
3. Instala PHP y módulos necesarios:
   - `php-mysql`: Conector para conectar a MySQL remoto
   - `php-curl`, `php-gd`, `php-mbstring`: Requeridos por WordPress
   - `php-xml`, `php-soap`, `php-intl`: Plugins y extensiones
4. Copia configuración personalizada de Virtual Host
5. Habilita módulo `rewrite` (para permalinks de WordPress)
6. Reinicia Apache

**Configuración de Virtual Host** (`conf/000-default.conf`):
```apache
<VirtualHost *:80>
    ServerAdmin webmaster@localhost
    DocumentRoot /var/www/html

    <Directory /var/www/html>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/error.log
    CustomLog ${APACHE_LOG_DIR}/access.log combined
</VirtualHost>
```

**Ejecución**:
```bash
chmod +x install_lamp_frontend.sh
./install_lamp_frontend.sh
```

---

### Paso 6️⃣: Despliegue de WordPress en Frontend

![Paso 6](fotos/6.png)

**Dentro de la instancia frontend**, se ejecuta:

**Archivo**: `scripts/deploy_frontend.sh`

```bash
#!/bin/bash
set -x

# Importar variables
source .env

# Descargar cliente de MySQL (para diagnóstico)
apt-get install mysql-client -y

# Descargar la última versión de WordPress
wget https://wordpress.org/latest.tar.gz -P /tmp
tar -xzvf /tmp/latest.tar.gz -C /tmp

# Limpiar el directorio raíz de Apache
rm -rf /var/www/html/*

# Copiar WordPress al documentroot
cp -r /tmp/wordpress/* /var/www/html/

# Crear wp-config.php desde el archivo de ejemplo
cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php

# Reemplazar valores en wp-config.php con las variables de entorno
sed -i "s/database_name_here/$DB_NAME/" /var/www/html/wp-config.php
sed -i "s/username_here/$DB_USER/" /var/www/html/wp-config.php
sed -i "s/password_here/$DB_PASS/" /var/www/html/wp-config.php
sed -i "s/localhost/$IP_SERVIDOR_MYSQL/" /var/www/html/wp-config.php

# Asignar permisos a Apache (www-data)
chown -R www-data:www-data /var/www/html/
chmod -R 755 /var/www/html/

echo "WordPress desplegado y apuntando al backend MySQL."
```

**Pasos que realiza**:
1. Instala cliente MySQL (para pruebas de conectividad)
2. Descarga la última versión de WordPress desde wordpress.org
3. Extrae WordPress en /tmp
4. Limpia `/var/www/html` (directorio raíz de Apache)
5. Copia archivos de WordPress a `/var/www/html`
6. Copia `wp-config-sample.php` a `wp-config.php`
7. **Reemplaza valores** en wp-config.php:
   - `database_name_here` → nombre de la BD (ej: wordpress)
   - `username_here` → usuario MySQL (ej: wordpress_user)
   - `password_here` → contraseña (ej: password_segura_123)
   - `localhost` → **IP del backend MySQL** (¡La clave para conectar al backend!)
8. Cambia propietario y permisos para que Apache pueda servir los archivos

**Archivo de Variables de Entorno** (`scripts/.env`):
```bash
# Base de datos
DB_NAME=wordpress
DB_USER=wordpress_user
DB_PASS=password_segura_123

# IPs de las máquinas
IP_MAQUINA_CLIENTE=<IP_FRONTEND>     # Para reglas de MySQL
IP_SERVIDOR_MYSQL=<IP_BACKEND>       # Conexión desde WordPress

# Let's Encrypt (para paso 8)
LETSENCRYPT_EMAIL=tu_email@example.com
LETSENCRYPT_DOMAIN=tu_dominio.com
```

⚠️ **IMPORTANTE**: Este archivo NO debe commitearse al repositorio.

**Ejecución**:
```bash
ssh -i clave.pem ubuntu@<IP_FRONTEND>
chmod +x deploy_frontend.sh
./deploy_frontend.sh
```

---

### Paso 7️⃣: Creación del Dominio Dinámico (No-IP)

![Paso 7](fotos/7.png)

Como las instancias EC2 no tienen IPs públicas fijas, se utiliza un **servicio de DNS dinámico**:

**Opción: No-IP (noip.com)**

1. Registrarse en https://www.noip.com
2. Crear un dominio dinámico (ej: `midominio.ddns.net`)
3. Instalar cliente No-IP en el frontend:
   ```bash
   sudo apt-get install noip2 -y
   sudo noip2 -C  # Configurar
   sudo systemctl start noip2
   ```
4. El dominio apuntará automáticamente a la IP del frontend
5. Este dominio se usará para:
   - Acceder a WordPress vía navegador
   - Validar el certificado SSL de Let's Encrypt

**Resultado**: Tu sitio será accesible en `http://midominio.ddns.net`

---

### Paso 8️⃣: Montaje e Instalación de Let's Encrypt

![Paso 8](fotos/8.png)

**Dentro de la instancia frontend**, se ejecuta:

**Archivo**: `scripts/setup_letsencrypt_https.sh`

```bash
#!/bin/bash
set -x

# Importar variables
source .env

# Instalar Certbot y el plugin de Apache
apt-get install certbot python3-certbot-apache -y

# Solicitar el certificado de forma no interactiva
certbot --apache -m $LETSENCRYPT_EMAIL --agree-tos --no-eff-email \
  -d $LETSENCRYPT_DOMAIN --non-interactive

# Reiniciar Apache para asegurar la persistencia
systemctl restart apache2
```

**Pasos que realiza**:
1. Instala Certbot (cliente de Let's Encrypt)
2. Instala plugin de Apache para Certbot
3. Solicita certificado SSL:
   - `-m`: Email de administrador (recibe avisos de renovación)
   - `--agree-tos`: Acepta términos automáticamente
   - `--no-eff-email`: No compartir email con EFF
   - `-d`: Dominio a certificar (ej: midominio.ddns.net)
   - `--non-interactive`: Sin preguntas interactivas
4. Certbot valida la propiedad del dominio mediante ACME
5. Apache se configura automáticamente con el certificado
6. Se crean redirecciones automáticas HTTP → HTTPS
7. Reinicia Apache para aplicar cambios
8. Configura renovación automática (cada 60 días)

**Resultado**: 
- Certificado SSL/TLS instalado y válido
- HTTPS habilitado
- Redirecciones HTTP→HTTPS automáticas
- Renovación automática cada 60 días

**Ejecución**:
```bash
ssh -i clave.pem ubuntu@<IP_FRONTEND>
chmod +x setup_letsencrypt_https.sh
./setup_letsencrypt_https.sh
```

---

### Paso 9️⃣: Página Web - Comprobación de Funcionamiento

![Paso 9](fotos/9.png)

Una vez completados todos los pasos anteriores:

**Acceso a WordPress**:

```
🔗 https://midominio.ddns.net
```

**Si es la primera vez**:
- Verás la pantalla de instalación de WordPress
- Configura el idioma, título del sitio, usuario admin, etc.
- Completa la instalación

**Si ya está instalado**:
- Verás el sitio web en vivo
- Panel de administración: `https://midominio.ddns.net/wp-admin`

**Verificaciones a realizar**:

✅ **HTTPS activo**: Candado verde en la barra de direcciones

✅ **Certificado válido**: Expedido por Let's Encrypt

✅ **Conectividad a BD**: 
```bash
# Desde el frontend, verificar conexión a MySQL
mysql -h <IP_BACKEND> -u wordpress_user -p wordpress

# Comando dentro de MySQL
SHOW TABLES;  # Ver tablas de WordPress
EXIT;
```

✅ **Logs sin errores**:
```bash
# En el frontend
sudo tail -f /var/log/apache2/error.log
sudo tail -f /var/log/apache2/access.log

# En el backend
sudo tail -f /var/log/mysql/error.log
```

✅ **DNS resuelve correctamente**:
```bash
nslookup midominio.ddns.net
```

✅ **WordPress funciona**:
- Publica un post de prueba
- Verifica que aparece en el sitio público
- Prueba los formularios de contacto (si existen)

---

---

## ⚙️ Resumen de Ejecución

Esta es la secuencia de comandos para ejecutar todos los pasos en orden:

### 📌 Preparación Previa en tu Máquina Local

```bash
# 1. Clonar el repositorio
git clone <URL_REPO>
cd practica-final

# 2. Configurar archivo de variables de entorno
nano scripts/.env

# Editar con tus valores reales:
DB_NAME=wordpress
DB_USER=wordpress_user
DB_PASS=Tu_Contraseña_Segura_123

IP_MAQUINA_CLIENTE=<IP_ELASTIC_FRONTEND>    # Ej: 3.90.12.45
IP_SERVIDOR_MYSQL=<IP_ELASTIC_BACKEND>      # Ej: 52.45.20.15

LETSENCRYPT_EMAIL=tu_email@example.com
LETSENCRYPT_DOMAIN=midominio.ddns.net

# 3. Dar permisos de ejecución a los scripts
chmod +x scripts/*.sh
```

### 📌 Pasos 1-2: Crear Infraestructura en AWS (Console Gráfica)

```
✅ Paso 1: Crear grupo de seguridad sg-backend con puertos 22, 3306
✅ Paso 2: Crear dos instancias EC2 (backend y frontend) con Ubuntu 22.04
```

### 📌 Pasos 3-4: Configurar Backend (MySQL)

```bash
# Copiar scripts al servidor backend
scp -i mi-clave.pem scripts/install_lamp_backend.sh ubuntu@<IP_BACKEND>:~/
scp -i mi-clave.pem scripts/deploy_backend.sh ubuntu@<IP_BACKEND>:~/
scp -i mi-clave.pem scripts/.env ubuntu@<IP_BACKEND>:~/

# Conectar al backend
ssh -i mi-clave.pem ubuntu@<IP_BACKEND>

# Una vez dentro del backend:
chmod +x install_lamp_backend.sh
./install_lamp_backend.sh

# Paso 4: Desplegar la BD
chmod +x deploy_backend.sh
./deploy_backend.sh

# Verificar que funcionó
mysql -u root -e "SHOW DATABASES;"
```

### 📌 Pasos 5-6: Configurar Frontend (Apache + WordPress)

```bash
# Copiar scripts al servidor frontend
scp -i mi-clave.pem scripts/install_lamp_frontend.sh ubuntu@<IP_FRONTEND>:~/
scp -i mi-clave.pem scripts/deploy_frontend.sh ubuntu@<IP_FRONTEND>:~/
scp -i mi-clave.pem scripts/.env ubuntu@<IP_FRONTEND>:~/
scp -i mi-clave.pem conf/000-default.conf ubuntu@<IP_FRONTEND>:~/

# Conectar al frontend
ssh -i mi-clave.pem ubuntu@<IP_FRONTEND>

# Una vez dentro del frontend:
chmod +x install_lamp_frontend.sh
./install_lamp_frontend.sh

# Paso 6: Desplegar WordPress
chmod +x deploy_frontend.sh
./deploy_frontend.sh
```

### 📌 Paso 7: Configurar Dominio Dinámico (No-IP)

```bash
# Dentro del frontend
sudo apt-get install noip2 -y
sudo noip2 -C

# Seguir el asistente interactivo:
# - Usuario: <tu_usuario_noip>
# - Contraseña: <tu_contraseña_noip>
# - Dominio: midominio.ddns.net

# Verificar que funciona
sudo systemctl start noip2
sudo systemctl status noip2

# Salir del SSH
exit
```

### 📌 Paso 8: Instalar Let's Encrypt HTTPS

```bash
# Conectar al frontend de nuevo
ssh -i mi-clave.pem ubuntu@<IP_FRONTEND>

# Copiar script
scp -i mi-clave.pem scripts/setup_letsencrypt_https.sh ubuntu@<IP_FRONTEND>:~/

chmod +x setup_letsencrypt_https.sh
./setup_letsencrypt_https.sh

# Verificar certificado
sudo certbot certificates
```

### 📌 Paso 9: Verificar Funcionamiento

```
🌐 Abrir navegador: https://midominio.ddns.net
✅ Completar instalación de WordPress
✅ Verificar HTTPS activo (candado verde)
✅ Verificar que la BD está conectada
```

---

## 🔍 Verificación del Despliegue

Después de completar todos los pasos, realiza estas verificaciones:

### ✅ 1. Verificar conectividad Backend → Frontend

```bash
# Desde el frontend, conectar a MySQL en el backend
ssh -i mi-clave.pem ubuntu@<IP_FRONTEND>

# Dentro del frontend
mysql -h <IP_SERVIDOR_MYSQL> -u wordpress_user -p

# Escribir contraseña (la del .env)
# Deberías ver el prompt mysql>

# Listar bases de datos
SHOW DATABASES;

# Salir
EXIT;
```

### ✅ 2. Verificar WordPress en el Navegador

**Primera vez (instalación)**:
```
🌐 Abre: https://midominio.ddns.net
✅ Deberías ver la pantalla de instalación de WordPress
✅ Rellena: título del sitio, usuario admin, email
✅ Completa la instalación
```

**Posteriores (WordPress ya instalado)**:
```
🌐 Abre: https://midominio.ddns.net
✅ Deberías ver la página principal del sitio
🔐 Panel de control: https://midominio.ddns.net/wp-admin
✅ Verifica que puedes loguearte
```

### ✅ 3. Verificar HTTPS y Certificado SSL

En el navegador:
- ✅ Candado verde en la barra de direcciones
- ✅ Hacer clic en el candado → Ver certificado
  - Expedido por: Let's Encrypt
  - Válido hasta: +90 días
  - Dominio: midominio.ddns.net

### ✅ 4. Verificar Base de Datos desde WordPress

```bash
# Dentro del frontend
ssh -i mi-clave.pem ubuntu@<IP_FRONTEND>

# Conectar a MySQL y ver tablas de WordPress
mysql -h <IP_SERVIDOR_MYSQL> -u wordpress_user -p wordpress

# Listar tablas
SHOW TABLES;

# Deberías ver: wp_options, wp_posts, wp_users, etc.

# Ver usuarios de WordPress
SELECT * FROM wp_users;

EXIT;
```

### ✅ 5. Revisar Logs de Error

**Frontend (Apache)**:
```bash
ssh -i mi-clave.pem ubuntu@<IP_FRONTEND>

# Errores de Apache
sudo tail -20 /var/log/apache2/error.log

# Accesos HTTP
sudo tail -20 /var/log/apache2/access.log

# Errores de PHP
grep -i error /var/log/apache2/error.log | tail -10
```

**Backend (MySQL)**:
```bash
ssh -i mi-clave.pem ubuntu@<IP_BACKEND>

# Errores de MySQL
sudo tail -20 /var/log/mysql/error.log

# Estado del servicio
sudo systemctl status mysql
```

### ✅ 6. Verificar Resolución DNS

```bash
# Desde tu máquina local
nslookup midominio.ddns.net

# Deberías ver:
# Name:      midominio.ddns.net
# Address:   <IP_ELASTIC_FRONTEND>
```

### ✅ 7. Pruebas de Funcionalidad

En el panel de WordPress (`https://midominio.ddns.net/wp-admin`):

1. **Crear un post**:
   - Añadir → Nueva entrada
   - Título: "Prueba de Funcionamiento"
   - Contenido: "Si ves esto, ¡todo funciona!"
   - Publicar

2. **Verificar en la página pública**:
   - Volver a `https://midominio.ddns.net`
   - Deberías ver el post publicado

3. **Cambiar ajustes del sitio**:
   - Ajustes → General
   - Cambiar título del sitio
   - Guardar cambios
   - Verificar que se guardó (recarga la página)

### ✅ 8. Checklist Final

```
✅ Grupo de seguridad backend: Puertos 22 (SSH) y 3306 (MySQL) abiertos
✅ Grupo de seguridad frontend: Puertos 22 (SSH), 80 (HTTP), 443 (HTTPS) abiertos
✅ MySQL escuchando en 0.0.0.0 (bind-address = 0.0.0.0)
✅ Base de datos wordpress creada y accesible
✅ Usuario wordpress_user con permisos sobre la BD
✅ Apache ejecutándose en el frontend
✅ PHP instalado con módulo php-mysql
✅ WordPress descargado y configurado en /var/www/html
✅ wp-config.php con IP correcta del backend
✅ No-IP configurado y dominio resolviendo correctamente
✅ Certificado Let's Encrypt instalado
✅ HTTPS redirigiendo automáticamente desde HTTP
✅ WordPress accesible desde navegador
✅ Conexión BD funcionando (tablas visibles en phpMyAdmin o mysql CLI)
```

---

## 📋 Requisitos Previos

- ✅ Cuenta de AWS con acceso a EC2
- ✅ Par de claves SSH generadas (`.pem`)
- ✅ Acceso SSH habilitado en los grupos de seguridad
- ✅ SSH client instalado localmente
- ✅ Cuenta en No-IP (noip.com) para dominio dinámico
- ✅ Email para Let's Encrypt (para avisos de renovación)

---

## 🛡️ Consideraciones de Seguridad

| Aspecto | Implementación |
|--------|-----------------|
| **Comunicación web** | HTTPS con certificado Let's Encrypt válido |
| **Base de datos** | Usuario específico con privilegios limitados (no root) |
| **Acceso SSH** | Solo en puerto 22 con claves criptográficas (`.pem`) |
| **Firewall (AWS)** | Grupos de seguridad restringidos por puerto e origen |
| **MySQL Remote** | Contraseña fuerte requerida, escucha en 0.0.0.0 |
| **Dominio dinámico** | No-IP monitorea cambios de IP automáticamente |
| **Certificado SSL** | Renovación automática configurada (60 días) |
| **Archivos PHP** | Propiedad de www-data, permisos restrictivos (755) |

---

## 📝 Notas Importantes

- El archivo `.env` contiene **credenciales sensibles** y **NO debe commitearse** al repositorio
- Cambiar **todas las contraseñas por defecto** antes de pasar a producción
- Realizar **backups regulares** de la base de datos
- Renovación automática de certificados SSL **configurada automáticamente** por Certbot
- Los scripts utilizan `set -x` para debug (muestra cada comando ejecutado)
- Documentar cualquier cambio manual realizado en la configuración
- Monitorear regularmente los logs de Apache y MySQL
- Mantener el cliente No-IP actualizado y corriendo en el frontend

---

## 📚 Tecnologías Utilizadas

| Componente | Versión |
|-----------|---------|
| Linux | Ubuntu 22.04 LTS |
| MySQL | Versión del repositorio |
| Apache | 2.4 |
| PHP | Versión del repositorio |
| WordPress | Última versión |
| SSL/TLS | Let's Encrypt + Certbot |

---

## 🤝 Autor

Práctica Final - Despliegue de Aplicaciones Web (1º Trimestre)  
Ciclo: 2º Desarrollo de Aplicaciones Web

---

## 📞 Soporte

Para resolver problemas:
1. Revisar logs de Apache y MySQL
2. Verificar reglas de grupos de seguridad
3. Confirmar IPs correctas en `.env`
4. Probar conectividad con `ping` y `telnet`
5. Usar `systemctl status` para revisar estado de servicios

