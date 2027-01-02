package com.shsm.api.dto.panel;

public record AgenteResumenResponse(
        Long usuarioId,
        Long personaId,
        String username,
        String nombre,
        String correo
) {
}