// Solo para el entorno desechable del flujo «Recorrido y capturas».
// Escribe en la base de demostración de Compose. Nunca apunta a un host externo.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { setTimeout: esperar } = require('node:timers/promises');
const { chromium } = require('playwright-core');

const base = 'http://localhost:4200';
const solicitudes = '/combustible/solicitudes';

async function api(ruta, metodo = 'GET', datos, esperado = 200) {
  const r = await fetch('http://127.0.0.1:4200/api' + ruta, {
    method: metodo,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(datos),
    signal: AbortSignal.timeout(15000),
  });
  const json = await r.json().catch(() => null);
  assert.equal(r.status, esperado, metodo + ' ' + ruta + ' HTTP ' + r.status + ' ' + (json?.error || ''));
  return json;
}

async function hasta(consulta, segundos = 45) {
  const fin = Date.now() + segundos * 1000;
  let error;
  do {
    try {
      const dato = await consulta();
      if (dato) return dato;
    } catch (e) {
      error = e;
    }
    await esperar(2000);
  } while (Date.now() < fin);
  throw error || new Error('Tiempo de espera agotado en ' + consulta);
}

async function recorrido(page) {
  fs.mkdirSync('capturas', { recursive: true });
  async function foto(ruta, selector, nombre = ruta) {
    await page.goto(base + '/' + ruta);
    await page.locator(selector).first().waitFor({ state: 'visible' });
    await page.waitForLoadState('networkidle');
    assert.equal(new URL(page.url()).pathname, '/' + ruta);
    assert.equal(await page.locator('.warning-message:visible, .error-message:visible').count(), 0, ruta);
    await page.screenshot({ path: 'capturas/' + nombre + '.png', animations: 'disabled', fullPage: true });
    console.log('Pantalla de Angular · ' + nombre);
  }

  // Eureka y el Gateway pueden necesitar unos segundos tras el arranque.
  const rutas = ['/pedidos', '/programaciones', '/viajes', '/conductores', '/tractos',
    '/semirremolques', '/clientes', solicitudes, '/notificaciones'];
  await hasta(async () => (await Promise.all(rutas.map(ruta => api(ruta)))).every(Array.isArray), 150);
  assert.equal((await api('/pedidos/4')).estado, 'REGISTRADO');
  await foto('login', '#usuario');
  await page.locator('#usuario').fill('admin.sitrac');
  await page.locator('#password').fill('Admin123*');
  await page.locator('button[type=submit]').click();
  await page.waitForURL('**/dashboard', {timeout: 45000});
  console.log('Inicio de sesión desde Angular a través de Nginx y el Gateway');
  await foto('dashboard', '.metric-card', 'panel');
  await foto('programacion', 'tbody tr', 'asignaciones');

  const dia = new Date(Date.now() + 2 * 86400000).toISOString().slice(0, 10);
  const carga = {
    pedidoId: 4, conductorId: 1, tractoId: 1, semirremolqueId: 1,
    fechaProgramada: dia + 'T08:00:00', observacion: 'Cal a granel de Pacasmayo a Trujillo',
  };
  const rechazo = await api('/programaciones', 'POST', { ...carga, conductorId: 2 }, 409);
  assert.match(rechazo.error, /conductor.*programación activa/i);
  console.log('HTTP 409 · ' + rechazo.error);
  const prog = await api('/programaciones', 'POST', carga, 201);
  assert.equal(prog.estado, 'PROGRAMADA');
  console.log('HTTP 201 · Programación ' + prog.id + ' para el pedido 4');
  const solicitud = await hasta(async () =>
    (await api(solicitudes)).find(s => s.programacionId === prog.id && s.estado === 'PENDIENTE'));
  console.log('RabbitMQ · Solicitud de combustible ' + solicitud.id + ' pendiente');
  await foto('programacion', 'tbody tr');
  await foto('dashboard', '.metric-card', 'dashboard');
  await foto('combustible', 'tbody tr');
  await page.getByRole('button', { name: 'Atender solicitud' }).first().click();
  await page.locator('select[name=punto]').selectOption({ label: 'Base Pacasmayo - Tanque 01' });
  await page.locator('input[name=galones]').fill('75');
  await page.locator('textarea[name=observacion]').fill('Antes de la salida');
  await page.locator('textarea[name=observacion]').blur();
  await page.screenshot({ path: 'capturas/autorizacion.png', animations: 'disabled' });
  const respuesta = page.waitForResponse(r => r.request().method() === 'PUT'
    && r.url().endsWith('/api' + solicitudes + '/' + solicitud.id + '/confirmar'));
  await page.locator('button[type=submit]').click();
  const confirmada = await (await respuesta).json();
  assert.equal(confirmada.estado, 'CONFIRMADA');
  assert.equal(Number(confirmada.cantidadGalones), 75);
  console.log('Abastecimiento confirmado · 75 galones');
  const aviso = await hasta(async () => (await api('/notificaciones')).find(n =>
    n.tipoEvento === 'ABASTECIMIENTO_CONFIRMADO' && n.referencia === 'SOL-' + solicitud.id + ' / PROG-' + prog.id));
  assert.equal(aviso.estado, 'SIMULADA');
  console.log('Notificación al conductor registrada en modo simulado');
  await foto('combustible', 'tbody tr', 'confirmacion');

  const programacionId = prog.id;
  const viaje = await api('/viajes', 'POST', { programacionId }, 201);
  assert.equal(viaje.estado, 'PROGRAMADO');
  const ruta = '/viajes/' + viaje.id;
  const inicio = { programacionId, estado: 'EN_VIAJE', fechaInicio: dia + 'T08:20:00', kilometrajeInicial: 125610 };
  assert.equal((await api(ruta, 'PUT', inicio)).estado, 'EN_VIAJE');
  assert.equal((await api('/pedidos/4')).estado, 'EN_VIAJE');
  console.log('Viaje ' + viaje.id + ' iniciado · Pedido en viaje');
  await foto('viajes', 'tbody tr');
  const fin = { ...inicio, estado: 'FINALIZADO', fechaFin: dia + 'T12:30:00', kilometrajeFinal: 125720 };
  assert.equal((await api(ruta, 'PUT', fin)).estado, 'FINALIZADO');
  assert.equal((await api('/pedidos/4')).estado, 'FINALIZADO');
  assert.equal((await api('/programaciones/' + prog.id)).estado, 'FINALIZADA');
  assert.equal((await api('/conductores/1')).disponible, true);
  for (const recurso of ['tractos', 'semirremolques']) {
    assert.equal((await api('/' + recurso + '/1')).estado, 'DISPONIBLE');
  }
  console.log('Cierre verificado · Pedido y programación finalizados, conductor, tracto y semirremolque disponibles');
  await foto('viajes', 'tbody tr', 'cierre');
  const avisoCierre = await hasta(async () => (await api('/notificaciones')).find(n =>
    n.tipoEvento === 'VIAJE_FINALIZADO' && n.referencia === 'VIA-' + viaje.id + ' / PED-4'));
  assert.equal(avisoCierre.estado, 'SIMULADA');
  assert.equal(avisoCierre.tieneAdjunto, true);
  console.log('Notificación al cliente registrada en modo simulado con constancia adjunta');
}

async function main() {
  assert.equal(process.env.GITHUB_ACTIONS, 'true');
  assert.equal(process.env.COMPOSE_PROJECT_NAME, 'sitrac360-capturas');
  assert.equal(process.env.SITRAC_MAIL_ENABLED, 'false');
  const browser = await chromium.launch({ executablePath: process.env.CHROME_BIN, headless: true });
  try {
    const page = await browser.newPage({
      viewport: { width: 1550, height: 960 }, locale: 'es-PE', timezoneId: 'America/Lima',
    });
    await page.route('**/*', route => new URL(route.request().url()).origin === base
      ? route.continue() : route.abort());
    page.on('response', r => {
      const uri = new URL(r.url());
      if (r.status() >= 400 && uri.origin === base) console.warn(r.status(), uri.pathname);
    });
    await recorrido(page);
  } finally {
    await browser.close();
  }
}
main().catch(e => { console.error(e); process.exitCode = 1; });
