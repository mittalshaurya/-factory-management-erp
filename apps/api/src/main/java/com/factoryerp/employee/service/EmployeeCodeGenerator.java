package com.factoryerp.employee.service;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
@Component
public class EmployeeCodeGenerator {
 private final JdbcTemplate jdbc;
 public EmployeeCodeGenerator(JdbcTemplate jdbc){this.jdbc=jdbc;}
 public String next(){Long n=jdbc.queryForObject("select nextval('employee_code_seq')",Long.class);return "FM-"+String.format(java.util.Locale.ROOT,"%06d",n);}
}
