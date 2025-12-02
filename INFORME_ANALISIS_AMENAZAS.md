# Informe de Análisis de Amenazas - KipuBankV3

**Contract:** KipuBank  
**Version:** 3.1.0  

---

## Tabla de Contenidos

1. [Resumen Ejecutivo](#resumen-ejecutivo)
2. [Resumen Breve del Protocolo](#resumen-breve-del-protocolo)
3. [Evaluación de Madurez del Protocolo](#evaluación-de-madurez-del-protocolo)
4. [Vectores de Ataque y Modelo de Amenazas](#vectores-de-ataque-y-modelo-de-amenazas)
5. [Especificación de Invariantes](#especificación-de-invariantes)
6. [Impacto de la Violación de Invariantes](#impacto-de-la-violación-de-invariantes)
7. [Recomendaciones](#recomendaciones)
8. [Conclusión y Próximos Pasos](#conclusión-y-próximos-pasos)

---

## Resumen Ejecutivo

Este informe presenta un análisis exhaustivo de amenazas y vulnerabilidades potenciales del contrato inteligente **KipuBankV3**, un sistema bancario DeFi que permite depósitos multi-token con conversión automática a USDC mediante Uniswap V2.

El análisis identifica **3 vectores de ataque críticos**, **3 invariantes fundamentales** del protocolo, y proporciona recomendaciones específicas para fortalecer la seguridad antes del despliegue en mainnet.

**Estado General:** El contrato implementa buenas prácticas de seguridad (ReentrancyGuard, AccessControl, SafeERC20), pero requiere mejoras en validación de invariantes, pruebas de fuzzing avanzadas, y documentación de seguridad antes de considerar el despliegue en producción.

---

## Resumen Breve del Protocolo

### Funcionalidad Principal

**KipuBankV3** es un contrato bancario descentralizado que permite a los usuarios:

1. **Depositar múltiples tipos de activos:**
   - ETH nativo (vía `depositEth()` o `receive()`)
   - Tokens ERC20 (vía `depositToken()`)
   - USDC directo (sin swap)

2. **Conversión automática a USDC:**
   - Todos los depósitos se convierten a USDC (6 decimales) como unidad de cuenta interna
   - Integración con Uniswap V2 Router para swaps automáticos
   - Protección contra slippage (0.5% de tolerancia)

3. **Retiros de USDC:**
   - Los usuarios pueden retirar su balance en USDC
   - Límite máximo por transacción configurable (`i_maxWithdrawalPerTx`)

### Componentes Clave

- **Control de Acceso:** Sistema de roles (ADMIN_ROLE, OPERATOR_ROLE) usando OpenZeppelin AccessControl
- **Protección contra Reentrancy:** ReentrancyGuard en todas las funciones críticas
- **Límite de Capacidad:** Bank cap (`i_bankCap`) que limita el total de fondos
- **Mecanismo de Pausa:** Función `pause()` para detener operaciones en emergencias
- **Validación de Pares:** Verificación de existencia de pares Uniswap V2 antes de aceptar tokens

### Flujo de Operación

```
Usuario → Deposita Token/ETH 
    → Contrato valida par Uniswap (si aplica)
    → Swap a USDC vía Uniswap V2 Router
    → Verifica bank cap
    → Acredita balance en USDC al usuario
    → Emite evento KipuBank_Deposit
```

```
Usuario → Solicita retiro USDC
    → Verifica balance suficiente
    → Verifica límite por transacción
    → Actualiza estado (checks-effects-interactions)
    → Transfiere USDC al usuario
    → Emite evento KipuBank_Withdraw
```

---

## Evaluación de Madurez del Protocolo

### 1. Cobertura de Tests

**Estado Actual:** ✅ **Buena**

- **38 tests** implementados con 100% de éxito
- Cobertura de funciones principales:
  - Constructor y validaciones
  - Depósitos (ETH, tokens, USDC directo)
  - Retiros con validaciones
  - Funciones administrativas
  - Control de acceso
  - Casos límite y errores

**Debilidades Identificadas:**

- ❌ **Falta cobertura de invariantes:** No hay tests específicos que validen invariantes del protocolo
- ❌ **Fuzzing limitado:** Solo 2 tests de fuzzing básicos (`testFuzzDepositEth`, `testFuzzWithdrawUsdc`)
- ❌ **Falta testing de integración con Uniswap real:** Los tests usan mocks, no validan comportamiento con Uniswap V2 real
- ❌ **No hay tests de invariantes con verificación formal**

**Recomendación:** Implementar suite de tests de invariantes usando Foundry invariant testing y verificación formal.

### 2. Métodos de Testing

**Estado Actual:** ⚠️ **Básico**

**Métodos Implementados:**
- ✅ Unit tests con Foundry
- ✅ Tests de integración básicos
- ✅ Fuzzing básico (2 tests)
- ✅ Tests de eventos

**Métodos Faltantes:**
- ❌ **Invariant Testing:** No hay tests que validen propiedades invariantes del protocolo
- ❌ **Verificación Formal:** No se utiliza verificación formal para validar lógica crítica
- ❌ **Fuzzing Avanzado:** Fuzzing limitado a casos simples, falta fuzzing de invariantes
- ❌ **Tests de Integración con Protocolos Reales:** Dependencia exclusiva de mocks
- ❌ **Property-Based Testing:** No hay tests basados en propiedades del protocolo

**Recomendación:** Implementar invariant testing con Foundry y considerar herramientas de verificación formal como Certora o Slither.

### 3. Documentación

**Estado Actual:** ✅ **Buena para desarrollo, ⚠️ Insuficiente para auditoría**

**Documentación Existente:**
- ✅ README.md completo con instrucciones de uso
- ✅ NatSpec comments en el contrato
- ✅ DEPLOYMENT.md con guía de despliegue
- ✅ Comentarios inline en código

**Documentación Faltante:**
- ❌ **Documentación de Seguridad:** No hay documento específico sobre consideraciones de seguridad
- ❌ **Documentación de Invariantes:** No hay documentación explícita de las invariantes del protocolo
- ❌ **Modelo de Amenazas:** No hay documentación formal de vectores de ataque considerados
- ❌ **Especificación Formal:** Falta especificación formal del comportamiento esperado
- ❌ **Documentación de Roles y Permisos:** No hay documentación detallada de qué puede hacer cada rol

**Recomendación:** Crear documentación de seguridad, invariantes, y modelo de amenazas antes de la auditoría.

### 4. Roles y Poderes de los Actores

**Estado Actual:** ⚠️ **Implementado pero no documentado**

**Roles Definidos:**

1. **DEFAULT_ADMIN_ROLE:**
   - Poder: Control total del sistema de roles
   - Riesgo: ⚠️ **ALTO** - Puede modificar cualquier rol

2. **ADMIN_ROLE:**
   - Funciones disponibles:
     - `pause()` - Pausar el contrato
     - `unpause()` - Reanudar operaciones
     - `emergencyWithdraw()` - Retirar cualquier token del contrato
   - Riesgo: ⚠️ **CRÍTICO** - `emergencyWithdraw` puede drenar fondos sin restricciones

3. **OPERATOR_ROLE:**
   - Funciones disponibles: **NINGUNA actualmente**
   - Riesgo: ⚠️ **BAJO** - Rol definido pero no utilizado

**Problemas Identificados:**

- ❌ **Falta timelock:** Las funciones administrativas no tienen delay, permitiendo cambios instantáneos
- ❌ **emergencyWithdraw sin validaciones:** No hay límites ni validaciones en `emergencyWithdraw`
- ❌ **Falta multisig:** No hay mecanismo de múltiples firmas para operaciones críticas
- ❌ **Rol OPERATOR no utilizado:** Rol definido pero sin propósito claro

**Recomendación:** 
- Implementar timelock para funciones administrativas críticas
- Agregar validaciones a `emergencyWithdraw` (límites, eventos, justificación)
- Considerar multisig para ADMIN_ROLE en producción

### 5. Invariantes

**Estado Actual:** ❌ **NO IDENTIFICADAS FORMALMENTE**

**Problema Crítico:** Aunque el código implementa lógica que mantiene ciertas propiedades, **no hay documentación ni tests que validen explícitamente las invariantes del protocolo**.

**Invariantes Implícitas (identificadas en este análisis):**
- Ver sección [Especificación de Invariantes](#especificación-de-invariantes)

**Recomendación:** Documentar e implementar tests de invariantes antes de la auditoría.

---

## Vectores de Ataque y Modelo de Amenazas

### Metodología de Análisis

Este análisis sigue la **perspectiva del exploiter** (ver módulo 05, lección 01-03), identificando cómo el protocolo **no debería funcionar** y qué limitaciones deberían existir.

### Vector de Ataque 1: Manipulación de Precios en Uniswap V2 (Price Oracle Manipulation)

**Categoría:** SC02:2025 - Manipulación de Oráculos de Precio  
**Severidad:** 🔴 **ALTA**  
**Probabilidad:** ⚠️ **MEDIA-ALTA**

#### Descripción del Ataque

El contrato depende de Uniswap V2 para obtener precios de tokens y ejecutar swaps. Un atacante con suficiente capital puede:

1. **Manipular el precio de un token** en Uniswap V2 mediante:
   - Flash loans para crear desequilibrios temporales en el pool
   - Swaps grandes que afecten el precio momentáneamente
   - Coordinación de múltiples transacciones en el mismo bloque

2. **Explotar el precio manipulado:**
   - Depositar tokens cuando el precio está inflado artificialmente
   - Obtener más USDC de lo que debería recibir
   - El precio se normaliza después, pero el atacante ya recibió crédito excesivo

#### Ejemplo de Escenario

```
Estado inicial del pool Token/USDC:
- 100,000 Token
- 1,000,000 USDC
- Precio: 1 Token = 10 USDC

Ataque:
1. Atacante toma flash loan de 1,000,000 USDC
2. Compra 90,000 Token (inflando precio a ~100 USDC por token)
3. Deposita 10,000 Token en KipuBankV3
   → Swap calcula: 10,000 * 100 = 1,000,000 USDC
   → Atacante recibe crédito de 1,000,000 USDC
4. Revierte flash loan
5. Precio vuelve a normal, pero atacante tiene crédito excesivo
```

#### Vulnerabilidades Específicas

1. **Slippage fijo (0.5%):** Insuficiente para proteger contra manipulación de precios en pools con baja liquidez
2. **Sin validación de liquidez:** El contrato no verifica la liquidez del pool antes de aceptar swaps
3. **Sin límites de precio:** No hay validación de que el precio recibido esté dentro de rangos razonables
4. **Deadline corto (5 minutos):** Permite manipulación dentro de la misma transacción

#### Impacto

- **Económico:** Pérdida de fondos del protocolo
- **Reputacional:** Pérdida de confianza de usuarios
- **Operacional:** Posible insolvencia del protocolo

#### Mitigaciones Actuales

- ✅ Slippage tolerance (0.5%)
- ✅ Deadline en swaps (5 minutos)
- ❌ **FALTA:** Validación de liquidez mínima
- ❌ **FALTA:** Límites de precio razonables
- ❌ **FALTA:** Integración con oráculos de precio externos (Chainlink)

#### Recomendaciones

1. Implementar validación de liquidez mínima antes de aceptar swaps
2. Agregar límites de precio (mínimo/máximo) basados en oráculos externos
3. Considerar usar agregadores de precio (Chainlink) para validar precios de Uniswap
4. Aumentar slippage tolerance para tokens con baja liquidez
5. Implementar límites de tamaño de swap basados en liquidez del pool

---

### Vector de Ataque 2: Abuso de emergencyWithdraw por Administrador Malicioso

**Categoría:** SC01:2025 - Vulnerabilidades de Control de Acceso  
**Severidad:** 🔴 **CRÍTICA**  
**Probabilidad:** ⚠️ **BAJA** (pero impacto devastador)

#### Descripción del Ataque

La función `emergencyWithdraw()` permite a cualquier dirección con `ADMIN_ROLE` retirar **cualquier cantidad de cualquier token** del contrato, **sin restricciones ni validaciones**.

#### Escenario de Ataque

```
1. Administrador comprometido (clave privada robada, cuenta hackeada, o administrador malicioso)
2. Llama emergencyWithdraw(address(usdc), 1_000_000e6, attackerAddress)
3. Drena todos los fondos del contrato
4. Usuarios legítimos no pueden retirar sus fondos
```

#### Vulnerabilidades Específicas

1. **Sin timelock:** El retiro es instantáneo, sin período de espera
2. **Sin límites:** No hay límite en la cantidad que se puede retirar
3. **Sin validación de destino:** No valida que el destino sea seguro
4. **Sin multisig:** Una sola clave privada puede ejecutar la función
5. **Sin eventos de auditoría suficientes:** Aunque emite evento, no hay tracking de patrones sospechosos

#### Impacto

- **Económico:** 🔴 **PÉRDIDA TOTAL DE FONDOS**
- **Reputacional:** 🔴 **PÉRDIDA COMPLETA DE CONFIANZA**
- **Legal:** Posibles implicaciones legales

#### Mitigaciones Actuales

- ✅ Evento emitido (`KipuBank_EmergencyWithdraw`)
- ❌ **FALTA:** Timelock
- ❌ **FALTA:** Límites de cantidad
- ❌ **FALTA:** Multisig
- ❌ **FALTA:** Validación de destino
- ❌ **FALTA:** Mecanismo de pausa automática después de emergency withdraw

#### Recomendaciones

1. **Implementar timelock:** Requerir delay de 24-48 horas antes de ejecutar emergency withdraw
2. **Agregar límites:** Limitar cantidad máxima por retiro de emergencia
3. **Multisig:** Requerir múltiples firmas para emergency withdraw
4. **Validación de destino:** Whitelist de direcciones seguras para retiros de emergencia
5. **Pausa automática:** Pausar el contrato automáticamente después de un emergency withdraw
6. **Mejorar eventos:** Incluir más información de contexto en eventos

---

### Vector de Ataque 3: Violación de Invariante de Conservación de Fondos (Balance Accounting Error)

**Categoría:** SC03:2025 - Errores de Lógica  
**Severidad:** 🔴 **ALTA**  
**Probabilidad:** ⚠️ **MEDIA**

#### Descripción del Ataque

El contrato mantiene dos sistemas de contabilidad:
1. **Balance de usuarios:** `s_balances[user]` - Balance interno en USDC
2. **Balance total del banco:** `s_currentBankBalanceUsdc` - Suma de todos los balances

**Invariante esperada:** `sum(s_balances[all_users]) == s_currentBankBalanceUsdc == balanceOf(USDC)`

#### Escenario de Ataque

**Caso 1: Donación de USDC al contrato**

```
1. Atacante envía USDC directamente al contrato (sin usar depositToken)
   → s_currentBankBalanceUsdc no se actualiza
   → s_balances no se actualiza
   → Pero balanceOf(USDC) del contrato aumenta

2. Estado resultante:
   - s_currentBankBalanceUsdc = 1,000,000 USDC
   - balanceOf(USDC) = 1,100,000 USDC (100k de donación)
   - Invariante violada: hay 100k USDC "fantasma"

3. Atacante puede explotar esto si hay lógica que dependa de la igualdad
```

**Caso 2: Error en actualización de estado durante swap fallido**

```
1. Usuario intenta depositar token
2. Token se transfiere al contrato (éxito)
3. Swap a USDC falla (slippage, falta de liquidez, etc.)
4. Estado inconsistente:
   - Token está en el contrato
   - s_balances no se actualizó (correcto)
   - s_currentBankBalanceUsdc no se actualizó (correcto)
   - PERO: El token queda atrapado en el contrato sin mecanismo de recuperación para el usuario
```

#### Vulnerabilidades Específicas

1. **Sin validación de invariantes:** No hay checks que validen que `sum(balances) == currentBankBalance`
2. **Sin protección contra donaciones:** El contrato puede recibir tokens sin actualizar estado
3. **Sin manejo de swaps fallidos:** Si swap falla después de transferir tokens, no hay rollback
4. **Sin verificación de balance real:** No compara `s_currentBankBalanceUsdc` con `balanceOf(USDC)`

#### Impacto

- **Económico:** Fondos atrapados, posible insolvencia
- **Operacional:** Usuarios no pueden retirar fondos legítimos
- **Reputacional:** Pérdida de confianza

#### Mitigaciones Actuales

- ✅ Checks-effects-interactions pattern (parcial)
- ✅ SafeERC20 para transferencias
- ❌ **FALTA:** Validación de invariantes
- ❌ **FALTA:** Protección contra donaciones
- ❌ **FALTA:** Manejo de errores en swaps

#### Recomendaciones

1. **Implementar validación de invariantes:** Función que valide `sum(balances) == currentBankBalance`
2. **Protección contra donaciones:** Revertir si se reciben tokens sin llamada a función apropiada
3. **Mejorar manejo de errores:** Rollback completo si swap falla después de transferir tokens
4. **Verificación periódica:** Función view que compare estado interno vs balance real
5. **Tests de invariantes:** Implementar tests que validen invariantes en todos los escenarios

---

## Especificación de Invariantes

### Definición de Invariante

Una **invariante** es una propiedad que debe mantenerse verdadera en **todos los estados posibles** del contrato, independientemente de las operaciones realizadas. Si una invariante se viola, el protocolo está en un estado inconsistente y potencialmente vulnerable.

### Invariante 1: Conservación de Fondos (Fund Conservation)

**Especificación Formal:**

```
Para todo estado del contrato:
    sum(s_balances[user] para todo user) == s_currentBankBalanceUsdc
    Y
    s_currentBankBalanceUsdc <= balanceOf(USDC en el contrato)
```

**Descripción en Lenguaje Natural:**

La suma de todos los balances de usuarios registrados en el contrato debe ser igual al balance total del banco registrado internamente. Además, el balance total registrado no puede exceder el balance real de USDC que el contrato posee.

**Validación:**

Esta invariante debe cumplirse:
- ✅ Después de cada depósito exitoso
- ✅ Después de cada retiro exitoso
- ✅ En cualquier momento del estado del contrato
- ✅ Antes y después de cualquier operación administrativa

**Código de Validación Sugerido:**

```solidity
function _validateFundConservation() internal view {
    // Esta función debería ser llamada en tests y posiblemente en funciones críticas
    uint256 totalUserBalances = 0;
    // Nota: En producción, esto requeriría iterar sobre todos los usuarios
    // Lo cual no es factible on-chain. Esto es para testing off-chain.
    
    require(
        s_currentBankBalanceUsdc <= IERC20(i_usdcToken).balanceOf(address(this)),
        "KipuBank: Bank balance exceeds actual USDC balance"
    );
}
```

**Puntos de Violación Potencial:**

1. **Donación directa de USDC:** Si alguien envía USDC directamente al contrato sin usar `depositToken()`, el balance real aumenta pero `s_currentBankBalanceUsdc` no.
2. **Error en actualización de estado:** Si hay un bug que no actualiza `s_currentBankBalanceUsdc` correctamente.
3. **Overflow/Underflow:** Aunque Solidity 0.8+ protege contra esto, errores de lógica podrían causar inconsistencias.

---

### Invariante 2: Límite de Capacidad del Banco (Bank Cap Invariant)

**Especificación Formal:**

```
Para todo estado del contrato:
    s_currentBankBalanceUsdc <= i_bankCap
```

**Descripción en Lenguaje Natural:**

El balance total del banco en USDC nunca puede exceder el límite máximo configurado (`i_bankCap`). Este límite es inmutable y se establece en el constructor.

**Validación:**

Esta invariante debe cumplirse:
- ✅ Después de cada depósito (validado en `_creditUsdc()`)
- ✅ En cualquier momento del estado del contrato
- ❌ **NO se valida en retiros** (no es necesario, pero podría ser útil para debugging)

**Código de Validación Actual:**

```solidity
// En _creditUsdc()
uint256 newBankBalanceUsdc = s_currentBankBalanceUsdc + usdcAmount;
if (newBankBalanceUsdc > i_bankCap) {
    revert KipuBank_ExceedsBankCap(usdcAmount, availableUsdc);
}
```

**Puntos de Violación Potencial:**

1. **Race condition:** Si dos depósitos se procesan simultáneamente (aunque ReentrancyGuard debería prevenir esto).
2. **Error en cálculo de slippage:** Si el swap retorna más USDC de lo esperado debido a manipulación de precio.
3. **Donación directa:** Si alguien envía USDC directamente, podría exceder el cap sin validación.

**Protección Actual:**

- ✅ Validación en `_creditUsdc()` antes de actualizar estado
- ❌ **FALTA:** Validación en `receive()` para donaciones de ETH que se convierten a USDC

---

### Invariante 3: No Negatividad de Balances (Non-Negative Balances)

**Especificación Formal:**

```
Para todo usuario u y para todo estado del contrato:
    s_balances[u] >= 0
    Y
    s_currentBankBalanceUsdc >= 0
```

**Descripción en Lenguaje Natural:**

Ningún usuario puede tener un balance negativo, y el balance total del banco nunca puede ser negativo. En Solidity, los `uint256` no pueden ser negativos por diseño, pero esta invariante asegura que la lógica del contrato nunca intente crear balances negativos mediante underflow.

**Validación:**

Esta invariante debe cumplirse:
- ✅ Después de cada retiro (validado con `if (amount > balance)`)
- ✅ En cualquier momento del estado del contrato
- ✅ Después de cualquier operación que modifique balances

**Código de Validación Actual:**

```solidity
// En withdrawUsdc()
uint256 balance = s_balances[msg.sender];
if (amount > balance) {
    revert KipuBank_InsufficientBalance(amount, balance);
}

// Actualización con unchecked (seguro porque ya validamos amount <= balance)
unchecked {
    s_balances[msg.sender] = balance - amount;
    s_currentBankBalanceUsdc -= amount;
}
```

**Puntos de Violación Potencial:**

1. **Underflow en operaciones unchecked:** Aunque se valida antes, un error de lógica podría permitir underflow.
2. **Error en cálculo de retiros:** Si hay un bug que permite retirar más de lo depositado.
3. **Reentrancy:** Aunque ReentrancyGuard protege, un error de implementación podría permitir retiros múltiples.

**Protección Actual:**

- ✅ Validación explícita antes de retiros
- ✅ ReentrancyGuard en `withdrawUsdc()`
- ✅ SafeERC20 para transferencias
- ✅ Solidity 0.8+ protege contra underflow automáticamente (pero unchecked lo desactiva)

**Riesgo Adicional:**

El uso de `unchecked` en la actualización de balances es seguro **solo si** la validación previa es correcta. Un error en la validación podría permitir underflow.

---

## Impacto de la Violación de Invariantes

### Violación de Invariante 1: Conservación de Fondos

**Escenarios Adversos:**

#### Escenario A: Donación Directa de USDC

**Qué ocurre:**
1. Atacante envía 100,000 USDC directamente al contrato (sin usar `depositToken()`)
2. `s_currentBankBalanceUsdc` no se actualiza (sigue siendo 1,000,000)
3. `balanceOf(USDC)` del contrato = 1,100,000 USDC
4. Invariante violada: hay 100,000 USDC "fantasma"

**Impacto:**
- ⚠️ **Insolvencia aparente:** El contrato parece tener más fondos de los registrados
- ⚠️ **Confusión en auditorías:** Los auditores verán discrepancia entre estado interno y balance real
- ⚠️ **Posible exploit futuro:** Si hay lógica que dependa de la igualdad, podría ser explotada
- ⚠️ **Problemas en retiros:** Si todos los usuarios intentan retirar, podría haber fondos insuficientes si hay un error de cálculo

**Severidad:** 🟡 **MEDIA** - No permite robo directo, pero crea inconsistencia peligrosa

#### Escenario B: Error en Actualización de Estado

**Qué ocurre:**
1. Bug en `_creditUsdc()` que no actualiza `s_currentBankBalanceUsdc` correctamente
2. Usuario deposita 10,000 USDC
3. `s_balances[user]` se actualiza (+10,000)
4. `s_currentBankBalanceUsdc` NO se actualiza (bug)
5. Invariante violada: `sum(balances) > currentBankBalance`

**Impacto:**
- 🔴 **Insolvencia real:** El contrato puede permitir retiros que exceden los fondos reales
- 🔴 **Pérdida de fondos:** Usuarios podrían retirar más de lo que el contrato tiene
- 🔴 **Colapso del protocolo:** El protocolo se vuelve insolvente

**Severidad:** 🔴 **CRÍTICA** - Permite robo directo de fondos

---

### Violación de Invariante 2: Límite de Capacidad del Banco

**Escenarios Adversos:**

#### Escenario A: Exceso de Capacidad por Manipulación de Precio

**Qué ocurre:**
1. Atacante manipula precio de token en Uniswap (ver Vector de Ataque 1)
2. Deposita token cuando precio está inflado
3. Swap retorna más USDC de lo esperado
4. `s_currentBankBalanceUsdc` excede `i_bankCap`
5. Invariante violada

**Impacto:**
- ⚠️ **Violación de diseño:** El protocolo excede su capacidad diseñada
- ⚠️ **Riesgo operacional:** Puede causar problemas en lógica que asume respeto del cap
- ⚠️ **Pérdida de control:** El protocolo pierde control sobre su capacidad máxima

**Severidad:** 🟡 **MEDIA-ALTA** - Aunque no permite robo directo, viola la integridad del diseño

#### Escenario B: Donación Directa Excede Cap

**Qué ocurre:**
1. Alguien envía USDC directamente al contrato
2. El balance real excede `i_bankCap`
3. Pero `s_currentBankBalanceUsdc` no se actualiza
4. Invariante violada (balance real > cap, aunque estado interno respeta cap)

**Impacto:**
- ⚠️ **Inconsistencia:** Diferencia entre estado interno y realidad
- ⚠️ **Problemas en auditorías:** Confusión sobre el estado real del protocolo

**Severidad:** 🟡 **BAJA-MEDIA** - Principalmente un problema de consistencia

---

### Violación de Invariante 3: No Negatividad de Balances

**Escenarios Adversos:**

#### Escenario A: Underflow en Retiro

**Qué ocurre:**
1. Bug en validación de `withdrawUsdc()` permite retirar más de lo depositado
2. Usuario con balance 1000 intenta retirar 2000
3. Validación falla (debería revertir, pero hay bug)
4. `s_balances[user] = 1000 - 2000` → Underflow (en Solidity 0.7 o con unchecked mal usado)
5. Balance se convierte en número enorme (wrap around)
6. Invariante violada

**Impacto:**
- 🔴 **Exploit directo:** Usuario puede retirar fondos ilimitados
- 🔴 **Colapso del protocolo:** Pérdida total de fondos
- 🔴 **Insolvencia:** El protocolo no puede cumplir con retiros legítimos

**Severidad:** 🔴 **CRÍTICA** - Permite robo directo

#### Escenario B: Error en Cálculo de Depósitos

**Qué ocurre:**
1. Bug en `_creditUsdc()` que resta en lugar de sumar
2. Usuario deposita 1000 USDC
3. `s_balances[user] -= 1000` (error, debería ser +=)
4. Si balance era 0, intenta underflow
5. En Solidity 0.8+, revertiría, pero en versiones anteriores o con unchecked, causaría wrap around

**Impacto:**
- 🔴 **Pérdida de fondos del usuario:** El usuario pierde sus fondos
- 🔴 **Insolvencia:** El protocolo no puede devolver fondos depositados

**Severidad:** 🔴 **CRÍTICA** - Pérdida directa de fondos

**Nota:** Solidity 0.8.30 (versión usada) protege contra underflow automáticamente, pero el uso de `unchecked` desactiva esta protección. Es crítico asegurar que todas las operaciones dentro de `unchecked` sean seguras.

---

## Recomendaciones

### Recomendación 1: Implementar Validación de Invariantes

**Prioridad:** 🔴 **ALTA**

**Acción:** Crear función de validación de invariantes y tests que la ejecuten en cada operación.

**Implementación Sugerida:**

```solidity
// En tests (Foundry invariant testing)
function invariant_fundConservation() public view {
    // Validar que sum(balances) == currentBankBalance
    // Nota: En producción, esto requiere tracking de usuarios
    // Para tests, podemos validar que currentBankBalance <= actual USDC balance
    uint256 actualBalance = IERC20(i_usdcToken).balanceOf(address(bank));
    (,, uint256 currentBankBalanceUsdc,,,) = bank.getBankState();
    assert(currentBankBalanceUsdc <= actualBalance);
}

function invariant_bankCap() public view {
    (,, uint256 currentBankBalanceUsdc, uint256 bankCap,,) = bank.getBankState();
    assert(currentBankBalanceUsdc <= bankCap);
}

function invariant_nonNegativeBalances() public view {
    // Validar que ningún usuario tiene balance negativo
    // Esto es automático con uint256, pero podemos validar lógica
    address user = address(0x123); // Usuario de test
    uint256 balance = bank.getBalance(user);
    assert(balance >= 0); // Siempre true para uint256, pero documenta la intención
}
```

**Tests de Invariantes con Foundry:**

```solidity
// test/invariants/KipuBankV3Invariants.t.sol
contract KipuBankV3Invariants is Test {
    KipuBankV3 public bank;
    
    function invariant_fundConservation() public view {
        uint256 actualBalance = IERC20(bank.i_usdcToken()).balanceOf(address(bank));
        (,, uint256 currentBankBalanceUsdc,,,) = bank.getBankState();
        assert(currentBankBalanceUsdc <= actualBalance);
    }
    
    function invariant_bankCap() public view {
        (,, uint256 currentBankBalanceUsdc, uint256 bankCap,,) = bank.getBankState();
        assert(currentBankBalanceUsdc <= bankCap);
    }
}
```

**Ejecutar con Foundry:**

```bash
forge test --invariant
```

---

### Recomendación 2: Protección contra Manipulación de Precios

**Prioridad:** 🔴 **ALTA**

**Acciones:**

1. **Validar liquidez mínima antes de swaps:**
```solidity
function _validateLiquidity(address token) internal view {
    address pair = i_uniswapFactory.getPair(token, i_usdcToken);
    require(pair != address(0), "KipuBank: No pair exists");
    
    // Obtener reservas del pair (requiere interfaz de Uniswap V2 Pair)
    (uint112 reserve0, uint112 reserve1,) = IUniswapV2Pair(pair).getReserves();
    uint256 minLiquidity = 10_000e6; // Mínimo 10k USDC de liquidez
    
    // Determinar cuál reserva es USDC
    address token0 = IUniswapV2Pair(pair).token0();
    uint256 usdcReserve = (token0 == i_usdcToken) ? reserve0 : reserve1;
    
    require(usdcReserve >= minLiquidity, "KipuBank: Insufficient liquidity");
}
```

2. **Integrar oráculo de precio (Chainlink) para validación:**
```solidity
// Comparar precio de Uniswap con precio de Chainlink
uint256 uniswapPrice = _getUniswapPrice(token, amount);
uint256 chainlinkPrice = _getChainlinkPrice(token, amount);
uint256 priceDeviation = (uniswapPrice > chainlinkPrice) 
    ? ((uniswapPrice - chainlinkPrice) * 10000) / chainlinkPrice
    : ((chainlinkPrice - uniswapPrice) * 10000) / chainlinkPrice;
    
require(priceDeviation <= 500, "KipuBank: Price deviation too high"); // 5% max deviation
```

3. **Aumentar slippage tolerance dinámicamente:**
```solidity
// Slippage más alto para tokens con menor liquidez
uint256 liquidity = _getLiquidity(token);
uint256 slippageBps = liquidity < 100_000e6 ? 100 : 50; // 1% si baja liquidez, 0.5% si alta
```

---

### Recomendación 3: Mejorar Seguridad de emergencyWithdraw

**Prioridad:** 🔴 **CRÍTICA**

**Acciones:**

1. **Implementar timelock:**
```solidity
mapping(bytes32 => uint256) private s_emergencyWithdrawTimelock;

function requestEmergencyWithdraw(
    address token,
    uint256 amount,
    address to
) external onlyRole(ADMIN_ROLE) {
    bytes32 requestId = keccak256(abi.encodePacked(token, amount, to, block.timestamp));
    s_emergencyWithdrawTimelock[requestId] = block.timestamp + 48 hours;
    emit KipuBank_EmergencyWithdrawRequested(requestId, token, amount, to);
}

function executeEmergencyWithdraw(
    bytes32 requestId,
    address token,
    uint256 amount,
    address to
) external onlyRole(ADMIN_ROLE) {
    require(
        s_emergencyWithdrawTimelock[requestId] != 0,
        "KipuBank: Request not found"
    );
    require(
        block.timestamp >= s_emergencyWithdrawTimelock[requestId],
        "KipuBank: Timelock not expired"
    );
    
    // Ejecutar retiro
    _executeEmergencyWithdraw(token, amount, to);
    delete s_emergencyWithdrawTimelock[requestId];
}
```

2. **Agregar límites:**
```solidity
uint256 public constant MAX_EMERGENCY_WITHDRAW = 100_000e6; // 100k USDC máximo

function emergencyWithdraw(...) external onlyRole(ADMIN_ROLE) {
    require(amount <= MAX_EMERGENCY_WITHDRAW, "KipuBank: Exceeds max emergency withdraw");
    // ...
}
```

3. **Validar destino:**
```solidity
mapping(address => bool) public s_approvedEmergencyDestinations;

function emergencyWithdraw(...) external onlyRole(ADMIN_ROLE) {
    require(
        s_approvedEmergencyDestinations[to] || to == msg.sender,
        "KipuBank: Invalid destination"
    );
    // ...
}
```

4. **Pausa automática:**
```solidity
function emergencyWithdraw(...) external onlyRole(ADMIN_ROLE) {
    // ... ejecutar retiro ...
    s_paused = true; // Pausar automáticamente después de emergency withdraw
    emit KipuBank_Paused(msg.sender);
}
```

---

### Recomendación 4: Protección contra Donaciones Directas

**Prioridad:** 🟡 **MEDIA**

**Acción:** Revertir transferencias directas de tokens no esperadas.

**Implementación:**

```solidity
// En el contrato, agregar protección en receive() y validar en depositToken()

receive() external payable {
    // Permitir ETH (se convierte a USDC)
    // Pero validar que no sea una donación excesiva
    if (msg.value > 0 && !s_paused) {
        uint256 usdcReceived = _swapEthToUsdc(msg.value);
        _creditUsdc(msg.sender, usdcReceived);
        emit KipuBank_Deposit(msg.sender, NATIVE_TOKEN, msg.value, usdcReceived, s_balances[msg.sender]);
    }
}

// Para tokens ERC20, no hay receive() automático, pero podemos agregar:
function onERC20Received(address, address, uint256, bytes calldata) external returns (bytes4) {
    revert("KipuBank: Use depositToken() to deposit tokens");
}
```

**Nota:** Esto requiere que el token implemente `ERC777` o similar. Para `ERC20` estándar, no hay callback automático, pero podemos documentar que las donaciones directas no se contabilizan.

---

### Recomendación 5: Mejorar Cobertura de Tests

**Prioridad:** 🔴 **ALTA**

**Acciones:**

1. **Implementar invariant testing con Foundry:**
   - Crear `test/invariants/KipuBankV3Invariants.t.sol`
   - Ejecutar `forge test --invariant` en CI/CD

2. **Agregar fuzzing avanzado:**
   - Fuzzing de invariantes
   - Fuzzing de secuencias de operaciones
   - Fuzzing de edge cases

3. **Tests de integración con Uniswap real:**
   - Fork de mainnet/testnet para tests
   - Validar comportamiento con pools reales

4. **Property-based testing:**
   - Tests que validen propiedades matemáticas del protocolo

---

### Recomendación 6: Documentación de Seguridad

**Prioridad:** 🟡 **MEDIA**

**Acciones:**

1. Crear `SECURITY.md` con:
   - Modelo de amenazas
   - Invariantes documentadas
   - Procedimientos de emergencia
   - Contacto de seguridad

2. Documentar roles y permisos:
   - Qué puede hacer cada rol
   - Procedimientos para cambios de roles
   - Política de multisig

3. Especificación formal:
   - Documentar comportamiento esperado de cada función
   - Especificar pre-condiciones y post-condiciones

---

## Conclusión y Próximos Pasos

### Estado Actual del Protocolo

**KipuBankV3** es un contrato bien estructurado que implementa muchas mejores prácticas de seguridad:
- ✅ ReentrancyGuard en funciones críticas
- ✅ AccessControl para gestión de permisos
- ✅ SafeERC20 para transferencias seguras
- ✅ Validaciones de entrada
- ✅ Mecanismo de pausa
- ✅ Tests básicos completos

Sin embargo, **NO está listo para producción** sin las mejoras identificadas en este análisis.

### Pasos Críticos Antes de Auditoría

#### Fase 1: Correcciones de Seguridad (Prioridad ALTA) 🔴

1. **Implementar validación de invariantes:**
   - Crear tests de invariantes con Foundry
   - Validar invariantes en cada operación crítica

2. **Mejorar seguridad de emergencyWithdraw:**
   - Implementar timelock (48 horas mínimo)
   - Agregar límites de cantidad
   - Considerar multisig

3. **Protección contra manipulación de precios:**
   - Validar liquidez mínima
   - Integrar oráculo de precio (Chainlink) para validación
   - Aumentar slippage para tokens de baja liquidez

**Tiempo estimado:** 2-3 semanas

#### Fase 2: Mejoras de Testing (Prioridad ALTA) 🔴

1. **Invariant testing:**
   - Implementar suite completa de tests de invariantes
   - Ejecutar en CI/CD

2. **Fuzzing avanzado:**
   - Fuzzing de invariantes
   - Fuzzing de secuencias complejas

3. **Tests de integración:**
   - Tests con Uniswap V2 real (fork)
   - Validar comportamiento en condiciones reales

**Tiempo estimado:** 1-2 semanas

#### Fase 3: Documentación (Prioridad MEDIA) 🟡

1. **Documentación de seguridad:**
   - SECURITY.md
   - Modelo de amenazas formal
   - Documentación de invariantes

2. **Especificación formal:**
   - Pre/post condiciones de funciones
   - Comportamiento esperado documentado

**Tiempo estimado:** 1 semana

#### Fase 4: Auditoría Externa

Una vez completadas las fases 1-3:

1. **Seleccionar auditor:**
   - Firmas reconocidas (Trail of Bits, OpenZeppelin, Consensys Diligence)
   - O auditores independientes con experiencia en DeFi

2. **Preparar materiales:**
   - Código documentado
   - Tests completos
   - Este informe de análisis de amenazas

3. **Auditoría:**
   - Típicamente 2-4 semanas
   - Revisión de código
   - Tests de penetración
   - Validación de invariantes

4. **Corrección de hallazgos:**
   - Implementar recomendaciones del auditor
   - Re-tests
   - Segunda ronda de auditoría si es necesario

**Tiempo estimado:** 1-2 meses

#### Fase 5: Despliegue Gradual

1. **Testnet extensivo:**
   - Desplegar en múltiples testnets
   - Pruebas de carga
   - Monitoreo de métricas

2. **Bug bounty program (opcional pero recomendado):**
   - Programa público de recompensas
   - Incentivar descubrimiento de vulnerabilidades

3. **Despliegue en mainnet:**
   - Límites iniciales bajos
   - Monitoreo intensivo
   - Escalamiento gradual

**Tiempo estimado:** 1-2 meses

### Tiempo Total Estimado hasta Mainnet

**Mínimo:** 3-4 meses  
**Recomendado:** 4-6 meses (con bug bounty y despliegue gradual)

### Consideraciones Finales

Este análisis de amenazas es un **primer paso crítico** en el proceso de preparación para producción. Sin embargo, **NO reemplaza una auditoría profesional**. Incluso después de implementar todas las recomendaciones, es esencial:

1. ✅ **Auditoría externa profesional** antes de cualquier despliegue en mainnet
2. ✅ **Bug bounty program** para descubrir vulnerabilidades adicionales
3. ✅ **Monitoreo continuo** después del despliegue
4. ✅ **Plan de respuesta a incidentes** documentado

### Mentalidad de Seguridad

Como se menciona en las lecciones del módulo 05, la seguridad en Web3 es un **proceso continuo**, no un estado final. Los protocolos deben:

- 🔄 **Evolucionar constantemente** con nuevas amenazas
- 🔄 **Aprender de incidentes** del ecosistema
- 🔄 **Mantener documentación actualizada**
- 🔄 **Realizar auditorías periódicas** incluso después del despliegue

**KipuBankV3** tiene una base sólida, pero requiere el trabajo identificado en este informe para alcanzar el nivel de madurez necesario para producción.

---

## Apéndices

### A. Glosario de Términos

- **Invariante:** Propiedad que debe mantenerse verdadera en todos los estados del contrato
- **Slippage:** Diferencia entre precio esperado y precio real de un swap
- **Timelock:** Período de espera obligatorio antes de ejecutar una acción administrativa
- **Multisig:** Mecanismo que requiere múltiples firmas para ejecutar una acción
- **Reentrancy:** Ataque donde un contrato malicioso llama repetidamente una función antes de que se actualice el estado

### B. Referencias

- [OWASP Top 10 Smart Contract Security Risks 2025](https://owasp.org/www-project-top-10-smart-contract-security-risks/)
- [OpenZeppelin Security Best Practices](https://docs.openzeppelin.com/contracts/security)
- [Foundry Invariant Testing](https://book.getfoundry.sh/forge/invariant-testing)
- [Uniswap V2 Documentation](https://docs.uniswap.org/protocol/V2/introduction)
- ETH Kipu - Módulo 05: Preparación para Auditorías

### C. Historial de Versiones

| Versión | Fecha | Cambios |
|---------|-------|---------|
| 1.0 | 2025 | Versión inicial del informe |



