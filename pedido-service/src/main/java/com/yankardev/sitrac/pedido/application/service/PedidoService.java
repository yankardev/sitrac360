package com.yankardev.sitrac.pedido.application.service;

import com.yankardev.sitrac.pedido.application.exception.PedidoNoEncontradoException;
import com.yankardev.sitrac.pedido.application.exception.ReglaNegocioException;
import com.yankardev.sitrac.pedido.domain.model.EstadoPedido;
import com.yankardev.sitrac.pedido.domain.model.Pedido;
import com.yankardev.sitrac.pedido.domain.port.in.PedidoUseCase;
import com.yankardev.sitrac.pedido.domain.port.out.ClienteConsultaPort;
import com.yankardev.sitrac.pedido.domain.port.out.PedidoRepositoryPort;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;

@Service
@RequiredArgsConstructor
public class PedidoService implements PedidoUseCase {

    private final PedidoRepositoryPort repository;
    private final ClienteConsultaPort clienteConsulta;

    @Override
    public Pedido crear(Pedido pedido) {
        validar(pedido);
        validarCliente(pedido.getClienteId());

        Pedido nuevo = Pedido.builder()
                .clienteId(pedido.getClienteId())
                .tipoCarga(pedido.getTipoCarga())
                .descripcionCarga(pedido.getDescripcionCarga())
                .toneladas(pedido.getToneladas())
                .origen(pedido.getOrigen())
                .destino(pedido.getDestino())
                .fechaSolicitud(pedido.getFechaSolicitud())
                .estado(EstadoPedido.REGISTRADO)
                .build();

        return repository.guardar(nuevo);
    }

    @Override
    public List<Pedido> listar() {
        return repository.listar();
    }

    @Override
    public Pedido obtenerPorId(Long id) {
        return repository.buscarPorId(id)
                .orElseThrow(() -> new PedidoNoEncontradoException(id));
    }

    @Override
    public Pedido actualizar(Long id, Pedido pedido) {
        Pedido actual = obtenerPorId(id);
        if (actual.getEstado() != EstadoPedido.REGISTRADO) {
            throw new ReglaNegocioException(
                    "Solo se pueden editar pedidos en estado REGISTRADO"
            );
        }
        validar(pedido);
        if (pedido.getEstado() != null) {
            validarTransicion(actual.getEstado(), pedido.getEstado());
        }
        validarCliente(pedido.getClienteId());

        Pedido actualizado = Pedido.builder()
                .id(actual.getId())
                .clienteId(pedido.getClienteId())
                .tipoCarga(pedido.getTipoCarga())
                .descripcionCarga(pedido.getDescripcionCarga())
                .toneladas(pedido.getToneladas())
                .origen(pedido.getOrigen())
                .destino(pedido.getDestino())
                .fechaSolicitud(pedido.getFechaSolicitud())
                .estado(pedido.getEstado() == null ? actual.getEstado() : pedido.getEstado())
                .build();

        return repository.guardar(actualizado);
    }

    @Override
    public Pedido cambiarEstado(Long id, EstadoPedido estado) {
        Pedido actual = obtenerPorId(id);
        validarTransicion(actual.getEstado(), estado);

        return repository.guardar(Pedido.builder()
                .id(actual.getId())
                .clienteId(actual.getClienteId())
                .tipoCarga(actual.getTipoCarga())
                .descripcionCarga(actual.getDescripcionCarga())
                .toneladas(actual.getToneladas())
                .origen(actual.getOrigen())
                .destino(actual.getDestino())
                .fechaSolicitud(actual.getFechaSolicitud())
                .estado(estado)
                .build());
    }

    @Override
    public void eliminar(Long id) {
        Pedido actual = obtenerPorId(id);

        if (actual.getEstado() != EstadoPedido.REGISTRADO
                && actual.getEstado() != EstadoPedido.CANCELADO) {
            throw new ReglaNegocioException(
                    "No se puede eliminar un pedido que ya forma parte del flujo operativo; solo se permite eliminar pedidos REGISTRADOS o CANCELADOS"
            );
        }

        repository.eliminarPorId(id);
    }


    private void validar(Pedido pedido) {
        if (pedido.getToneladas() == null || pedido.getToneladas().compareTo(BigDecimal.ZERO) <= 0) {
            throw new ReglaNegocioException("Las toneladas deben ser mayores que cero");}

        String origen = pedido.getOrigen();
        String destino = pedido.getDestino();

        if (origen == null || origen.isBlank() || destino == null || destino.isBlank()) {
            throw new ReglaNegocioException("El origen y el destino son obligatorios");
        }

        if (origen.trim().equalsIgnoreCase(destino.trim())) {
            throw new ReglaNegocioException("El origen y el destino no pueden ser iguales");
        }
    }

    private void validarTransicion(EstadoPedido origen, EstadoPedido destino) {
        if (origen == null || destino == null) {
            throw new ReglaNegocioException("El estado del pedido es obligatorio");
        }
        if (origen == destino) {
            return; // Operacion idempotente: repetir el mismo estado no modifica el flujo.
        }

        boolean permitido = switch (origen) {
            case REGISTRADO -> destino == EstadoPedido.PROGRAMADO
                    || destino == EstadoPedido.CANCELADO;
            case PROGRAMADO -> destino == EstadoPedido.REGISTRADO
                    || destino == EstadoPedido.EN_VIAJE
                    || destino == EstadoPedido.CANCELADO;
            case EN_VIAJE -> destino == EstadoPedido.FINALIZADO
                    || destino == EstadoPedido.CANCELADO;
            case FINALIZADO, CANCELADO -> false;
        };

        if (!permitido) {
            throw new ReglaNegocioException(
                    "Transicion no permitida del pedido: " + origen + " -> " + destino
            );
        }
    }

    private void validarCliente(Long clienteId) {
        ClienteConsultaPort.ClienteOperacion cliente = clienteConsulta.buscarCliente(clienteId)
                .orElseThrow(() -> new ReglaNegocioException("El cliente indicado no existe"));

        if (!cliente.activo()) {
            throw new ReglaNegocioException("El cliente indicado se encuentra inactivo");
        }
    }
}
