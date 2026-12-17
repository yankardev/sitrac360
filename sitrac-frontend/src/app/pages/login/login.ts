import { CommonModule } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { TimeoutError, finalize, timeout } from 'rxjs';

import { AuthService } from '../../core/services/auth.service';

@Component({
  selector: 'app-login',
  imports: [CommonModule, FormsModule],
  templateUrl: './login.html',
  styleUrl: './login.scss'
})
export class Login implements OnInit {
  private readonly authService = inject(AuthService);
  private readonly router = inject(Router);

  username = '';
  password = '';
  recordar = false;
  readonly cargando = signal(false);
  readonly error = signal('');

  ngOnInit(): void {
    if (this.authService.estaAutenticado()) {
      this.router.navigateByUrl('/dashboard');
    }
  }

  ingresar(): void {
    if (this.cargando()) return;
    if (!this.username.trim() || !this.password) {
      this.error.set('Ingresa tu usuario y contraseña.');
      return;
    }

    this.cargando.set(true);
    this.error.set('');

    this.authService.login(
      {
        username: this.username.trim(),
        password: this.password
      },
      this.recordar
    ).pipe(
      timeout(20_000),
      finalize(() => this.cargando.set(false))
    ).subscribe({
      next: () => {
        this.router.navigateByUrl('/dashboard');
      },
      error: error => this.error.set(this.obtenerMensajeError(error))
    });
  }

  private obtenerMensajeError(error: any): string {
    if (error instanceof TimeoutError) {
      return 'El servidor tardó demasiado en responder. Intenta nuevamente.';
    }
    if (error?.status === 404) {
      return 'No se encontró la API de autenticación. Revisa la conexión con el Gateway.';
    }
    if ([0, 502, 503, 504].includes(error?.status)) {
      return 'No hay conexión con el servicio de autenticación. Intenta nuevamente.';
    }
    const respuesta = error?.error;

    if (typeof respuesta === 'string' && respuesta.trim() && !respuesta.trim().startsWith('<')) {
      return respuesta;
    }

    if (respuesta?.error) {
      return respuesta.error;
    }

    if (respuesta?.campos) {
      const primerMensaje = Object.values(respuesta.campos)[0];
      if (typeof primerMensaje === 'string') {
        return primerMensaje;
      }
    }

    return 'No se pudo iniciar sesión. Verifica tus credenciales y que auth-service esté ejecutándose.';
  }
}
