/**
 * Trigger to enqueue baseline capture when a Product Package is created.
 *
 * Uses a Queueable job to ensure:
 * 1. Baseline capture runs asynchronously - no interference with nCino processes
 * 2. Runs in its own transaction - failures don't affect PP creation
 * 3. Guaranteed execution - not blocked by other trigger logic
 *
 * The Queueable will:
 * - Find the proposed loan linked to this PP
 * - Find the existing loan via LoanRenewal records
 * - Capture baseline values for all shared collaterals, asset collaterals, and covenants
 */
trigger ProductPackageBaselineCaptureTrigger on LLC_BI__Product_Package__c (after insert) {

    if (!Trigger.isAfter || !Trigger.isInsert) {
        return;
    }

    // Collect Product Package IDs
    Set<Id> productPackageIds = new Set<Id>();

    for (LLC_BI__Product_Package__c pp : Trigger.new) {
        productPackageIds.add(pp.Id);
    }

    if (productPackageIds.isEmpty()) {
        return;
    }

    // Enqueue the baseline capture job
    // This runs asynchronously after the current transaction completes
    try {
        System.enqueueJob(new LoanMomentumBaselineCaptureQueueable(productPackageIds));
        System.debug(LoggingLevel.INFO,
            'ProductPackageBaselineCaptureTrigger: Enqueued baseline capture for ' +
            productPackageIds.size() + ' Product Package(s)');
    } catch (Exception e) {
        // Log error but don't block PP creation
        System.debug(LoggingLevel.ERROR,
            'ProductPackageBaselineCaptureTrigger: Failed to enqueue baseline capture - ' +
            e.getMessage());
    }
}
