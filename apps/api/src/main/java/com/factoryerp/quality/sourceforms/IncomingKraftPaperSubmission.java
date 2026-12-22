package com.factoryerp.quality.sourceforms;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;

public record IncomingKraftPaperSubmission(
        @NotNull LocalDate reportDate,
        @Size(max = 200) String millName,
        @Size(max = 120) String invoicePackingSlip,
        LocalDate receivedDate,
        @Size(max = 40) String mentionedGsm,
        @Size(max = 40) String mentionedBf,
        @Size(max = 40) String averageGsm,
        @Size(max = 40) String cobbValue,
        @Size(max = 40) String rctValue,
        @Size(max = 40) String ashPercentage,
        @NotNull @Size(min = 1, max = 200) @Valid List<IncomingKraftPaperReelInput> reels
) { }
