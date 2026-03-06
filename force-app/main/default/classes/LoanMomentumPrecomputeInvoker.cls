public with sharing class LoanMomentumPrecomputeInvoker {

    // ============================================
    // 1) LWC entry point: manual refresh / sync
    // ============================================
    @AuraEnabled
    public static void refreshLoanMomentum(Id productPackageId) {
        if (productPackageId == null) {
            throw new AuraHandledException('Product Package ID is required.');
        }

        try {
            // Re-use the existing queueable job helper
            LoanMomentumPrecomputeJob.enqueue(productPackageId);
        } catch (AuraHandledException e) {
            throw e;
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in refreshLoanMomentum: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }
    }

    // ============================================
    // 2) Flow entry point (unchanged)
    // ============================================
    @InvocableMethod(
        label='Build Loan Momentum Cache'
        description='Precompute Loan Momentum comparison cache for the given Product Package(s).'
    )
    public static void build(List<Id> productPackageIds) {
        if (productPackageIds == null) {
            return;
        }

        for (Id ppId : productPackageIds) {
            if (ppId != null) {
                System.enqueueJob(new LoanMomentumPrecomputeJob(ppId));
            }
        }
    }
}
