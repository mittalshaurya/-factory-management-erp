package com.factoryerp.quality.sourceforms;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record IncomingKraftPaperView(
        UUID id, String millName, String invoicePackingSlip,
        LocalDate receivedDate, String mentionedGsm, String mentionedBf, String averageGsm,
        String cobbValue, String rctValue, String ashPercentage, UUID inspectorAccountId, String inspectorUsername,
        Instant createdAt, List<IncomingKraftPaperReelInput> reels
) { }
