package com.shsm.api.dto.contrato;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;

public record BeneficiarioRequest(

        String nombre,

        String apPaterno,

        String apMaterno,

        String fechaNacimiento,   // ISO date yyyy-MM-dd, opcional

        @Pattern(regexp = "^\\d{10}$", message = "El teléfono debe tener 10 dígitos")
        String telefono,

        @Email(message = "Correo inválido")
        String correo,

        Long parentescoId,

        @DecimalMin(value = "0.01", message = "El porcentaje debe ser mayor a 0")
        @DecimalMax(value = "100.00", message = "El porcentaje no puede superar 100")
        BigDecimal porcentajeCobertura,

        String caracteristicas,
        String fotoUrl,
        BigDecimal peso,
        String raza,
        Integer edad
) {
    public BeneficiarioRequest(
            String nombre,
            String apPaterno,
            String apMaterno,
            String fechaNacimiento,
            String telefono,
            String correo,
            Long parentescoId,
            BigDecimal porcentajeCobertura
    ) {
        this(nombre, apPaterno, apMaterno, fechaNacimiento, telefono, correo,
                parentescoId, porcentajeCobertura, null, null, null, null, null);
    }
}
