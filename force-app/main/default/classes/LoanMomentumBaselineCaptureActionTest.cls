/**
 * @description Test class for LoanMomentumBaselineCaptureAction
 * Covers the InvocableMethod for capturing baseline field values,
 * CaptureRequest/CaptureResult DTOs, error handling, and edge cases.
 */
@isTest
private class LoanMomentumBaselineCaptureActionTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();

        // Create proposed loan
        LLC_BI__Loan__c proposedLoan = TestDataFactory.createLoan()
            .withName('Proposed Loan')
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        // Create existing loan
        LLC_BI__Loan__c existingLoan = TestDataFactory.createLoan()
            .withName('Existing Loan')
            .noProductPackage()
            .noRelatedRecords()
            .build();

        // Create config (minimal - no level4/level2 with enableBaselineCapture)
        TestDataFactory.createConfig(TestDataFactory.getMinimalConfigJson());
    }

    // ============================================================
    // CAPTURE BASELINES TESTS
    // ============================================================

    @isTest
    static void testCaptureBaselines_MinimalConfig() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c proposedLoan = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Name LIKE '%Proposed%' LIMIT 1
        ];
        LLC_BI__Loan__c existingLoan = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Name LIKE '%Existing%' LIMIT 1
        ];

        LoanMomentumBaselineCaptureAction.CaptureRequest req =
            new LoanMomentumBaselineCaptureAction.CaptureRequest();
        req.proposedLoanId = proposedLoan.Id;
        req.existingLoanId = existingLoan.Id;
        req.productPackageId = pp.Id;

        Test.startTest();
        List<LoanMomentumBaselineCaptureAction.CaptureResult> results =
            LoanMomentumBaselineCaptureAction.captureBaselines(
                new List<LoanMomentumBaselineCaptureAction.CaptureRequest>{ req }
            );
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'Should return one result');
        LoanMomentumBaselineCaptureAction.CaptureResult result = results[0];
        Assert.isTrue(result.success, 'Should succeed with minimal config');
        Assert.areEqual(0, result.collateralsCaptured, 'Should have 0 collaterals (no Level4 config)');
        Assert.areEqual(0, result.assetCollateralsCaptured, 'Should have 0 asset collaterals');
        Assert.areEqual(0, result.covenantsCaptured, 'Should have 0 covenants (no Level2 with baseline)');
    }

    @isTest
    static void testCaptureBaselines_MultipleRequests() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c proposedLoan = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Name LIKE '%Proposed%' LIMIT 1
        ];
        LLC_BI__Loan__c existingLoan = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Name LIKE '%Existing%' LIMIT 1
        ];

        List<LoanMomentumBaselineCaptureAction.CaptureRequest> requests =
            new List<LoanMomentumBaselineCaptureAction.CaptureRequest>();

        // Create 2 capture requests
        for (Integer i = 0; i < 2; i++) {
            LoanMomentumBaselineCaptureAction.CaptureRequest req =
                new LoanMomentumBaselineCaptureAction.CaptureRequest();
            req.proposedLoanId = proposedLoan.Id;
            req.existingLoanId = existingLoan.Id;
            req.productPackageId = pp.Id;
            requests.add(req);
        }

        Test.startTest();
        List<LoanMomentumBaselineCaptureAction.CaptureResult> results =
            LoanMomentumBaselineCaptureAction.captureBaselines(requests);
        Test.stopTest();

        Assert.areEqual(2, results.size(), 'Should return result for each request');
        for (LoanMomentumBaselineCaptureAction.CaptureResult result : results) {
            Assert.isTrue(result.success, 'Each request should succeed');
        }
    }

    @isTest
    static void testCaptureBaselines_NoConfig() {
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c proposedLoan = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Name LIKE '%Proposed%' LIMIT 1
        ];
        LLC_BI__Loan__c existingLoan = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Name LIKE '%Existing%' LIMIT 1
        ];

        LoanMomentumBaselineCaptureAction.CaptureRequest req =
            new LoanMomentumBaselineCaptureAction.CaptureRequest();
        req.proposedLoanId = proposedLoan.Id;
        req.existingLoanId = existingLoan.Id;
        req.productPackageId = pp.Id;

        Test.startTest();
        List<LoanMomentumBaselineCaptureAction.CaptureResult> results =
            LoanMomentumBaselineCaptureAction.captureBaselines(
                new List<LoanMomentumBaselineCaptureAction.CaptureRequest>{ req }
            );
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'Should return one result');
        // When config is missing, loadConfig throws a QueryException.
        // The catch block sets success=false with "Error: ..." message.
        LoanMomentumBaselineCaptureAction.CaptureResult result = results[0];
        Assert.isFalse(result.success, 'Should fail without config');
        Assert.isNotNull(result.message, 'Should have an error message');
    }

    // ============================================================
    // DTO COVERAGE TESTS
    // ============================================================

    @isTest
    static void testCaptureRequestDto() {
        LoanMomentumBaselineCaptureAction.CaptureRequest req =
            new LoanMomentumBaselineCaptureAction.CaptureRequest();
        req.proposedLoanId = null;
        req.existingLoanId = null;
        req.productPackageId = null;

        Assert.isNull(req.proposedLoanId, 'proposedLoanId should be null');
        Assert.isNull(req.existingLoanId, 'existingLoanId should be null');
        Assert.isNull(req.productPackageId, 'productPackageId should be null');
    }

    @isTest
    static void testCaptureResultDto() {
        LoanMomentumBaselineCaptureAction.CaptureResult res =
            new LoanMomentumBaselineCaptureAction.CaptureResult();
        res.success = true;
        res.message = 'Test message';
        res.collateralsCaptured = 5;
        res.assetCollateralsCaptured = 3;
        res.covenantsCaptured = 2;

        Assert.isTrue(res.success, 'success should be true');
        Assert.areEqual('Test message', res.message, 'message should match');
        Assert.areEqual(5, res.collateralsCaptured, 'collateralsCaptured should be 5');
        Assert.areEqual(3, res.assetCollateralsCaptured, 'assetCollateralsCaptured should be 3');
        Assert.areEqual(2, res.covenantsCaptured, 'covenantsCaptured should be 2');
    }
}
