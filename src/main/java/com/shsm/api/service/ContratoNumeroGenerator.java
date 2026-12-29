package com.shsm.api.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

@Component
public class ContratoNumeroGenerator {

    private final JdbcTemplate jdbcTemplate;
    private final String query;

    public ContratoNumeroGenerator(
            JdbcTemplate jdbcTemplate,
            @Value("${app.database.next-contract-number-sql}") String query) {
        this.jdbcTemplate = jdbcTemplate;
        this.query = query;
    }

    public long siguiente() {
        Long consecutivo = jdbcTemplate.queryForObject(query, Long.class);
        if (consecutivo == null) {
            throw new IllegalStateException("No se pudo obtener el consecutivo del contrato.");
        }
        return consecutivo;
    }
}