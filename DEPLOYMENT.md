# 🚀 Guía de Deployment - KipuBankV3

Esta guía te ayudará a desplegar KipuBankV3 en Sepolia Testnet.

---

## 📋 Prerrequisitos

1. **Foundry instalado** ✅
   ```bash
   curl -L https://foundry.paradigm.xyz | bash
   foundryup
   ```

2. **Sepolia ETH** - Necesitas ETH para pagar gas:
   - [Alchemy Sepolia Faucet](https://sepoliafaucet.com/)
   - [Chainlink Sepolia Faucet](https://faucets.chain.link/sepolia)
   - Necesitas al menos **0.05 ETH** para deployment

3. **RPC URL** - Obtén uno gratuito:
   - [Alchemy](https://www.alchemy.com/) (recomendado)
   - [Infura](https://www.infura.io/)
   - [Tenderly](https://tenderly.co/)

4. **Etherscan API Key** (opcional, para verificación):
   - [Etherscan API Keys](https://etherscan.io/myapikey)

---

## 🔧 Configuración

### Paso 1: Crear archivo `.env`

Crea un archivo `.env` en la raíz del proyecto:

```bash
touch .env
```

Agrega las siguientes variables:

```bash
# Tu clave privada (CON prefijo 0x para Foundry)
PRIVATE_KEY=0xTU_CLAVE_PRIVADA_AQUI

# Tu RPC URL de Sepolia
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/TU_API_KEY

# Tu API key de Etherscan (opcional)
ETHERSCAN_API_KEY=TU_API_KEY_ETHERSCAN
```

⚠️ **IMPORTANTE**: 
- **NUNCA** commitees el archivo `.env` a git
- Asegúrate de que `.env` esté en `.gitignore`
- La clave privada debe tener el prefijo `0x`

### Paso 2: Verificar tu balance

```bash
# Cargar variables de entorno
source .env

# Verificar balance
cast balance $(cast wallet address --private-key $PRIVATE_KEY) --rpc-url $SEPOLIA_RPC_URL
```

Asegúrate de tener al menos **0.05 ETH** en Sepolia.

---

## 🚀 Deployment

### Opción 1: Deployment con Verificación Automática (Recomendado)

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    -vvvv
```

**Flags explicados:**
- `--broadcast` - Envía la transacción a la red
- `--verify` - Verifica automáticamente en Etherscan
- `--etherscan-api-key` - Tu API key para verificación
- `-vvvv` - Salida muy detallada (útil para debugging)

### Opción 2: Deployment sin Verificación

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast \
    -vvvv
```

### Opción 3: Simulación (Dry Run)

Prueba el deployment sin desplegar realmente:

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    -vvvv
```

---

## 📝 Parámetros de Deployment

El script de deployment usa los siguientes parámetros:

| Parámetro | Valor | Descripción |
|-----------|-------|-------------|
| **USDC Token** | `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` | USDC en Sepolia |
| **Uniswap V2 Router** | `0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008` | Router de Uniswap V2 |
| **Bank Cap** | `1,000,000 USDC` | Límite máximo del banco |
| **Max Withdrawal** | `10,000 USDC` | Límite máximo por retiro |
| **Admin** | Tu dirección | Dirección que recibirá roles de admin |

---

## ✅ Verificación Post-Deployment

### 1. Verificar en Etherscan

Una vez desplegado, busca tu contrato en:
- [Sepolia Etherscan](https://sepolia.etherscan.io/)

### 2. Verificar el contrato manualmente (si falló la auto-verificación)

```bash
forge verify-contract \
    <DIRECCION_DEL_CONTRATO> \
    src/KipuBankV3.sol:KipuBankV3 \
    --chain sepolia \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    --constructor-args $(cast abi-encode "constructor(address,address,uint256,uint256,address)" \
        0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238 \
        0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008 \
        1000000000000 \
        10000000000 \
        <TU_DIRECCION>)
```

### 3. Verificar funciones del contrato

```bash
# Obtener dirección del contrato desplegado
CONTRACT_ADDRESS=<DIRECCION_DEL_CONTRATO>

# Verificar bank cap
cast call $CONTRACT_ADDRESS "i_bankCap()" --rpc-url $SEPOLIA_RPC_URL

# Verificar admin
cast call $CONTRACT_ADDRESS "hasRole(bytes32,address)" \
    $(cast keccak "ADMIN_ROLE") \
    <TU_DIRECCION> \
    --rpc-url $SEPOLIA_RPC_URL
```

---

## 🔍 Troubleshooting

### Error: "Insufficient funds"

**Problema**: No tienes suficiente ETH para pagar gas.

**Solución**: 
- Obtén más ETH de un faucet de Sepolia
- Verifica tu balance: `cast balance <TU_DIRECCION> --rpc-url $SEPOLIA_RPC_URL`

### Error: "Invalid private key"

**Problema**: La clave privada no tiene el formato correcto.

**Solución**:
- Asegúrate de que la clave privada tenga el prefijo `0x`
- Verifica que no haya espacios extra

### Error: "Contract verification failed"

**Problema**: La verificación automática falló.

**Solución**:
- Usa la verificación manual (ver arriba)
- Asegúrate de que los parámetros del constructor sean correctos
- Verifica que el compilador y optimizador coincidan

### Error: "Nonce too high"

**Problema**: El nonce de tu cuenta está desincronizado.

**Solución**:
```bash
# Verificar nonce actual
cast nonce <TU_DIRECCION> --rpc-url $SEPOLIA_RPC_URL

# Si es necesario, espera a que se procesen transacciones pendientes
```

### Error: "RPC rate limit exceeded"

**Problema**: Has excedido el límite de requests del RPC.

**Solución**:
- Espera unos minutos
- Usa un RPC diferente
- Considera usar un RPC pagado para producción

---

## 📊 Verificar Deployment Exitoso

Después del deployment, deberías ver algo como:

```
✅ KipuBankV3 deployed at: 0x...
✅ Bank Cap: 1000000000000
✅ Max Withdrawal Per Tx: 10000000000
✅ Admin: 0x...
```

Guarda la dirección del contrato para futuras interacciones.

---

## 🔗 Próximos Pasos

Una vez desplegado:

1. **Verifica el contrato en Etherscan**
2. **Prueba las funciones principales**:
   - `depositEth()` - Depositar ETH
   - `depositToken()` - Depositar tokens ERC20
   - `withdrawUsdc()` - Retirar USDC
3. **Interactúa con el contrato** usando `cast` o una interfaz web

---

## 🛡️ Seguridad

⚠️ **IMPORTANTE**: Este contrato es para **propósitos educativos**. 

- ❌ **NO** uses en mainnet sin una auditoría profesional
- ❌ **NO** uses claves privadas de mainnet
- ✅ **SÍ** usa solo testnets para pruebas
- ✅ **SÍ** verifica el código antes de usar

---

## 📚 Recursos Adicionales

- [Foundry Book](https://book.getfoundry.sh/)
- [Sepolia Faucet](https://sepoliafaucet.com/)
- [Etherscan Sepolia](https://sepolia.etherscan.io/)
- [Uniswap V2 Docs](https://docs.uniswap.org/contracts/v2/overview)

---

## 💡 Tips

1. **Guarda la dirección del contrato** en un archivo separado
2. **Documenta los parámetros** usados en el deployment
3. **Verifica el contrato** en Etherscan para transparencia
4. **Prueba todas las funciones** antes de considerar el deployment exitoso

