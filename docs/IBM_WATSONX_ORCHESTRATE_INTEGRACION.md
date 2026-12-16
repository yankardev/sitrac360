# SITRAC 360 — Integración IBM watsonx Orchestrate (Agent Builder, entorno Live)

**Fecha de configuración:** 16/12/2026. **Fuente de identificadores:** fragmento oficial `Embed on your website` copiado por el usuario desde IBM watsonx Orchestrate.

## Estado

- Se creó y desplegó el agente `SITRAC 360 - Asistente Virtual` en **Live**; probado en `Draft Preview` por el usuario con respuestas en español sobre registro de pedidos.
- El frontend Angular usa el cargador oficial `wxochat/wxoLoader.js?embed=true`, no el cargador legado de Watson Assistant.
- Configuración de identificadores *públicos* en `sitrac-frontend/public/config/watson-orchestrate.json`.
- Componente Angular `/asistente` contiene un elemento exclusivo `id="sitrac-wxo-root"`, al que se apunta con `rootElementID`.
- No guardar nunca una clave API, token de acceso o contraseñas en el JSON de Angular.
- El agente es informativo: **sin Knowledge ni Tools**, no consulta MySQL, GPS ni microservicios de SITRAC.
- La integración visual en el navegador del usuario está **pendiente de prueba real**, aunque CI valide la compilación.

## Cómo probar en Windows

1. Desde la raíz del repositorio `git pull origin master` (una vez fusionado el PR).
2. En una terminal: `cd sitrac-frontend`, `npm start` (si ya está en marcha, Angular suele recompilar al cambiar archivos).
3. Iniciar sesión en `http://localhost:4200`, abrir `http://localhost:4200/asistente`.
4. Comprobar que no aparece ningún mensaje de configuración incompleta; revisar el área de chat IBM.
5. Preguntar: «¿Cómo registro un pedido de transporte?» y «¿Dónde está el tracto T1A-201 ahora?»; la segunda pregunta debe reconocer que no tiene acceso a datos en tiempo real.
6. Si no aparece el chat, abrir herramientas del navegador (F12) y verificar errores de carga del recurso:
   `https://au-syd.watson-orchestrate.cloud.ibm.com/wxochat/wxoLoader.js?embed=true`, bloqueos CSP/adblock, requisitos de dominio y permisos del canal Embedded agent.
7. Si falla por dominio u orígenes permitidos, revisarlos en IBM Orchestrate → agente Live → Channels → Embedded agent; agregar el origen local `http://localhost:4200` únicamente si IBM lo permite.

## Seguridad obligatoria del canal embebido

IBM documenta que la seguridad del chat integrado está habilitada por defecto, pero un widget recién insertado **puede no inicializar** hasta configurar esa seguridad: https://www.ibm.com/docs/en/watsonx/watson-orchestrate/base?topic=chat-configuring-security-embedded

En el perfil de IBM Orchestrate ir a **Settings → Embed Security**:

- **Demostración pública temporal sin datos sensibles ni herramientas conectadas:** IBM permite desactivar `Security` para acceso anónimo. Confirmar que se trata del agente de preguntas generales (0 Tools, 0 Knowledge sensibles), no usar datos personales reales, limitar a la demo y volver a activarla al finalizar. El widget será accesible para usuarios anónimos.
- **Instalación real/protegida:** mantener `Security` activada, configurar par de claves RSA RS256, registrar la clave pública y firmar JWT desde un **backend**; jamás publicar la clave privada en Angular, JSON, Git ni JavaScript. Requiere implementación y pruebas adicionales que **no** incluye este PR.

Fuente IBM: https://www.ibm.com/docs/en/watsonx/watson-orchestrate/base?topic=applications-securing-embedded-chat
## Configuración

El archivo JSON de Orchestrate contiene `orchestrationID`, `hostURL`, `crn`, `deploymentPlatform`, `rootElementID`, y los parámetros `chatOptions.agentId` y `chatOptions.agentEnvironmentId` obtenidos del script publicado. No son credenciales secretas, pero permiten identificar la integración y deben seguirse las políticas de acceso del canal.

El archivo anterior `public/config/watson-assistant.json` corresponde al cargador legado de IBM Watson Assistant, y ya no es consumido por la pantalla `/asistente`.

## Diferencia con entregable académico

Este es un agente de **watsonx Orchestrate Agent Builder**. Su archivo de configuración pública de chat NO equivale al archivo `action-skill.json` exportado desde el antiguo **Assistant Builder** de Watson Assistant que pide el curso. Confirmar con el docente si acepta la exportación del agente Orchestrate como equivalente o solicita formato original.

## Idioma español para la experiencia de chat

IBM distingue el idioma de las respuestas del modelo (Behavior > Instructions) del idioma de la interfaz, saludo y sugerencias.

1. En IBM watsonx Orchestrate, abrir **avatar → Settings → Platform languages**.
2. En **Add a language**, habilitar `Spanish` y guardar. En **Default languages for all users**, configurar `Spanish` y guardar.
3. En la barra superior `EN`, seleccionar `Español` y confirmar.
4. El frontend Angular añade `chatOptions.onLoad(instance)` que llama a `instance.updateLocale('es')` y `instance.updateWelcomeScreen()` para el saludo público en español.
5. Para sustituir preguntas genéricas como `Formalize Message`, en la configuración del agente editar **Welcome message** y **Quick start prompts** con temas de SITRAC; IBM indica que el texto fuente en Agent Builder se escribe en inglés y que la interfaz lo traduce automáticamente según la lengua seleccionada. Después crear versión nueva y hacer `Deploy to Live`.
6. Actualizar navegador (Ctrl+F5) y abrir el chat. Si muestra una sesión antigua, iniciar conversación nueva. Probar preguntas de pedidos y GPS; no declarar éxito sin prueba visual.

Documentación IBM: https://www.ibm.com/docs/en/watsonx/watson-orchestrate/base?topic=settings-managing-language-preferences y https://www.ibm.com/docs/en/watsonx/watson-orchestrate/base?topic=tutorials-creating-language-selector-in-chat-header
## Evidencias para el informe

- Captura de agente publicado con indicador **Live**.
- Captura de configuración Embedded agent sin credenciales.
- Captura de `/asistente` mostrando conversación IBM auténtica.
- Respuestas a consulta funcional y consulta fuera de alcance.
- Enlace al commit y resultado CI de Angular.

**Documentación IBM:** https://www.ibm.com/docs/en/watsonx/watson-orchestrate/base?topic=integrating-agents-web-applications
