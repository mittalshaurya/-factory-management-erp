package com.factoryerp.integration.quality;

/** Read-only Quality-owned finished-box disposition summary consumed by Production. */
public interface ProductionJobCardQualityLookup {
    CompletionSnapshot findCompletionSnapshot(String jobCardReference);

    record CompletionSnapshot(long totalBoxes, long approvedBoxes, long pendingBoxes,
                              long heldBoxes, long rejectedBoxes) {
        public boolean allBoxesApproved() {
            return totalBoxes > 0 && approvedBoxes == totalBoxes
                    && pendingBoxes == 0 && heldBoxes == 0 && rejectedBoxes == 0;
        }
    }
}