package com.yankardev.sitrac.pedido.application.service;

import com.yankardev.sitrac.pedido.application.exception.ReglaNegocioException;
import com.yankardev.sitrac.pedido.domain.model.EstadoPedido;
import com.yankardev.sitrac.pedido.domain.model.Pedido;
import com.yankardev.sitrac.pedido.domain.port.out.ClienteConsultaPort;
import com.yankardev.sitrac.pedido.domain.port.out.PedidoRepositoryPort;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class PedidoServiceTest {

    private PedidoRepositoryPort repository;
    private ClienteConsultaPort clienteConsulta;
    private PedidoService service;

    @BeforeEach
    void configurar() {
        repository = mock(PedidoRepositoryPort.class);
        clienteConsulta = mock(ClienteConsultaPort.class);

        service = new PedidoService(repository, clienteConsulta);
    }

    private Pedido pedidoValido() {
        return Pedido.builder()
                .clienteId(1L)
                .toneladas(new BigDecimal("20"))
                .origen("Trujillo")
                .destino("Lima")
                .fechaSolicitud(LocalDate.now())
                .build();
    }

    @Test
    void debeRechazarOrigenYDestinoIguales() {
        Pedido pedido = pedidoValido();

        pedido = Pedido.builder()
                .clienteId(pedido.getClienteId())
                .toneladas(pedido.getToneladas())
                .origen("Trujillo")
                .destino(" TRUJILLO ")
                .fechaSolicitud(pedido.getFechaSolicitud())
                .build();

        Pedido pedidoFinal = pedido;

        ReglaNegocioException error = assertThrows(
                ReglaNegocioException.class,
                () -> service.crear(pedidoFinal)
        );
        assertEquals("El origen y el destino no pueden ser iguales", error.getMessage());
        verifyNoInteractions(repository);
    }

    @Test
    void debeRechazarOrigenVacio() {
        Pedido pedido = Pedido.builder()
                .clienteId(1L)
                .toneladas(new BigDecimal("20"))
                .origen("   ")
                .destino("Lima")
                .build();

        assertThrows(ReglaNegocioException.class, () -> service.crear(pedido));
    }

    @Test
    void debeRechazarToneladasEnCero() {
        Pedido pedido = Pedido.builder()
                .clienteId(1L)
                .toneladas(BigDecimal.ZERO)
                .origen("Trujillo")
                .destino("Lima")
                .build();

        assertThrows(ReglaNegocioException.class, () -> service.crear(pedido));
    }

    @Test
    void debeRegistrarPedidoValido() {
        Pedido pedido = pedidoValido();

        when(clienteConsulta.buscarCliente(1L))
                .thenReturn(Optional.of(
                        new ClienteConsultaPort.ClienteOperacion(1L, true)
                ));

        when(repository.guardar(any(Pedido.class)))
                .thenAnswer(invocacion -> invocacion.getArgument(0));

        Pedido resultado = service.crear(pedido);

        assertNotNull(resultado);
        assertEquals("Trujillo", resultado.getOrigen());
        assertEquals("Lima", resultado.getDestino());
        assertEquals(EstadoPedido.REGISTRADO, resultado.getEstado());

        verify(repository, times(1)).guardar(any(Pedido.class));
    }

    private Pedido pedidoConEstado(EstadoPedido estado) {
        return Pedido.builder()
                .id(1L)
                .clienteId(1L)
                .toneladas(new BigDecimal("20"))
                .origen("Trujillo")
                .destino("Lima")
                .fechaSolicitud(LocalDate.now())
                .estado(estado)
                .build();
    }

    @Test
    void debePermitirPasarDeRegistradoAProgramado() {
        when(repository.buscarPorId(1L)).thenReturn(Optional.of(
                pedidoConEstado(EstadoPedido.REGISTRADO)
        ));
        when(repository.guardar(any(Pedido.class)))
                .thenAnswer(invocacion -> invocacion.getArgument(0));

        Pedido resultado = service.cambiarEstado(1L, EstadoPedido.PROGRAMADO);

        assertEquals(EstadoPedido.PROGRAMADO, resultado.getEstado());
        verify(repository).guardar(any(Pedido.class));
    }

    @Test
    void debePermitirRegresarARegistradoCuandoSeCancelaProgramacion() {
        when(repository.buscarPorId(1L)).thenReturn(Optional.of(
                pedidoConEstado(EstadoPedido.PROGRAMADO)
        ));
        when(repository.guardar(any(Pedido.class)))
                .thenAnswer(invocacion -> invocacion.getArgument(0));

        Pedido resultado = service.cambiarEstado(1L, EstadoPedido.REGISTRADO);

        assertEquals(EstadoPedido.REGISTRADO, resultado.getEstado());
        verify(repository).guardar(any(Pedido.class));
    }

    @Test
    void debePermitirFinalizarPedidoEnViaje() {
        when(repository.buscarPorId(1L)).thenReturn(Optional.of(
                pedidoConEstado(EstadoPedido.EN_VIAJE)
        ));
        when(repository.guardar(any(Pedido.class)))
                .thenAnswer(invocacion -> invocacion.getArgument(0));

        Pedido resultado = service.cambiarEstado(1L, EstadoPedido.FINALIZADO);

        assertEquals(EstadoPedido.FINALIZADO, resultado.getEstado());
    }

    @Test
    void debeRechazarReactivarPedidoFinalizado() {
        when(repository.buscarPorId(1L)).thenReturn(Optional.of(
                pedidoConEstado(EstadoPedido.FINALIZADO)
        ));

        ReglaNegocioException error = assertThrows(
                ReglaNegocioException.class,
                () -> service.cambiarEstado(1L, EstadoPedido.PROGRAMADO)
        );
        assertTrue(error.getMessage().contains("Transicion no permitida"));
        verify(repository, never()).guardar(any(Pedido.class));
    }

    @Test
    void debeRechazarCambioDeEstadoNulo() {
        when(repository.buscarPorId(1L)).thenReturn(Optional.of(
                pedidoConEstado(EstadoPedido.REGISTRADO)
        ));

        assertThrows(ReglaNegocioException.class,
                () -> service.cambiarEstado(1L, null));
        verify(repository, never()).guardar(any(Pedido.class));
    }

    @Test
    void debeImpedirEditarPedidoYaProgramado() {
        when(repository.buscarPorId(1L)).thenReturn(Optional.of(
                pedidoConEstado(EstadoPedido.PROGRAMADO)
        ));

        assertThrows(ReglaNegocioException.class,
                () -> service.actualizar(1L, pedidoValido()));
        verify(repository, never()).guardar(any(Pedido.class));
        verifyNoInteractions(clienteConsulta);
    }

}
