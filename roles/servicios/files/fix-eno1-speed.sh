#!/bin/bash
# Fuerza renegociación a 1000Mb/s solo si el cable Ethernet está conectado

IFACE="eno1"

# Verificar que la interfaz existe
if ! ip link show "$IFACE" >/dev/null 2>&1; then
    echo "Interfaz $IFACE no encontrada"
    exit 0
fi

# Verificar si hay cable conectado (Link detected: yes)
LINK=$(/usr/bin/ethtool "$IFACE" 2>/dev/null | grep -i "Link detected" | awk '{print $3}')

if [ "$LINK" != "yes" ]; then
    echo "Sin cable detectado en $IFACE, no se hace nada"
    exit 0
fi

# Verificar velocidad actual
SPEED=$(/usr/bin/ethtool "$IFACE" 2>/dev/null | grep -i "Speed:" | awk '{print $2}')

if [ "$SPEED" = "1000Mb/s" ]; then
    echo "$IFACE ya está a 1000Mb/s, no se requiere acción"
    exit 0
fi

# Forzar renegociación a 1000Mb/s
/usr/bin/ethtool -s "$IFACE" speed 1000 duplex full autoneg on
echo "Renegociación forzada en $IFACE (velocidad anterior: $SPEED)"
