#!/bin/bash
set -e

# ===============================
# CONFIGURACIÓN BÁSICA
# ===============================
export GIT_TERMINAL_PROMPT=0
export COMPOSER_ALLOW_SUPERUSER=1

BRANCH="master"
PHP_BIN="/usr/bin/php"
COMPOSER_BIN="$(command -v composer)"

# ===============================
# COLORES
# ===============================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ===============================
# FUNCIONES
# ===============================
spinner() {
    local pid=$1
    local spin='-\|/'
    local i=0
    while kill -0 "$pid" 2>/dev/null; do
        i=$(( (i+1) %4 ))
        printf "\r${YELLOW}[%c]${NC} " "${spin:$i:1}"
        sleep 0.2
    done
    printf "\r"
}

check_command() {
    command -v "$1" >/dev/null 2>&1 || {
        echo -e "${RED}Error:${NC} El comando '$1' no está instalado."
        exit 1
    }
}

# ===============================
# INICIO
# ===============================
LARAVEL_VERSION=$($PHP_BIN artisan --version 2>/dev/null)

echo -e "${RED}"
cat << EOF

     _                               _
   | |                             | |
   | |     __ _ _ __ __ ___   _____| |
   | |    / _\` | '__/ _\` \ \ / / _ \ |
   | |___| (_| | | | (_| |\ V /  __/ |
   |______\__,_|_|  \__,_| \_/ \___|_|

        $LARAVEL_VERSION

EOF
echo -e "${NC}"

# ===============================
# UBICACIÓN DEL PROYECTO
# ===============================
cd "$(dirname "$0")"

# ===============================
# VALIDACIONES
# ===============================
echo -e "${BLUE}Validando entorno...${NC}"
check_command git
check_command php
check_command composer

if [ ! -f artisan ]; then
    echo -e "${RED}No se encontró artisan. No es un proyecto Laravel.${NC}"
    exit 1
fi

echo -e "${GREEN}✔ Validaciones completadas${NC}"
sleep 1

# ===============================
# DESPLIEGUE
# ===============================
echo -e "${BLUE}Obteniendo últimos cambios (${BRANCH})...${NC}"
git pull --no-rebase origin "$BRANCH" &
spinner $!
wait
echo -e "${GREEN}Código actualizado${NC}"

echo -e "${BLUE}Instalando dependencias...${NC}"
$COMPOSER_BIN install --no-dev --optimize-autoloader --no-interaction &
spinner $!
wait
echo -e "${GREEN}Dependencias instaladas${NC}"

echo -e "${BLUE}Framework:${NC} $($PHP_BIN artisan --version)"

echo -e "${BLUE}Limpiando cachés...${NC}"
$PHP_BIN artisan cache:clear
$PHP_BIN artisan config:clear
$PHP_BIN artisan route:clear
$PHP_BIN artisan view:clear
echo -e "${GREEN}Cachés limpiadas${NC}"

echo -e "${BLUE}Optimizando Laravel...${NC}"
$PHP_BIN artisan config:cache
$PHP_BIN artisan route:cache
$PHP_BIN artisan view:cache
echo -e "${GREEN}Optimización completada${NC}"

echo -e "${BLUE}Ejecutando migraciones...${NC}"
$PHP_BIN artisan migrate --seed --force &
spinner $!
wait
echo -e "${GREEN}Migraciones aplicadas${NC}"

# ===============================
# SEGURIDAD
# ===============================
if [ -f .env ]; then
    grep -q "APP_KEY=base64" .env || $PHP_BIN artisan key:generate
else
    echo -e "${YELLOW}.env no encontrado, se omite key:generate${NC}"
fi

echo -e "${BLUE}Generando storage link...${NC}"
$PHP_BIN artisan storage:link || true

# ===============================
# PERMISOS
# ===============================
echo -e "${BLUE}Ajustando permisos...${NC}"
chown -R www-data:www-data storage bootstrap/cache
chmod -R 775 storage bootstrap/cache
echo -e "${GREEN}Permisos ajustados${NC}"

# ===============================
# FIN
# ===============================
echo -e "${GREEN}"
echo "======================================"
echo " 🚀 DESPLIEGUE COMPLETADO CON ÉXITO 🚀 "
echo "======================================"
echo -e "${NC}"
