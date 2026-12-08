package com.shsm.api.service;

import com.lowagie.text.pdf.PdfReader;
import com.lowagie.text.pdf.parser.PdfTextExtractor;
import com.shsm.api.entity.Contrato;
import com.shsm.api.repository.BeneficiarioRepository;
import com.shsm.api.repository.ContratoRepository;
import com.shsm.api.service.impl.DocxContratoService;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.junit.jupiter.api.extension.ExtendWith;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.Optional;
import java.util.zip.ZipInputStream;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class DocxContratoServiceTest {
    @Mock ContratoRepository contratos;
    @Mock BeneficiarioRepository beneficiarios;
    @Mock LocalFileStorageService storage;
    @InjectMocks DocxContratoService service;

    @ParameterizedTest
    @ValueSource(strings = {"MASCOTAS", "MUTUALISTA_MASCOTAS"})
    void generaDocumentoAunqueFaltenDatosDeMascota(String tipoPlan) throws Exception {
        Contrato contrato = MutualistaMascotasFixtures.contrato();
        contrato.getPlan().setTipoPlan(tipoPlan);
        contrato.setMascota(null);
        when(contratos.findById(contrato.getId())).thenReturn(Optional.of(contrato));
        when(storage.findVideoConsent(contrato.getPersona().getId())).thenReturn(Optional.empty());

        byte[] docx = service.generar(contrato.getId());

        assertThat(docx).isNotEmpty();
        String documento = documentXml(docx);
        assertThat(documento).startsWith("<?xml").contains("<w:document");
    }

    @Test
    void incluyeNombreTitularEnMutualistaDePersonas() throws Exception {
        Contrato contrato = MutualistaMascotasFixtures.contrato();
        contrato.getPlan().setTipoPlan("MUTUALISTA");
        contrato.setMascota(null);
        when(contratos.findById(contrato.getId())).thenReturn(Optional.of(contrato));
        when(storage.findVideoConsent(contrato.getPersona().getId())).thenReturn(Optional.empty());

        String documento = documentXml(service.generar(contrato.getId()));

        assertThat(documento).contains("ANA PEREZ LOPEZ").doesNotContain("llenar campo");
    }

    @Test
    void incluyeNombreTitularEnBloqueTitularDelPdfMutualista() throws Exception {
        Contrato contrato = MutualistaMascotasFixtures.contrato();
        contrato.getPlan().setTipoPlan("MUTUALISTA");
        contrato.setMascota(null);
        when(contratos.findById(contrato.getId())).thenReturn(Optional.of(contrato));
        when(storage.findVideoConsent(contrato.getPersona().getId())).thenReturn(Optional.empty());

        byte[] pdf = service.generarPdf(contrato.getId());
        StringBuilder texto = new StringBuilder();
        try (PdfReader reader = new PdfReader(pdf)) {
            PdfTextExtractor extractor = new PdfTextExtractor(reader);
            for (int pagina = 1; pagina <= reader.getNumberOfPages(); pagina++) {
                texto.append(extractor.getTextFromPage(pagina)).append(' ');
            }
        }

        int inicioBloqueTitular = texto.indexOf("CLIENTE TITULAR DEL CONTRATO");
        assertThat(inicioBloqueTitular).isGreaterThanOrEqualTo(0);
        assertThat(texto.substring(inicioBloqueTitular)).contains("ANA PEREZ LOPEZ");
    }

    private static String documentXml(byte[] docx) throws IOException {
        String documento = "";
        try (ZipInputStream zip = new ZipInputStream(new ByteArrayInputStream(docx))) {
            var entry = zip.getNextEntry();
            while (entry != null && !"word/document.xml".equals(entry.getName())) {
                entry = zip.getNextEntry();
            }
            if (entry != null) documento = new String(zip.readAllBytes(), StandardCharsets.UTF_8);
        }
        return documento;
    }
}