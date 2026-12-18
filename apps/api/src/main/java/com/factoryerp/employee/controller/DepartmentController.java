package com.factoryerp.employee.controller;

import com.factoryerp.employee.domain.Department;
import com.factoryerp.employee.repository.DepartmentRepository;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/departments")
public class DepartmentController {
    private final DepartmentRepository departments;

    public DepartmentController(DepartmentRepository departments) {
        this.departments = departments;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('employee:read')")
    public List<DepartmentView> list() {
        return departments.findAllByActiveTrueOrderByName().stream()
                .map(d -> new DepartmentView(d.getId(), d.getCode(), d.getName()))
                .toList();
    }

    public record DepartmentView(UUID id, String code, String name) {}
}
