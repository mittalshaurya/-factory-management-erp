package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.mock;

class MaintenanceMachineAttachmentControllerActivationTest {
    private final ApplicationContextRunner contextRunner = new ApplicationContextRunner()
            .withUserConfiguration(ControllerConfiguration.class);

    @Test
    void attachmentRoutesAreDisabledByDefault() {
        contextRunner.run(context ->
                assertTrue(context.getBeansOfType(MaintenanceMachineAttachmentController.class).isEmpty()));
    }

    @Test
    void attachmentRoutesAppearOnlyWhenExplicitlyEnabled() {
        contextRunner.withPropertyValues("erp.attachments.enabled=true").run(context ->
                assertEquals(1, context.getBeansOfType(MaintenanceMachineAttachmentController.class).size()));
    }

    @Configuration(proxyBeanMethods = false)
    @Import(MaintenanceMachineAttachmentController.class)
    static class ControllerConfiguration {
        @Bean
        MaintenanceMachineAttachmentService maintenanceMachineAttachmentService() {
            return mock(MaintenanceMachineAttachmentService.class);
        }
    }
}
