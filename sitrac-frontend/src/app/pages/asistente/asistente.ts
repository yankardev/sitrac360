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
  `]
})
export class Asistente implements OnInit {
  private readonly http = inject(HttpClient);
  readonly estado = signal('Comprobando la configuración de IBM Watson Assistant...');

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
