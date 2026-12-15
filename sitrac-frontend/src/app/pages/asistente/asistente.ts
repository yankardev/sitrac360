import { CommonModule } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Component, OnInit, inject, signal } from '@angular/core';

interface WatsonConfig {
  integrationID: string;
  region: string;
  serviceInstanceID: string;
}

interface WatsonChatInstance {
  render(): Promise<unknown> | void;
}

interface WatsonEmbedOptions extends WatsonConfig {
  onLoad(instance: WatsonChatInstance): void;
}

type VentanaWatson = Window & {
  watsonAssistantChatOptions?: WatsonEmbedOptions;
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
        <h2>IBM watsonx Assistant</h2>
        <p>{{ estado() }}</p>
        <p class="nota">
          El asistente brinda orientación general. No debe mostrar datos reales de
          clientes o viajes sin una integración autenticada con las APIs de SITRAC.
        </p>
        <p class="nota">
          Si está configurado, utiliza el botón de chat de IBM que aparece en la página.
        </p>
      </div>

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
  readonly estado = signal('Comprobando la configuración de IBM Watson Assistant...');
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
      pregunta: '¿Qué es Watson Assistant?',
      respuesta: 'IBM watsonx Assistant es el servicio de asistente conversacional externo. Esta página ofrece su integración web; para activarla necesitas los tres identificadores de IBM y acciones configuradas en tu instancia. La guía local no lo sustituye.'
    }
  ];

  seleccionarPregunta(indice: number): void {
    this.preguntaAbierta.set(this.preguntaAbierta() === indice ? null : indice);
  }

  ngOnInit(): void {
    this.http.get<WatsonConfig>('/config/watson-assistant.json').subscribe({
      next: configuracion => this.cargarChat(configuracion),
      error: () => this.estado.set(
        'No se encontró la configuración. Revisa public/config/watson-assistant.json.'
      )
    });
  }

  private cargarChat(configuracion: WatsonConfig): void {
    const { integrationID, region, serviceInstanceID } = configuracion;
    if (![integrationID, region, serviceInstanceID].every(
      valor => typeof valor === 'string' && valor.trim().length > 0
    )) {
      this.estado.set(
        'Watson todavía no está configurado. Completa los tres identificadores ' +
        'en public/config/watson-assistant.json; no agregues claves API.'
      );
      return;
    }

    if (document.getElementById('sitrac-watson-entry')) {
      this.estado.set('El chat de IBM Watson ya se cargó en esta sesión.');
      return;
    }

    const ventana = window as VentanaWatson;
    ventana.watsonAssistantChatOptions = {
      integrationID,
      region,
      serviceInstanceID,
      onLoad: instancia => {
        Promise.resolve(instancia.render())
          .then(() => this.estado.set('Chat integrado. Abre el botón de IBM Watson.'))
          .catch(() => this.estado.set('No se pudo mostrar el chat de IBM Watson.'));
      }
    };

    this.estado.set('Cargando la integración oficial de IBM Watson...');
    const script = document.createElement('script');
    script.id = 'sitrac-watson-entry';
    script.src = 'https://web-chat.global.assistant.watson.appdomain.cloud/versions/latest/WatsonAssistantChatEntry.js';
    script.async = true;
    script.onerror = () => {
      script.remove();
      this.estado.set('No se pudo conectar con IBM Watson. Comprueba la red y la región.');
    };
    document.head.appendChild(script);
  }
}
