#!/bin/bash

# Script para verificar el contrato KipuBankV3 en Etherscan
# Uso: ./verify-contract.sh

CONTRACT_ADDRESS="0x7920DeBD00BE3EF005f8000550C7684d8eb38647"
ADMIN_ADDRESS="0xaf9f04660625ca071a29bf98bdaef959d3462D1b"

# Cargar variables de entorno
if [ -f .env ]; then
    source .env
else
    echo "❌ Error: Archivo .env no encontrado"
    echo "Por favor crea un archivo .env con tus variables"
    exit 1
fi

# Verificar que las variables necesarias estén configuradas
if [ -z "$SEPOLIA_RPC_URL" ]; then
    echo "❌ Error: SEPOLIA_RPC_URL no está configurado en .env"
    exit 1
fi

if [ -z "$ETHERSCAN_API_KEY" ]; then
    echo "❌ Error: ETHERSCAN_API_KEY no está configurado en .env"
    exit 1
fi

echo "🔍 Verificando contrato en Etherscan..."
echo "📍 Dirección del contrato: $CONTRACT_ADDRESS"
echo ""

# Verificar que el contrato existe
echo "1️⃣ Verificando que el contrato está desplegado..."
CONTRACT_CODE=$(cast code $CONTRACT_ADDRESS --rpc-url $SEPOLIA_RPC_URL)

if [ -z "$CONTRACT_CODE" ] || [ "$CONTRACT_CODE" == "0x" ]; then
    echo "❌ Error: No se pudo encontrar código en la dirección del contrato"
    echo "   Esto puede significar que:"
    echo "   - El contrato aún no se ha minado"
    echo "   - El RPC no está sincronizado"
    echo "   - La dirección es incorrecta"
    exit 1
fi

echo "✅ Contrato encontrado en la blockchain"
echo ""

# Construir argumentos del constructor
echo "2️⃣ Construyendo argumentos del constructor..."
CONSTRUCTOR_ARGS=$(cast abi-encode "constructor(address,address,uint256,uint256,address)" \
    "0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238" \
    "0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008" \
    "1000000000000" \
    "10000000000" \
    "$ADMIN_ADDRESS")

echo "✅ Argumentos del constructor preparados"
echo ""

# Verificar el contrato
echo "3️⃣ Enviando verificación a Etherscan..."
forge verify-contract \
    $CONTRACT_ADDRESS \
    src/KipuBankV3.sol:KipuBankV3 \
    --chain sepolia \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    --constructor-args $CONSTRUCTOR_ARGS \
    --compiler-version 0.8.30

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ ¡Contrato verificado exitosamente!"
    echo "🔗 Ver en Etherscan: https://sepolia.etherscan.io/address/$CONTRACT_ADDRESS"
else
    echo ""
    echo "❌ Error al verificar el contrato"
    echo ""
    echo "💡 Posibles soluciones:"
    echo "   1. Espera unos minutos y vuelve a intentar (Etherscan puede tardar en indexar)"
    echo "   2. Verifica que el compilador y optimizador coincidan con el deployment"
    echo "   3. Verifica manualmente en: https://sepolia.etherscan.io/address/$CONTRACT_ADDRESS"
fi

