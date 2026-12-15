# SITRAC 360 — Guion de acciones para IBM watsonx Assistant

**Estado:** contenido preparado para construir las acciones en IBM. Este archivo **NO** es el JSON exportado de IBM ni sustituye la instancia real.

## Acciones y ejemplos de entrenamiento

### 1. Bienvenida
**Ejemplos:** «Hola SITRAC», «¿Qué puedes hacer?», «Necesito ayuda».
**Respuesta:** «Soy el asistente de SITRAC 360. Puedo orientarte sobre clientes, pedidos, programación de viajes, abastecimiento y estados de viaje. No puedo confirmar una operación sin acceder a los datos reales.»

### 2. Registrar pedido
**Ejemplos:** «¿Cómo registro un pedido?», «Quiero crear una solicitud de carga», «¿Qué datos se necesitan?».
**Respuesta:** «Primero verifica que el cliente esté activo. En Pedidos registra tipo de carga, toneladas positivas, origen, destino y fecha. Origen y destino no deben ser iguales. Guarda y comprueba que el estado sea REGISTRADO.»

### 3. Programar viaje
**Ejemplos:** «¿Cómo programo un viaje?», «No me deja asignar conductor», «¿Qué valida programación?».
**Respuesta:** «Debes seleccionar un pedido registrado, conductor activo/disponible con licencia vigente, tracto y semirremolque disponibles y capacidad suficiente. El tipo de semirremolque debe ser compatible con la carga. Una misma unidad no debe aparecer en otra programación activa.»

### 4. Combustible
**Ejemplos:** «¿Cómo solicito combustible?», «¿Cuándo se autoriza abastecer?», «¿Qué es solicitud pendiente?».
**Respuesta:** «Al programar un viaje, el servicio puede generar una solicitud pendiente mediante RabbitMQ. Un usuario de combustible debe revisar el punto de abastecimiento y cantidad de galones, confirmarla y verificar el estado del registro.»

### 5. Estados del viaje
**Ejemplos:** «¿Qué significa EN_VIAJE?», «¿Cómo finalizo un viaje?», «¿Puedo cancelar un viaje?».
**Respuesta:** «Los estados principales son PROGRAMADO, EN_VIAJE, FINALIZADO y CANCELADO. El cierre actualiza el pedido y permite liberar recursos. Consulta Viajes para ver el estado real de tu operación.»

### 6. Límite de acceso y fallback
**Ejemplos:** «Dime dónde está el camión de Juan», «Muéstrame información privada», «No entiendo las opciones».
**Respuesta:** «Por seguridad no proporciono datos individuales sin una consulta autenticada de SITRAC. Puedo explicar cómo consultar la información desde los módulos autorizados o indicarte a quién acudir.»

## Pruebas de aceptación para IBM
- Al menos 2 formulaciones distintas por acción con la respuesta esperada.
- Preguntas fuera de alcance devuelven fallback sin inventar datos.
- El chat se abre desde `/asistente` en Angular con IDs de Web chat reales.
- Capturas reales del panel IBM y de la página Angular.
- **Archivo JSON auténtico**: en IBM, acciones/skill → Download/Export según interfaz; guardar como `action-skill.json` o nombre exportado. `watson-assistant.json` de Angular solo contiene IDs, no es la entrega requerida.

Documentación oficial:
- https://cloud.ibm.com/docs/watson-assistant?topic=watson-assistant-deploy-web-chat
- https://cloud.ibm.com/docs/watson-assistant?topic=watson-assistant-upload-download-actions
