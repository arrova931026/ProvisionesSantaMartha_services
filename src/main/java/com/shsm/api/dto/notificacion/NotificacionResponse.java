package com.shsm.api.dto.notificacion;

import com.shsm.api.entity.Notificacion;

import java.time.OffsetDateTime;

public record NotificacionResponse(
        Long id,
        String tipo,
        String titulo,
        String cuerpo,
        Boolean leida,
        OffsetDateTime createdAt
) {
    public static NotificacionResponse from(Notificacion notificacion) {
        return new NotificacionResponse(
                notificacion.getId(),
                notificacion.getTipo(),
                notificacion.getTitulo(),
                notificacion.getCuerpo(),
                notificacion.getLeida(),
                notificacion.getCreatedAt()
        );
    }
}