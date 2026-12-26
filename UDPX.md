# UDPX: transporte UDP en el puerto 1707

## Instalar o actualizar

En una instalación nueva o existente, abre el menú `menu` y entra a **Control de servicios → Instalar / administrar UDPx**. También puedes ejecutar:

```bash
bash ./udpx-manage.sh install
```

El instalador configura el servidor UDPX/UDPA de JotchuaST en UDP 1707 y lo conecta al servicio OpenVPN existente en `127.0.0.1:1194/UDP`. Conserva la clave del servidor, las cuentas, la PKI y el backend OpenVPN. No ejecuta el instalador completo de JotchuaST, porque ese instalador crearía otra instancia de OpenVPN y reglas de red independientes.

El puerto 1707 queda reservado para UDPX y excluido del rango de SocksIP. SocksIP usa UDP 1195–1706 y 1708–3999. Permite UDP 1707 en el firewall del proveedor y del host si la política de entrada lo requiere. El gestor no modifica esas reglas de entrada.

En instalaciones anteriores, el comando de instalación actualiza el relay y migra el listener al puerto 1707. Crea un respaldo protegido y conserva la identidad X25519. Si la migración falla, restaura el estado anterior. Una migración ya iniciada debe revertirse antes de volver a actualizar.

## Menú de administración

El menú de UDPX permite:

1. Instalar o actualizar el relay.
2. Auditar servicio, clave, backend y puerto 1707.
3. Mostrar los datos públicos que se ingresan en Gen.
4. Desinstalar UDPX. Si existe una reserva de puerto administrada, primero hay que revertir esa migración.

Comandos disponibles:

```bash
bash ./udpx-1707.sh audit
bash ./udpx-manage.sh details
# Para revertir una migración, usa la ruta exacta del respaldo que informó el instalador:
bash ./udpx-1707.sh rollback RUTA_DEL_RESPALDO
```

Un `git pull` no modifica por sí solo un servicio instalado; ejecuta la instalación para aplicar una actualización. El servicio se habilita para iniciar al arrancar el VPS.

## Configuración de Gen

El modo UDPX envuelve una conexión OpenVPN existente. En Gen usa `OpenVPNMode=7`, el puerto UDPX indicado por el gestor (1707), la clave pública del servidor y el modo `secure` o `fast`. La cuenta y el perfil OpenVPN siguen proporcionando la autenticación; este proyecto no genera un perfil UDPX sin usuario y contraseña. La verificación TLS de OpenVPN también sigue activa.

La implementación parte del commit `c9eaf233b065c2f41dc63d34476b46477d06032e` del repositorio JotchuaST UDPX. Se tradujeron al español los mensajes, registros y ayudas de línea de comandos; el comportamiento del protocolo se mantiene y el gestor verifica la suma SHA-256 de esta versión localizada. El protocolo usa un saludo de cliente de 65 bytes: `0x01` para modo seguro o `0x03` para modo rápido, seguido por claves públicas X25519 estática y efímera. La respuesta del servidor tiene 80 bytes: tipo `0x02`, identificador de sesión de 4 bytes, clave efímera de 32 bytes y 43 bytes de relleno. Los paquetes de datos comienzan con `0x10`. El modo seguro cifra con ChaCha20-Poly1305; el modo rápido envía la carga sin cifrado UDPX adicional.

El handshake anterior de ENG (`confirmed-v1`) no es compatible con el protocolo UDPX/UDPA de JotchuaST. Las aplicaciones cliente deben implementar este protocolo y usar el puerto y la clave pública actuales.

## Límites y verificación

El listener actual es IPv4. Reiniciar el relay termina las sesiones activas y los clientes deben reconectarse. El modo rápido no cifra la capa UDPX. La auditoría comprueba propiedad del listener, integridad de los archivos administrados, servicio y backend. No demuestra por sí sola que una cuenta pueda iniciar sesión, navegar o conectarse desde todos los operadores móviles; esas verificaciones requieren una prueba real desde la aplicación.

Los resultados históricos de VPS y clientes que aparecen en el registro de trabajo son observaciones acotadas, no una garantía de disponibilidad para cada operador ni de persistencia después de cualquier reinicio.
