package com.factoryerp.quality.catalog;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/quality/forms")
public class QualityFormCatalogController {
    @GetMapping
    @PreAuthorize("hasAuthority('quality:read')")
    public List<QualityFormDefinition> all() {
        return QualityFormCatalog.all();
    }

    @GetMapping("/{type}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityFormDefinition get(@PathVariable QualityFormType type) {
        return QualityFormCatalog.get(type);
    }
}
