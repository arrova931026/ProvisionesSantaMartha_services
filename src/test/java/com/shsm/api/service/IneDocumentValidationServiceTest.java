package com.shsm.api.service;

import com.shsm.api.dto.ocr.IneScanStatus;
import com.shsm.api.service.ocr.IneOcrText;
import com.shsm.api.service.ocr.IneOcrWord;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class IneDocumentValidationServiceTest {

    private final IneDocumentValidationService service = new IneDocumentValidationService(65);

    @Test
    void reconoceIneYExtraeLosCuatroCamposSinAfirmarAutenticidad() {
        var result = service.classifyAndExtract(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                        + "DOMICILIO CALLE FICTICIA 123 CURP GODE561231HDFXXX09 "
                        + "FECHA NACIMIENTO 31/12/1956 SECCION 1234"));

        assertThat(result.status()).isEqualTo(IneScanStatus.VALID_INE);
        assertThat(result.fullName()).isEqualTo("JUAN EJEMPLO");
        assertThat(result.address()).isEqualTo("CALLE FICTICIA 123");
        assertThat(result.birthDate()).isEqualTo("1956-12-31");
        assertThat(result.curp()).isEqualTo("GODE561231HDFXXX09");
        assertThat(result.warnings()).anyMatch(warning -> warning.contains("no certifica"));
    }

    @Test
    void clasificaPasaporteComoDocumentoNoIne() {
        var result = service.classifyAndExtract(words(
                "PASAPORTE MEXICANO SECRETARIA DE RELACIONES EXTERIORES DOCUMENTO OFICIAL"));

        assertThat(result.status()).isEqualTo(IneScanStatus.INVALID_DOCUMENT);
    }

    @Test
    void devuelveIncompletaCuandoFaltanCamposEnUnaIneReconocida() {
        var result = service.classifyAndExtract(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                    + "DOMICILIO CALLE FICTICIA CURP SECCION 1234"));

        assertThat(result.status()).isEqualTo(IneScanStatus.INCOMPLETE_DATA);
        assertThat(result.fieldsToReview()).contains("curp", "birthDate");
    }

    @Test
    void dejaInciertaUnaImagenSinTextoLegible() {
        var result = service.classifyAndExtract(new IneOcrText(List.of()));

        assertThat(result.status()).isEqualTo(IneScanStatus.DOCUMENT_UNCERTAIN);
    }

    @Test
    void distingueUnModeloIneNoCompatibleDeUnDocumentoGenerico() {
        var result = service.classifyAndExtract(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR CURP "
                        + "GODE561231HDFXXX09 DOCUMENTO"));

        assertThat(result.status()).isEqualTo(IneScanStatus.UNSUPPORTED_INE_MODEL);
    }

    @Test
    void marcaCurpParaRevisionCuandoNoCoincideConFechaDeNacimiento() {
        var result = service.classifyAndExtract(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                        + "DOMICILIO CALLE FICTICIA 123 CURP GODE561231HDFXXX09 "
                        + "FECHA NACIMIENTO 01/01/1956 SECCION 1234"));

        assertThat(result.status()).isEqualTo(IneScanStatus.INCOMPLETE_DATA);
        assertThat(result.fieldsToReview()).contains("curp");
        assertThat(result.warnings()).anyMatch(warning -> warning.contains("congruencia"));
    }

    private IneOcrText words(String text) {
        String[] parts = text.split("\\s+");
        List<IneOcrWord> words = new ArrayList<>();
        for (int index = 0; index < parts.length; index++) {
            words.add(new IneOcrWord(parts[index], 92, index * 80, index * 35, 70, 24));
        }
        return new IneOcrText(words);
    }
}