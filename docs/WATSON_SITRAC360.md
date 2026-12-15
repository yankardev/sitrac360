# Integración de IBM watsonx Assistant en SITRAC 360

## Estado de esta implementación
Se incorporó una pantalla Angular en la ruta protegida `/asistente` y se incluyó el cargador del **chat web oficial de IBM**. El código no depende de Docker. **No se debe decir que el asistente funciona hasta configurar un servicio real de IBM y probarlo.**

## Configuración en IBM Cloud
1. Entrar a la instancia de **watsonx Assistant / Watson Assistant** que utilice el curso y crear el asistente `SITRAC 360`.
2. Crear acciones con ejemplos de frases y respuestas. Sugerencias para la revisión:
   - **Bienvenida**: saluda y explica qué puede hacer SITRAC.
   - **Registrar pedido**: orientación para registrar clientes, origen, destino, tipo de carga y toneladas.
   - **Programar viaje**: informa las validaciones de conductor, licencia, tracto, capacidad y semirremolque.
   - **Abastecimiento**: explica solicitud pendiente, confirmación de galones y notificación.
   - **Estados de viaje**: explica PROGRAMADO, EN_VIAJE, FINALIZADO y CANCELADO.
   - **Soporte / conversación desconocida**: responde que no dispone de información suficiente y ofrece las opciones anteriores.
3. Probar las acciones en el panel de pruebas de IBM con al menos 2 frases diferentes por cada acción y guardar capturas reales.
4. Activar/abrir la integración **Web chat** de IBM. Copiar los tres valores de su *código de inserción*:
   `integrationID`, `region`, `serviceInstanceID`.
5. Editar `sitrac-frontend/public/config/watson-assistant.json` con esos tres valores. **No poner API keys ni contraseñas** en ese JSON.
6. En `sitrac-frontend`, ejecutar `npm ci` y `npm start`. Entrar en la aplicación e ingresar a **Asistente virtual** del menú.
7. Confirmar que aparece el chat de IBM y que responde a las consultas preparadas. Tomar captura de conversación real para la revisión.
8. **Exportar desde IBM** las acciones/skill en JSON siguiendo la función de exportación disponible en la versión del servicio, y guardar el archivo exportado auténtico para el entregable del curso. No usar este JSON de configuración como sustituto de la exportación del SKILL.

### Seguridad y alcance
- El chat recién integrado responde con el conocimiento y las acciones configuradas en IBM. No puede consultar automáticamente la base de datos SITRAC.
- Para consultas reales de pedidos o viajes se necesitarán llamadas autenticadas de Watson a APIs seguras. No introducir números de documentos, contraseñas ni datos personales reales durante la demostración pública.
- Los identificadores del código de chat son públicos según la documentación de IBM, **pero no** las credenciales de servicio/API.

### Referencias oficiales
- IBM: https://cloud.ibm.com/docs/watson-assistant?topic=watson-assistant-deploy-web-chat
- IBM: https://cloud.ibm.com/docs/watson-assistant/watson-assistant?locale=en&topic=watson-assistant-upload-download-actions
