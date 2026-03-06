/**
 * Queueable job to capture baseline field values for shared records.
 * This runs asynchronously after Product Package creation to ensure:
 * 1. No interference with nCino's internal processes
 * 2. Runs in its own transaction - failures don't affect the main process
 * 3. 100% execution guarantee (not blocked by other trigger logic)
 *
 * Triggered by: ProductPackageBaselineCaptureTrigger (after insert on LLC_BI__Product_Package__c)
 *
 * Uses 'without sharing' because this Queueable job runs in system context
 * to capture baseline data for all relevant records regardless of user sharing rules.
 */
public without sharing class LoanMomentumBaselineCaptureQueueable implements Queueable {

    private Set<Id> productPackageIds;

    public LoanMomentumBaselineCaptureQueueable(Set<Id> productPackageIds) {
        this.productPackageIds = productPackageIds;
    }

    public void execute(QueueableContext context) {
        if (productPackageIds == null || productPackageIds.isEmpty()) {
            return;
        }

        try {
            // Query Product Packages with their loans
            // We need to find the proposed loan and existing loan for each PP
            Map<Id, Id> proposedLoanByPP = new Map<Id, Id>();
            Map<Id, Id> existingLoanByPP = new Map<Id, Id>();

            // FLS not enforced here because this runs in system context for async baseline capture
            // Get all loans linked to these Product Packages
            List<LLC_BI__Loan__c> loans = [
                SELECT Id, LLC_BI__Product_Package__c, LLC_BI__Product__c
                FROM LLC_BI__Loan__c
                WHERE LLC_BI__Product_Package__c IN :productPackageIds
            ];

            Set<Id> loanIds = new Set<Id>();
            for (LLC_BI__Loan__c loan : loans) {
                loanIds.add(loan.Id);
                // Store proposed loan (first loan found per PP)
                if (!proposedLoanByPP.containsKey(loan.LLC_BI__Product_Package__c)) {
                    proposedLoanByPP.put(loan.LLC_BI__Product_Package__c, loan.Id);
                }
            }

            // FLS not enforced here because this runs in system context for async baseline capture
            // Find existing loans via LoanRenewal records
            // The LoanRenewal links proposed loan (RenewalLoanId) to existing loan (ParentLoanId)
            for (LLC_BI__LoanRenewal__c renewal : [
                SELECT LLC_BI__RenewalLoanId__c, LLC_BI__ParentLoanId__c
                FROM LLC_BI__LoanRenewal__c
                WHERE LLC_BI__RenewalLoanId__c IN :loanIds
            ]) {
                // Find which PP this renewal belongs to
                for (LLC_BI__Loan__c loan : loans) {
                    if (loan.Id == renewal.LLC_BI__RenewalLoanId__c) {
                        existingLoanByPP.put(loan.LLC_BI__Product_Package__c, renewal.LLC_BI__ParentLoanId__c);
                        break;
                    }
                }
            }

            // Build capture requests for each PP that has both proposed and existing loans
            List<LoanMomentumBaselineCaptureAction.CaptureRequest> requests =
                new List<LoanMomentumBaselineCaptureAction.CaptureRequest>();

            for (Id ppId : productPackageIds) {
                Id proposedLoanId = proposedLoanByPP.get(ppId);
                Id existingLoanId = existingLoanByPP.get(ppId);

                if (proposedLoanId != null && existingLoanId != null) {
                    LoanMomentumBaselineCaptureAction.CaptureRequest req =
                        new LoanMomentumBaselineCaptureAction.CaptureRequest();
                    req.proposedLoanId = proposedLoanId;
                    req.existingLoanId = existingLoanId;
                    req.productPackageId = ppId;
                    requests.add(req);

                    System.debug(LoggingLevel.INFO,
                        'LoanMomentumBaselineCaptureQueueable: Queuing baseline capture for PP=' + ppId +
                        ', ProposedLoan=' + proposedLoanId + ', ExistingLoan=' + existingLoanId);
                }
            }

            // Execute baseline capture
            if (!requests.isEmpty()) {
                List<LoanMomentumBaselineCaptureAction.CaptureResult> results =
                    LoanMomentumBaselineCaptureAction.captureBaselines(requests);

                // Log results
                for (Integer i = 0; i < results.size(); i++) {
                    LoanMomentumBaselineCaptureAction.CaptureResult res = results[i];
                    LoanMomentumBaselineCaptureAction.CaptureRequest req = requests[i];

                    if (res.success) {
                        System.debug(LoggingLevel.INFO,
                            'LoanMomentumBaselineCaptureQueueable: SUCCESS for PP=' + req.productPackageId +
                            ' - ' + res.message);
                    } else {
                        System.debug(LoggingLevel.ERROR,
                            'LoanMomentumBaselineCaptureQueueable: FAILED for PP=' + req.productPackageId +
                            ' - ' + res.message);
                    }
                }
            } else {
                System.debug(LoggingLevel.INFO,
                    'LoanMomentumBaselineCaptureQueueable: No valid PP/Loan pairs found for baseline capture');
            }

        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR,
                'LoanMomentumBaselineCaptureQueueable: Exception - ' + e.getMessage() +
                '\nStack: ' + e.getStackTraceString());
        }
    }
}
