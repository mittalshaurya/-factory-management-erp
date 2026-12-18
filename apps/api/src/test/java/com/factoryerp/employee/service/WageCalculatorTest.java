package com.factoryerp.employee.service;

import com.factoryerp.employee.domain.AttendanceStatus;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;

class WageCalculatorTest {

    @Test
    void calculatesDailyWageUsingPresentPaidLeaveAndHalfDayWeights() {
        YearMonth month = YearMonth.of(2026, 12);
        Map<LocalDate, AttendanceStatus> attendance = Map.of(
                LocalDate.of(2026, 12, 1), AttendanceStatus.PRESENT,
                LocalDate.of(2026, 12, 2), AttendanceStatus.PAID_LEAVE,
                LocalDate.of(2026, 12, 3), AttendanceStatus.HALF_DAY,
                LocalDate.of(2026, 12, 4), AttendanceStatus.ABSENT
        );
        List<WageCalculator.DailyRate> rates = List.of(
                new WageCalculator.DailyRate(LocalDate.of(2026, 1, 1), null, new BigDecimal("800.00"))
        );

        WageCalculator.WagePreview result = WageCalculator.calculate(month, attendance, rates);

        assertEquals(1, result.presentDays());
        assertEquals(1, result.paidLeaveDays());
        assertEquals(1, result.halfDays());
        assertEquals(1, result.absentDays());
        assertEquals(new BigDecimal("2000.00"), result.totalAmount());
    }

    @Test
    void appliesTheRateThatWasEffectiveOnEachAttendanceDate() {
        YearMonth month = YearMonth.of(2026, 12);
        Map<LocalDate, AttendanceStatus> attendance = Map.of(
                LocalDate.of(2026, 12, 14), AttendanceStatus.PRESENT,
                LocalDate.of(2026, 12, 15), AttendanceStatus.PRESENT
        );
        List<WageCalculator.DailyRate> rates = List.of(
                new WageCalculator.DailyRate(LocalDate.of(2026, 1, 1),
                        LocalDate.of(2026, 12, 14), new BigDecimal("700.00")),
                new WageCalculator.DailyRate(LocalDate.of(2026, 12, 15),
                        null, new BigDecimal("800.00"))
        );

        WageCalculator.WagePreview result = WageCalculator.calculate(month, attendance, rates);

        assertEquals(new BigDecimal("1500.00"), result.totalAmount());
    }
}
