# SITRAC 360 — Continuar en otra PC y compartir con el equipo

Repositorio oficial: **https://github.com/yankardev/sitrac360**
Rama de trabajo principal: **master**. Repositorio público: puede verse y clonarse sin iniciar sesión.

## ¿Qué está guardado en GitHub?

- Angular 22, backend Java 21 y Spring Boot, Eureka, API Gateway, MySQL y RabbitMQ.
- Scripts de arranque y pruebas en `scripts/windows/` para Windows sin Docker.
- Configuración pública de la integración **IBM watsonx Orchestrate** en `sitrac-frontend/public/config/watson-orchestrate.json`, agente publicado Live.
- Documentos, diagramas, SQL de demostración y planes de cierre en `docs/` y `database/`.
- CI en GitHub Actions, pruebas unitarias, versiones del código.

**No están sincronizados por Git automáticamente:** registros actuales de MySQL local; contraseñas y variables de entorno; usuarios creados en RabbitMQ; datos de una instancia IBM Cloud (agente/versión/seguridad gestionados por IBM); logs, capturas, artefactos descargados, cambios sin commit y directorios `target/`, `node_modules/`, `.sitrac-local/`.

## 1. Antes de salir de la PC original

En PowerShell, en la raíz del proyecto:

```powershell
git status
git branch --show-current
git pull --ff-only origin master
# Si "git status" muestra cambios tuyos sin guardar, revísalos:
git add <rutas-que-si-quieres-compartir>
git commit -m "Mi trabajo pendiente"
git push origin master
git status
```

Si `git status` devuelve `working tree clean`, no hay cambios locales pendientes.
No agregar archivos `.env`, `application` con contraseñas ni `node_modules` a Git.
Si el trabajo de otro miembro ya modificó el remoto, primero resolver posibles conflictos. **No uses `git push --force` sobre master.**

## 2. Clonar en la otra PC

Instalar Git. Para el modo recomendado, instala Docker Desktop y actívalo en modo contenedores Linux. Solo si prefieres el modo nativo, instala JDK 21, Node 24, MySQL 8.4 y RabbitMQ.
En PowerShell:

```powershell
cd D:\
git clone https://github.com/yankardev/sitrac360.git
cd .\sitrac360
git switch master
git pull --ff-only origin master
```

**Opcion recomendada — Docker:** desde la raiz ejecuta `.\run-all.bat` o `docker compose up -d --build --wait --wait-timeout 300`. Inicia backend, frontend, MySQL y RabbitMQ con los datos demo del repositorio. No inicia tu base local ni copia tus datos reales. No mezcles Docker con el modo nativo.

Para ejecutar Angular en modo nativo:

```powershell
cd .\sitrac-frontend
npm ci
npm start
```

Acceso local: `http://localhost:4200`. El frontend necesita el backend en 8080 para las APIs operativas.

## 3. Iniciar backend sin Docker (Windows)

1. Comprobar que MySQL nativo responde en `localhost:3306` y RabbitMQ en `localhost:5672`.
2. Prepara los esquemas con `database/sitrac_esquemas.sql` (no elimina datos) y un usuario con permisos sobre ellos. El usuario RabbitMQ debe existir en esa PC y tener permisos sobre `/`.
3. Configura `JAVA_HOME` con la ruta de JDK 21 si no lo detecta automaticamente.
4. Desde la raiz ejecuta lo siguiente: el script solicita las credenciales que falten y espera a que cada servicio tenga salud UP.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\Start-SITRAC360.ps1 -Perfil Completo
powershell -ExecutionPolicy Bypass -File .\scripts\windows\Test-SITRAC360.ps1 -Perfil Completo
```

Consultar `docs/MANUAL_WINDOWS_SIN_DOCKER.md` y `docs/RABBITMQ_WINDOWS_SIN_DOCKER.md`.
No se requiere Docker si ya están instalados MySQL/RabbitMQ nativos.

## 4. Datos MySQL: diferencia entre código y datos

GitHub incluye SQL de ejemplo en `database/`, pero **NO** copia automáticamente las bases con las que se hicieron las pruebas (p. ej., las entidades de `PROG-0004`, `SOL-0001` y `VIA-0004`).

Si quieres replicar los **datos exactos**, realiza un respaldo SQL desde la PC original con una herramienta de MySQL y transfiérelo de forma privada; verifica que no incluya datos reales o contraseñas antes de compartirlo. En la nueva PC importa el respaldo en un entorno de desarrollo.

Si solo necesitas datos ficticios para demostrar desde cero, revisa `database/sitrac_completo.sql`, `database/sitrac_demo_exposicion.sql` y `database/GUIA_DATOS_EXPOSICION.md` antes de ejecutarlos. Respaldar antes de sobrescribir una base existente.

## 5. IBM watsonx Orchestrate

- El agente SITRAC 360 se administra y publica en la instancia de **IBM Cloud** del propietario.
- El sitio Angular tiene identificadores públicos de la integración; no incluye ninguna API key secreta.
- Para una demo anónima se probó el canal embebido; usarlo sin seguridad solo temporalmente en un entorno sin herramientas ni datos sensibles. Rehabilitar Embed Security al terminar. En producción utilizar JWT firmados desde backend.
- La configuración de idioma español en Angular está en master; **verificar en navegador** el idioma final del widget y ajustar en IBM `Settings → Platform languages` cuando sea necesario.
- El archivo académico **action-skill.json** del antiguo Assistant Builder todavía **no está confirmado** como exportado. El agente de Orchestrate NO sustituye automáticamente ese archivo.

Manual: `docs/IBM_WATSONX_ORCHESTRATE_INTEGRACION.md`.

## 6. Compañeros del equipo

Para **ver o clonar**: compartir `https://github.com/yankardev/sitrac360`.
Para que **puedan subir cambios**, el propietario debe invitarlos en
**GitHub → repositorio → Settings → Collaborators → Add people**. Cada compañero acepta su invitación.

Flujo de colaboración recomendado:

```powershell
git switch master
git pull --ff-only origin master
git switch -c feature/nombre-del-cambio
# editar código, probar y hacer commit
git add .
git commit -m "feat: descripcion del cambio"
git push -u origin feature/nombre-del-cambio
```

Después abrir **Pull Request** en GitHub hacia `master`; revisar CI antes de fusionar. Para revisar tareas del equipo usar el Jira SITRAC.

## Estado de evidencias confirmadas (16/12/2026)

- Perfil Completo: **13/13 puertos TCP OK**.
- Gateway: **HTTP 200** en Programación, Viajes, Solicitudes de combustible, Abastecimientos y Notificaciones.
- `PROG-0004` creó `SOL-0001`, abastecimiento 50 galones confirmado; registros de notificación por RabbitMQ (dos OMITIDA, uno SIMULADA tras cargar correo).
- Viaje 4, Programación 4 y Pedido 4: **FINALIZADO / FINALIZADA / FINALIZADO**; conductor, tracto y semirremolque liberados.
- IBM Orchestrate: agente publicado Live, widget cargado en Angular y una conversación probada desde Angular. Falta completar evaluación de precisión, idioma y equivalencia con entregable académico.
- Las notificaciones de correo son de **modo demostración**, sin envío SMTP real.

Estas evidencias provienen de pruebas locales del equipo original y no se reproducen automáticamente al clonar el repositorio.
