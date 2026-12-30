package com.shsm.api.controller;

import com.shsm.api.service.LocalFileStorageService;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.setup.MockMvcBuilders.standaloneSetup;

class IneFtpDocumentControllerTest {

    @Test
    void sirveElIneDesdeLaRutaCompatibleDeDocs() throws Exception {
        LocalFileStorageService storage = mock(LocalFileStorageService.class);
        byte[] image = {1, 2, 3};
        when(storage.loadIneDocument(7L, "INE.jpg")).thenReturn(image);
        MockMvc mvc = standaloneSetup(new IneFtpDocumentController(storage)).build();

        mvc.perform(get("/docs/7/INE.jpg"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.IMAGE_JPEG))
                .andExpect(content().bytes(image));
    }
}