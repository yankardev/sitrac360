import { CommonModule } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Component, OnInit, inject, signal } from '@angular/core';

// Identificadores de la integración web PUBLICA de IBM. Nunca colocar API keys aquí.
interface OrchestrateConfig {
  orchestrationID: string;
  hostURL: string;
  rootElementID: string;
  deploymentPlatform: 'ibmcloud';
  crn: string;
  chatOptions: {
    agentId: string;
    agentEnvironmentId: string;
    onLoad?: (instance: OrchestrateChatInstance) => void;
  };
}

// API de localización del chat embebido (no afecta la autenticación).
interface OrchestrateChatInstance {
  updateLocale(locale: string): void | Promise<unknown>;
  updateWelcomeScreen?(options: {
    welcomeMessage: string;
    description: string;
  }): void | Promise<unknown>;
}

interface OrchestrateLoader {
  init(): void | Promise<unknown>;
}

type VentanaOrchestrate = Window & {
  wxOConfiguration?: OrchestrateConfig;
  wxoLoader?: OrchestrateLoader;
};

@Component({
  selector: 'app-asistente',
  standalone: true,
  imports: [CommonModule],
  template: `
    <section class="asistente">
      <div class="encabezado">
        <div class="insignia">IA</div>
        <div>
          <h1>Asistente SITRAC 360</h1>
          <p>Orientación sobre pedidos, programación, viajes y abastecimiento.</p>
        </div>
      </div>

      <div class="panel">
        <h2>IBM watsonx Orchestrate</h2>
        <p>{{ estado() }}</p>
        <p class="nota">
          El asistente brinda orientación general. No debe mostrar datos reales de
          clientes o viajes sin una integración autenticada con las APIs de SITRAC.
        </p>
        <p class="nota">
          Para iniciar la conversación, pulsa el botón azul de IBM situado en la esquina inferior derecha.
        </p>
        <p class="ayuda-chat">
          El agente ofrece orientación general; no consulta datos privados ni modifica operaciones sin herramientas autenticadas.
        </p>
      </div>

      <div id="sitrac-wxo-root" class="chat-root" aria-label="Chat oficial IBM watsonx Orchestrate"></div>

      <div class="panel ayuda" aria-label="Guia local de SITRAC 360">
        <h2>Guía operativa local</h2>
        <p>Disponible incluso sin conexión con IBM. No es Watson ni consulta datos privados de la empresa.</p>
        <div class="preguntas">
          <button type="button" class="pregunta"
            *ngFor="let item of guia; index as i"
            [attr.aria-expanded]="preguntaAbierta() === i"
            (click)="seleccionarPregunta(i)">
            {{ item.pregunta }}
          </button>
        </div>
        <div class="respuesta" *ngIf="preguntaAbierta() !== null">
          {{ guia[preguntaAbierta()!].respuesta }}
        </div>
      </div>
    </section>
  `,
  styles: [`
    .asistente { max-width: 900px; padding: 28px; margin: 0 auto; }
    .encabezado { display: flex; gap: 16px; align-items: center; margin-bottom: 28px; }
    .encabezado h1 { margin: 0 0 8px; font-size: 28px; }
    .encabezado p { margin: 0; color: #64748b; }
    .insignia { padding: 14px; border-radius: 12px; background: #0f766e; color: white; font-weight: 700; }
    .panel { border: 1px solid #cbd5e1; border-radius: 16px; padding: 28px; background: #ffffff; }
    .panel h2 { margin-top: 0; }
    .nota { font-size: 14px; color: #64748b; }
    /* IBM muestra un lanzador flotante: el contenedor no debe reservar 480 px vacíos.
       Si IBM inserta contenido en línea, el elemento crece con ese contenido. */
    .chat-root { width: 100%; min-height: 0; }
    .chat-root:empty { display: none; }
    .ayuda-chat { font-size: 14px; padding: 12px 14px; background: #eff6ff;
      border-left: 3px solid #2563eb; border-radius: 6px; color: #1e3a8a; }
    .ayuda { margin-top: 18px; }
    .preguntas { display: flex; flex-wrap: wrap; gap: 10px; margin: 15px 0; }
    .pregunta { border: 1px solid #0f766e; border-radius: 8px; background: #f0fdfa;
      color: #115e59; padding: 9px 12px; cursor: pointer; text-align: left; }
    .pregunta:hover, .pregunta[aria-expanded="true"] { background: #ccfbf1; }
    .respuesta { border-left: 4px solid #0f766e; padding: 14px; line-height: 1.6;
      border-radius: 5px; background: #f8fafc; white-space: pre-line; }
  `]
})
export class Asistente implements OnInit {
  private readonly http = inject(HttpClient);
  readonly estado = signal('Comprobando la configuración de IBM watsonx Orchestrate...');
  readonly preguntaAbierta = signal<number | null>(0);
  readonly guia: {pregunta: string; respuesta: string}[] = [
    {
      pregunta: '¿Cómo registro un pedido?',
      respuesta: '1. Abre Clientes y verifica que el cliente esté activo.\n2. Ingresa a Pedidos y selecciona Nuevo pedido.\n3. Registra tipo de carga, toneladas, origen, destino y fecha.\n4. Guarda el pedido y verifica su estado REGISTRADO.'
    },
    {
      pregunta: '¿Qué verifica la programación?',
      respuesta: 'SITRAC valida el pedido, la disponibilidad del conductor, la licencia vigente, el tracto, el semirremolque, la capacidad y compatibilidad de carga. Si una condición falla, no debe confirmar la programación.'
    },
    {
      pregunta: '¿Qué ocurre con combustible?',
      respuesta: 'Después de una programación, el módulo de combustible registra una solicitud pendiente. El operador debe validar el punto de abastecimiento y los galones; la notificación depende de RabbitMQ y los servicios configurados.'
    },
    {
      pregunta: '¿Cómo finalizo un viaje?',
      respuesta: 'Ingresa en Viajes, localiza la operación y sigue los estados permitidos hasta FINALIZADO. Al cerrarse debe actualizarse el pedido y liberarse los recursos de operación; comprueba estos pasos en el entorno integrado.'
    },
    {
      pregunta: '¿Qué es watsonx Orchestrate?',
      respuesta: 'IBM watsonx Orchestrate proporciona el agente conversacional externo de SITRAC 360. Las respuestas son orientativas: el agente no consulta datos privados del sistema ni ejecuta operaciones sin herramientas autenticadas. La guía local no sustituye el chat de IBM.'
    }
  ];

  seleccionarPregunta(indice: number): void {
    this.preguntaAbierta.set(this.preguntaAbierta() === indice ? null : indice);
  }

  ngOnInit(): void {
    this.http.get<OrchestrateConfig>('/config/watson-orchestrate.json').subscribe({
      next: configuracion => this.cargarChat(configuracion),
      error: () => this.estado.set(
        'No se encontró /config/watson-orchestrate.json. La guía local sigue disponible.'
      )
    });
  }

  private cargarChat(configuracion: OrchestrateConfig): void {
    const valores = [
      configuracion?.orchestrationID,
      configuracion?.hostURL,
      configuracion?.crn,
      configuracion?.chatOptions?.agentId,
      configuracion?.chatOptions?.agentEnvironmentId
    ];
    if (!valores.every(valor => typeof valor === 'string' && valor.trim().length > 0)) {
      this.estado.set('Configuración pública incompleta. Revisa /config/watson-orchestrate.json.');
      return;
    }

    let host: URL;
    try {
      host = new URL(configuracion.hostURL);
    } catch {
      this.estado.set('La URL de IBM watsonx Orchestrate no es válida.');
      return;
    }
    if (host.protocol !== 'https:' || !host.hostname.endsWith('.watson-orchestrate.cloud.ibm.com')) {
      this.estado.set('El host configurado no corresponde a IBM watsonx Orchestrate.');
      return;
    }

    const ventana = window as VentanaOrchestrate;
    ventana.wxOConfiguration = {
      ...configuracion,
      hostURL: host.origin,
      rootElementID: 'sitrac-wxo-root',
      deploymentPlatform: 'ibmcloud',
      chatOptions: {
        ...configuracion.chatOptions,
        onLoad: (instance: OrchestrateChatInstance): void => {
          // IBM diferencia el idioma del modelo de los textos propios del widget.
          // La configuración de plataforma también debe admitir Español.
          try {
            Promise.resolve(instance.updateLocale('es')).catch(() => {
              this.estado.set('Chat cargado. Comprueba el idioma Español en Platform languages de IBM.');
            });
            if (instance.updateWelcomeScreen) {
              Promise.resolve(instance.updateWelcomeScreen({
                welcomeMessage: '¡Hola! Bienvenido al asistente de SITRAC 360',
                description: 'Te ayudo con pedidos, programación, viajes, flota y combustible.'
              })).catch(() => {
                // No impedir el funcionamiento del chat si el tema no admite personalización.
              });
            }
          } catch {
            this.estado.set('Chat cargado. Revisa el idioma en Settings > Platform languages de IBM.');
          }
        }
      }
    };

    const iniciar = (): void => {
      if (!ventana.wxoLoader) {
        this.estado.set('El script de IBM cargó, pero no está disponible el inicializador del chat.');
        return;
      }
      try {
        Promise.resolve(ventana.wxoLoader.init())
          .then(() => this.estado.set('Interfaz de IBM cargada. Abre el chat y comprueba que puedes conversar. Si aparece Authentication Error, revisa Settings > Embed Security en IBM.'))
          .catch(() => this.estado.set('IBM no pudo iniciar el chat. Revisa el canal Embedded agent.'));
      } catch {
        this.estado.set('No se pudo iniciar el chat de IBM. Comprueba la consola del navegador.');
      }
    };

    this.estado.set('Cargando el asistente oficial de IBM watsonx Orchestrate...');
    const existente = document.getElementById('sitrac-wxo-loader');
    if (existente) {
      if (ventana.wxoLoader) {
        iniciar();
      } else {
        existente.addEventListener('load', iniciar, { once: true });
      }
      return;
    }

    const script = document.createElement('script');
    script.id = 'sitrac-wxo-loader';
    script.src = `${host.origin}/wxochat/wxoLoader.js?embed=true`;
    script.async = true;
    script.addEventListener('load', iniciar, { once: true });
    script.addEventListener('error', () => {
      script.remove();
      this.estado.set('No se pudo descargar el chat de IBM. Comprueba internet y permisos del canal.');
    }, { once: true });
    document.head.appendChild(script);
  }
}
