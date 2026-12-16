package com.yankardev.sitrac.notificacion.service;

import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Locale;

import static org.junit.jupiter.api.Assertions.*;

class ConstanciaPdfServiceTest {

    private final ConstanciaPdfService service = new ConstanciaPdfService();

    @Test
    void generaConstanciaConCamposYGuardaEvidenciaFicticia() throws Exception {
        byte[] pdf = service.generar(9001L, 9002L, 9003L,
                "CLIENTE FICTICIO - PRUEBA", "2026-12-16");
        String contenido = new String(pdf, StandardCharsets.ISO_8859_1);
        assertTrue(contenido.startsWith("%PDF-1.4"));
        assertTrue(contenido.endsWith("%%EOF"));
        assertTrue(contenido.contains("Cliente: CLIENTE FICTICIO - PRUEBA"));
        assertTrue(contenido.contains("Pedido: 9003"));
        assertTrue(contenido.contains("Programación: 9002"));
        assertTrue(contenido.contains("Viaje: 9001"));
        assertTrue(contenido.contains("Fecha de finalización: 2026-12-16"));
        assertTrue(contenido.contains("Estado del servicio: FINALIZADO"));
        assertTrue(contenido.contains("/MediaBox [0 0 595 842]"));

        // No corresponde a un viaje real; tampoco contiene datos personales.
        Path destino = Path.of("target", "evidencias", "constancia-prueba-ficticia.pdf");
        Files.createDirectories(destino.getParent());
        Files.write(destino, pdf);
    }

    @Test
    void tablaXrefApuntaAObjetosPdfValidos() {
        String pdf = new String(service.generar(1L, 2L, 3L, "DEMO", "2026-12-16"),
                StandardCharsets.ISO_8859_1);
        int marca = pdf.lastIndexOf("startxref\n");
        assertTrue(marca >= 0);
        int inicioNumero = marca + "startxref\n".length();
        int xref = Integer.parseInt(pdf.substring(inicioNumero, pdf.indexOf('\n', inicioNumero)));
        assertTrue(pdf.startsWith("xref\n0 6\n", xref));
        String[] entradas = pdf.substring(xref).split("\n");
        for (int id = 1; id <= 5; id++) {
            int offset = Integer.parseInt(entradas[id + 2].substring(0, 10));
            assertTrue(pdf.startsWith(String.format(Locale.ROOT, "%d 0 obj\n", id), offset),
                    "Offset incorrecto del objeto " + id);
        }
        int objeto4 = pdf.indexOf("4 0 obj\n");
        int inicioStream = pdf.indexOf("stream\n", objeto4) + "stream\n".length();
        int finStream = pdf.indexOf("endstream", inicioStream);
        assertEquals(finStream - inicioStream, Integer.parseInt(
                pdf.substring(pdf.indexOf("/Length ", objeto4) + 8, pdf.indexOf(" >>", objeto4))));
    }

    @Test
    void manejaDatosOpcionalesYEscapaCaracteresPdf() {
        String pdf = new String(service.generar(1L, 2L, 3L, "Cliente (demo) \\ prueba", null),
                StandardCharsets.ISO_8859_1);
        assertTrue(pdf.contains("Cliente: Cliente \\(demo\\) \\\\ prueba"));
        assertTrue(pdf.contains("Fecha de finalización: No especificado"));
    }
}
