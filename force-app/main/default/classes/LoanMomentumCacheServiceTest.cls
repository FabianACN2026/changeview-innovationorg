/**
 * @description Test class for LoanMomentumCacheService
 * Covers all cache operations: key building, CRUD, baseline capture,
 * child loans caching, bulk operations, and status polling.
 */
@isTest
private class LoanMomentumCacheServiceTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        // Create Product Package
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();

        // Create two loans under the same PP
        LLC_BI__Loan__c loan1 = TestDataFactory.createLoan()
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        LLC_BI__Loan__c loan2 = TestDataFactory.createLoan()
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        // Create config for dependent classes
        TestDataFactory.createConfig(TestDataFactory.getMinimalConfigJson());
    }

    // ============================================================
    // KEY BUILDER TESTS
    // ============================================================

    @isTest
    static void testBuildLoanComparisonKey_ValidId() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        String key = LoanMomentumCacheService.buildLoanComparisonKey(pp.Id);
        Test.stopTest();

        Assert.isNotNull(key, 'Key should not be null for valid Id');
        Assert.areEqual(String.valueOf(pp.Id), key, 'Key should equal string representation of Id');
    }

    @isTest
    static void testBuildLoanComparisonKey_NullId() {
        Test.startTest();
        String key = LoanMomentumCacheService.buildLoanComparisonKey(null);
        Test.stopTest();

        Assert.isNull(key, 'Key should be null for null Id');
    }

    @isTest
    static void testBuildLoanComparisonKeyForLoan_ValidId() {
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Test.startTest();
        String key = LoanMomentumCacheService.buildLoanComparisonKeyForLoan(loan.Id);
        Test.stopTest();

        Assert.isNotNull(key, 'Key should not be null for valid loan Id');
        Assert.areEqual(String.valueOf(loan.Id), key, 'Key should match loan Id string');
    }

    @isTest
    static void testBuildLoanComparisonKeyForLoan_NullId() {
        Test.startTest();
        String key = LoanMomentumCacheService.buildLoanComparisonKeyForLoan(null);
        Test.stopTest();

        Assert.isNull(key, 'Key should be null for null loan Id');
    }

    @isTest
    static void testBuildChildLoansKeyForLoan_ValidId() {
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Test.startTest();
        String key = LoanMomentumCacheService.buildChildLoansKeyForLoan(loan.Id);
        Test.stopTest();

        Assert.isNotNull(key, 'Child loans key should not be null');
        Assert.isTrue(key.endsWith('_CHILD_LOANS'), 'Child loans key should end with _CHILD_LOANS');
    }

    @isTest
    static void testBuildChildLoansKeyForLoan_NullId() {
        Test.startTest();
        String key = LoanMomentumCacheService.buildChildLoansKeyForLoan(null);
        Test.stopTest();

        Assert.isNull(key, 'Child loans key should be null for null Id');
    }

    @isTest
    static void testBuildBaselineKey_ValidInputs() {
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];
        // Use a made-up record Id for the third parameter
        Id fakeRecordId = loan.Id; // Reuse loan Id as a stand-in

        Test.startTest();
        String key = LoanMomentumCacheService.buildBaselineKey(loan.Id, 'COLLATERAL', fakeRecordId);
        Test.stopTest();

        Assert.isNotNull(key, 'Baseline key should not be null');
        Assert.isTrue(key.contains('COLLATERAL'), 'Key should contain recordType');
    }

    @isTest
    static void testBuildBaselineKey_NullInputs() {
        Test.startTest();
        String key1 = LoanMomentumCacheService.buildBaselineKey(null, 'COLLATERAL', null);
        String key2 = LoanMomentumCacheService.buildBaselineKey(null, null, null);
        Test.stopTest();

        Assert.isNull(key1, 'Key should be null when proposedLoanId is null');
        Assert.isNull(key2, 'Key should be null when all inputs are null');
    }

    @isTest
    static void testBuildBaselineKey_BlankRecordType() {
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Test.startTest();
        String key = LoanMomentumCacheService.buildBaselineKey(loan.Id, '', loan.Id);
        Test.stopTest();

        Assert.isNull(key, 'Key should be null when recordType is blank');
    }

    // ============================================================
    // LOAD LOAN COMPARISON TESTS
    // ============================================================

    @isTest
    static void testLoadLoanComparison_NoCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.loadLoanComparison(pp.Id, System.now());
        Test.stopTest();

        Assert.isNull(result, 'Should return null when no cache exists');
    }

    @isTest
    static void testLoadLoanComparison_NullId() {
        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.loadLoanComparison(null, System.now());
        Test.stopTest();

        Assert.isNull(result, 'Should return null for null product package Id');
    }

    @isTest
    static void testLoadLoanComparison_NullDatetime() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        // Create a READY cache
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.loadLoanComparison(pp.Id, null);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return cache when datetime is null (defaults to now)');
    }

    @isTest
    static void testLoadLoanComparison_ExpiredCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        // Save cache that expires in the past
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"test":true}', System.now().addDays(-1), '1.0.0', null
        );

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.loadLoanComparison(pp.Id, System.now());
        Test.stopTest();

        Assert.isNull(result, 'Should return null for expired cache');
    }

    @isTest
    static void testLoadLoanComparison_ReadyCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        // Save valid, non-expired cache
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"test":true}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.loadLoanComparison(pp.Id, System.now());
        Test.stopTest();

        Assert.isNotNull(result, 'Should return cache record when READY and not expired');
        Assert.areEqual(LoanMomentumCacheService.STATUS_READY, result.Status__c, 'Status should be READY');
    }

    @isTest
    static void testLoadLoanComparison_BuildingStatus() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        // Mark as building
        LoanMomentumCacheService.markBuilding(pp.Id, '1.0.0');

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.loadLoanComparison(pp.Id, System.now());
        Test.stopTest();

        Assert.isNull(result, 'Should return null for BUILDING status');
    }

    // ============================================================
    // SAVE LOAN COMPARISON TESTS
    // ============================================================

    @isTest
    static void testSaveLoanComparison_NewCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"data":"test"}', System.now().addDays(1), '1.0.0', null
        );
        Test.stopTest();

        Assert.isNotNull(result, 'Should return saved cache record');
        Assert.areEqual(LoanMomentumCacheService.STATUS_READY, result.Status__c, 'Status should be READY');
        Assert.isNull(result.Error_Message__c, 'Error message should be null on success');
    }

    @isTest
    static void testSaveLoanComparison_UpdateExisting() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        // First save
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"version":"1"}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        // Second save - should update existing record
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"version":"2"}', System.now().addDays(2), '1.0.1', null
        );
        Test.stopTest();

        Assert.isNotNull(result, 'Should return updated cache record');
        Assert.areEqual('{"version":"2"}', result.Cache_Payload__c, 'Payload should be updated');

        // Verify only one record exists (upsert, not duplicate insert)
        Integer count = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
              AND Unique_Key__c = :String.valueOf(pp.Id)
        ];
        Assert.areEqual(1, count, 'Should have exactly one PP-level cache record');
    }

    @isTest
    static void testSaveLoanComparison_WithError() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparison(
            pp.Id, null, System.now().addHours(1), '1.0.0', 'Something went wrong'
        );
        Test.stopTest();

        Assert.isNotNull(result, 'Should return cache record even on error');
        Assert.areEqual(LoanMomentumCacheService.STATUS_FAILED, result.Status__c, 'Status should be FAILED');
        Assert.areEqual('Something went wrong', result.Error_Message__c, 'Error message should be set');
        Assert.isNull(result.Cache_Payload__c, 'Payload should be null on error');
    }

    @isTest
    static void testSaveLoanComparison_NullId() {
        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparison(
            null, '{}', System.now().addDays(1), '1.0.0', null
        );
        Test.stopTest();

        Assert.isNull(result, 'Should return null for null product package Id');
    }

    // ============================================================
    // MARK BUILDING TESTS
    // ============================================================

    @isTest
    static void testMarkBuilding_NewRecord() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        LoanMomentumCacheService.markBuilding(pp.Id, '1.0.0');
        Test.stopTest();

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Status__c, Built_By_Engine_Version__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
              AND Unique_Key__c = :String.valueOf(pp.Id)
        ];
        Assert.areEqual(1, rows.size(), 'Should have one PP-level row');
        Assert.areEqual(LoanMomentumCacheService.STATUS_BUILDING, rows[0].Status__c, 'Status should be BUILDING');
        Assert.areEqual('1.0.0', rows[0].Built_By_Engine_Version__c, 'Version should match');
    }

    @isTest
    static void testMarkBuilding_NullId() {
        Test.startTest();
        LoanMomentumCacheService.markBuilding(null, '1.0.0');
        Test.stopTest();

        // Should not throw and should not create any records
        Integer count = [SELECT COUNT() FROM Loan_Momentum_Cache__c];
        Assert.areEqual(0, count, 'No cache records should exist');
    }

    @isTest
    static void testMarkBuilding_ClearsPerLoanCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];

        // Create per-loan cache records
        for (LLC_BI__Loan__c loan : loans) {
            LoanMomentumCacheService.saveLoanComparisonForLoan(
                loan.Id, pp.Id, '{"loan":"data"}', System.now().addDays(1), '1.0.0', null
            );
        }

        Integer beforeCount = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
        ];
        Assert.isTrue(beforeCount > 0, 'Should have per-loan cache records before marking building');

        Test.startTest();
        LoanMomentumCacheService.markBuilding(pp.Id, '1.0.0');
        Test.stopTest();

        // Verify per-loan records are deleted but PP-level remains
        List<Loan_Momentum_Cache__c> remainingRows = [
            SELECT Unique_Key__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
        ];

        // Only the PP-level row should remain
        Assert.areEqual(1, remainingRows.size(), 'Only PP-level row should remain after markBuilding');
        Assert.areEqual(String.valueOf(pp.Id), remainingRows[0].Unique_Key__c, 'Remaining row should be PP-level');
    }

    // ============================================================
    // DELETE ALL LOAN CACHE TESTS
    // ============================================================

    @isTest
    static void testDeleteAllLoanCacheForProductPackage_NullId() {
        Test.startTest();
        LoanMomentumCacheService.deleteAllLoanCacheForProductPackage(null);
        Test.stopTest();

        // Should not throw
        Assert.isTrue(true, 'Should handle null Id gracefully');
    }

    // ============================================================
    // PER-LOAN SAVE TESTS
    // ============================================================

    @isTest
    static void testSaveLoanComparisonForLoan_Success() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, '{"loanPair":"data"}', System.now().addDays(1), '1.0.0', null
        );
        Test.stopTest();

        Assert.isNotNull(result, 'Should return cache record');
        Assert.areEqual(LoanMomentumCacheService.STATUS_READY, result.Status__c, 'Status should be READY');
        Assert.areEqual('{"loanPair":"data"}', result.Cache_Payload__c, 'Payload should match');
    }

    @isTest
    static void testSaveLoanComparisonForLoan_WithError() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, null, System.now().addHours(1), '1.0.0', 'Loan processing error'
        );
        Test.stopTest();

        Assert.isNotNull(result, 'Should return cache record even with error');
        Assert.areEqual(LoanMomentumCacheService.STATUS_FAILED, result.Status__c, 'Status should be FAILED');
        Assert.areEqual('Loan processing error', result.Error_Message__c, 'Error message should be set');
    }

    @isTest
    static void testSaveLoanComparisonForLoan_NullLoanId() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparisonForLoan(
            null, pp.Id, '{}', System.now().addDays(1), '1.0.0', null
        );
        Test.stopTest();

        Assert.isNull(result, 'Should return null for null loan Id');
    }

    @isTest
    static void testSaveLoanComparisonForLoan_UpdateExisting() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        // First save
        LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, '{"v":"1"}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        // Second save - should update
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, '{"v":"2"}', System.now().addDays(2), '1.0.1', null
        );
        Test.stopTest();

        Assert.areEqual('{"v":"2"}', result.Cache_Payload__c, 'Payload should be updated');
    }

    // ============================================================
    // LOAD LOAN COMPARISONS FOR PP TESTS
    // ============================================================

    @isTest
    static void testLoadLoanComparisonsForProductPackage_NoCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        List<Loan_Momentum_Cache__c> results = LoanMomentumCacheService.loadLoanComparisonsForProductPackage(
            pp.Id, System.now()
        );
        Test.stopTest();

        Assert.isNotNull(results, 'Should return empty list, not null');
        Assert.areEqual(0, results.size(), 'Should have no results when no cache exists');
    }

    @isTest
    static void testLoadLoanComparisonsForProductPackage_NullId() {
        Test.startTest();
        List<Loan_Momentum_Cache__c> results = LoanMomentumCacheService.loadLoanComparisonsForProductPackage(
            null, System.now()
        );
        Test.stopTest();

        Assert.isNotNull(results, 'Should return empty list for null Id');
        Assert.areEqual(0, results.size(), 'Should have no results');
    }

    @isTest
    static void testLoadLoanComparisonsForProductPackage_ExcludesPpRow() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];

        // Save PP-level cache
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"ppData":"test"}', System.now().addDays(1), '1.0.0', null
        );

        // Save per-loan caches
        for (LLC_BI__Loan__c loan : loans) {
            LoanMomentumCacheService.saveLoanComparisonForLoan(
                loan.Id, pp.Id, '{"loanData":"test"}', System.now().addDays(1), '1.0.0', null
            );
        }

        Test.startTest();
        List<Loan_Momentum_Cache__c> results = LoanMomentumCacheService.loadLoanComparisonsForProductPackage(
            pp.Id, System.now()
        );
        Test.stopTest();

        Assert.areEqual(loans.size(), results.size(), 'Should return only per-loan rows, excluding PP row');
        for (Loan_Momentum_Cache__c row : results) {
            Assert.areNotEqual(String.valueOf(pp.Id), row.Unique_Key__c,
                'PP-level row should not be included');
        }
    }

    @isTest
    static void testLoadLoanComparisonsForProductPackage_NullDatetime() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, '{"test":"data"}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        List<Loan_Momentum_Cache__c> results = LoanMomentumCacheService.loadLoanComparisonsForProductPackage(
            pp.Id, null
        );
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'Should return results when datetime is null');
    }

    // ============================================================
    // CACHE STATUS TESTS
    // ============================================================

    @isTest
    static void testGetCacheStatus_NoCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        LoanMomentumCacheService.CacheStatusDto status = LoanMomentumCacheService.getCacheStatus(pp.Id);
        Test.stopTest();

        Assert.isNotNull(status, 'Should return DTO even when no cache exists');
        Assert.isNull(status.status, 'Status should be null');
        Assert.isNull(status.errorMessage, 'Error message should be null');
        Assert.isNull(status.lastBuiltOn, 'Last built on should be null');
    }

    @isTest
    static void testGetCacheStatus_NullId() {
        Test.startTest();
        LoanMomentumCacheService.CacheStatusDto status = LoanMomentumCacheService.getCacheStatus(null);
        Test.stopTest();

        Assert.isNotNull(status, 'Should return DTO for null Id');
        Assert.isNull(status.status, 'Status should be null');
    }

    @isTest
    static void testGetCacheStatus_ReadyStatus() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"data":"ready"}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        LoanMomentumCacheService.CacheStatusDto status = LoanMomentumCacheService.getCacheStatus(pp.Id);
        Test.stopTest();

        Assert.areEqual(LoanMomentumCacheService.STATUS_READY, status.status, 'Status should be READY');
        Assert.isNull(status.errorMessage, 'Error message should be null');
        Assert.isNotNull(status.lastBuiltOn, 'Last built on should be set');
    }

    @isTest
    static void testGetCacheStatus_BuildingStatus() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        LoanMomentumCacheService.markBuilding(pp.Id, '1.0.0');

        Test.startTest();
        LoanMomentumCacheService.CacheStatusDto status = LoanMomentumCacheService.getCacheStatus(pp.Id);
        Test.stopTest();

        Assert.areEqual(LoanMomentumCacheService.STATUS_BUILDING, status.status, 'Status should be BUILDING');
    }

    @isTest
    static void testGetCacheStatus_FailedStatus() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, null, System.now().addHours(1), '1.0.0', 'Config missing'
        );

        Test.startTest();
        LoanMomentumCacheService.CacheStatusDto status = LoanMomentumCacheService.getCacheStatus(pp.Id);
        Test.stopTest();

        Assert.areEqual(LoanMomentumCacheService.STATUS_FAILED, status.status, 'Status should be FAILED');
        Assert.areEqual('Config missing', status.errorMessage, 'Error message should match');
    }

    // ============================================================
    // CHILD LOANS CACHE TESTS
    // ============================================================

    @isTest
    static void testSaveAndLoadChildLoansForLoan() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];
        String childLoansJson = '[{"childType":"limit","fields":[]}]';

        Test.startTest();
        LoanMomentumCacheService.saveChildLoansForLoan(
            loan.Id, pp.Id, childLoansJson, System.now().addDays(1), '1.0.0'
        );

        String loaded = LoanMomentumCacheService.loadChildLoansForLoan(loan.Id, System.now());
        Test.stopTest();

        Assert.isNotNull(loaded, 'Should load saved child loans');
        Assert.areEqual(childLoansJson, loaded, 'Loaded payload should match saved');
    }

    @isTest
    static void testSaveChildLoansForLoan_NullInputs() {
        Test.startTest();
        // Null loan Id
        LoanMomentumCacheService.saveChildLoansForLoan(null, null, '{}', System.now().addDays(1), '1.0.0');
        // Blank JSON
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];
        LoanMomentumCacheService.saveChildLoansForLoan(loan.Id, null, '', System.now().addDays(1), '1.0.0');
        Test.stopTest();

        // No records should be created
        Integer count = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_CHILD_LOANS
        ];
        Assert.areEqual(0, count, 'No child loans cache records should exist');
    }

    @isTest
    static void testLoadChildLoansForLoan_NullId() {
        Test.startTest();
        String result = LoanMomentumCacheService.loadChildLoansForLoan(null, System.now());
        Test.stopTest();

        Assert.isNull(result, 'Should return null for null loan Id');
    }

    @isTest
    static void testLoadChildLoansForLoan_ExpiredCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        // Save expired child loans
        LoanMomentumCacheService.saveChildLoansForLoan(
            loan.Id, pp.Id, '[{"test":"expired"}]', System.now().addDays(-1), '1.0.0'
        );

        Test.startTest();
        String result = LoanMomentumCacheService.loadChildLoansForLoan(loan.Id, System.now());
        Test.stopTest();

        Assert.isNull(result, 'Should return null for expired child loans cache');
    }

    // ============================================================
    // BULK LOAD CHILD LOANS TESTS
    // ============================================================

    @isTest
    static void testBulkLoadChildLoansForLoans_MultipleLoans() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];

        // Save child loans for each loan
        for (LLC_BI__Loan__c loan : loans) {
            LoanMomentumCacheService.saveChildLoansForLoan(
                loan.Id, pp.Id, '{"loan":"' + loan.Id + '"}', System.now().addDays(1), '1.0.0'
            );
        }

        Set<Id> loanIds = new Set<Id>();
        for (LLC_BI__Loan__c loan : loans) {
            loanIds.add(loan.Id);
        }

        Test.startTest();
        Map<Id, String> results = LoanMomentumCacheService.bulkLoadChildLoansForLoans(loanIds, System.now());
        Test.stopTest();

        Assert.areEqual(loans.size(), results.size(), 'Should return results for all loans');
        for (LLC_BI__Loan__c loan : loans) {
            Assert.isTrue(results.containsKey(loan.Id), 'Should have result for loan: ' + loan.Id);
        }
    }

    @isTest
    static void testBulkLoadChildLoansForLoans_NullInputs() {
        Test.startTest();
        Map<Id, String> result1 = LoanMomentumCacheService.bulkLoadChildLoansForLoans(null, System.now());
        Map<Id, String> result2 = LoanMomentumCacheService.bulkLoadChildLoansForLoans(new Set<Id>(), System.now());
        Test.stopTest();

        Assert.isNotNull(result1, 'Should return empty map for null input');
        Assert.areEqual(0, result1.size(), 'Map should be empty');
        Assert.isNotNull(result2, 'Should return empty map for empty set');
        Assert.areEqual(0, result2.size(), 'Map should be empty');
    }

    @isTest
    static void testBulkLoadChildLoansForLoans_NullDatetime() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        LoanMomentumCacheService.saveChildLoansForLoan(
            loan.Id, pp.Id, '{"test":"data"}', System.now().addDays(1), '1.0.0'
        );

        Test.startTest();
        Map<Id, String> results = LoanMomentumCacheService.bulkLoadChildLoansForLoans(
            new Set<Id>{ loan.Id }, null
        );
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'Should return results with null datetime');
    }

    // ============================================================
    // BASELINE VALUE TESTS
    // ============================================================

    @isTest
    static void testSaveBaselineValues_Success() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Map<String, Object> fieldValues = new Map<String, Object>{
            'Name' => 'Test Collateral',
            'LLC_BI__Value__c' => 500000
        };

        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveBaselineValues(
            loan.Id, pp.Id, 'COLLATERAL', loan.Id, fieldValues
        );
        Test.stopTest();

        Assert.isNotNull(result, 'Should return saved baseline record');
        Assert.areEqual(LoanMomentumCacheService.STATUS_READY, result.Status__c, 'Status should be READY');
        Assert.areEqual(LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES, result.Cache_Type__c,
            'Cache type should be BASELINE_VALUES');
    }

    @isTest
    static void testSaveBaselineValues_DoesNotOverwrite() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Map<String, Object> originalValues = new Map<String, Object>{ 'Name' => 'Original' };
        Map<String, Object> newValues = new Map<String, Object>{ 'Name' => 'Updated' };

        // First save
        LoanMomentumCacheService.saveBaselineValues(
            loan.Id, pp.Id, 'COLLATERAL', loan.Id, originalValues
        );

        Test.startTest();
        // Second save - should NOT overwrite
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveBaselineValues(
            loan.Id, pp.Id, 'COLLATERAL', loan.Id, newValues
        );
        Test.stopTest();

        Assert.isNull(result, 'Should return null when baseline already exists (no overwrite)');

        // Verify original value is preserved
        String key = LoanMomentumCacheService.buildBaselineKey(loan.Id, 'COLLATERAL', loan.Id);
        Loan_Momentum_Cache__c cached = [
            SELECT Cache_Payload__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES
            LIMIT 1
        ];
        Assert.isTrue(cached.Cache_Payload__c.contains('Original'),
            'Original baseline value should be preserved');
    }

    @isTest
    static void testSaveBaselineValues_NullInputs() {
        Test.startTest();
        Loan_Momentum_Cache__c result = LoanMomentumCacheService.saveBaselineValues(
            null, null, null, null, null
        );
        Test.stopTest();

        Assert.isNull(result, 'Should return null for null inputs');
    }

    // ============================================================
    // BULK BASELINE SAVE TESTS
    // ============================================================

    @isTest
    static void testSaveBaselineValuesBulk_Success() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];
        LLC_BI__Loan__c proposedLoan = loans[0];

        Map<Id, Map<String, Object>> fieldValuesByRecordId = new Map<Id, Map<String, Object>>();
        for (LLC_BI__Loan__c loan : loans) {
            fieldValuesByRecordId.put(loan.Id, new Map<String, Object>{ 'Name' => 'Baseline ' + loan.Id });
        }

        Test.startTest();
        LoanMomentumCacheService.saveBaselineValuesBulk(
            proposedLoan.Id, pp.Id, 'COVENANT', fieldValuesByRecordId
        );
        Test.stopTest();

        Integer count = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES
        ];
        Assert.areEqual(loans.size(), count, 'Should have saved baselines for all records');
    }

    @isTest
    static void testSaveBaselineValuesBulk_SkipsExisting() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];
        LLC_BI__Loan__c proposedLoan = loans[0];

        // Save baseline for first loan record
        LoanMomentumCacheService.saveBaselineValues(
            proposedLoan.Id, pp.Id, 'COVENANT', loans[0].Id,
            new Map<String, Object>{ 'Name' => 'Original First' }
        );

        // Now bulk save for all loans - first should be skipped
        Map<Id, Map<String, Object>> fieldValuesByRecordId = new Map<Id, Map<String, Object>>();
        for (LLC_BI__Loan__c loan : loans) {
            fieldValuesByRecordId.put(loan.Id, new Map<String, Object>{ 'Name' => 'Bulk ' + loan.Id });
        }

        Test.startTest();
        LoanMomentumCacheService.saveBaselineValuesBulk(
            proposedLoan.Id, pp.Id, 'COVENANT', fieldValuesByRecordId
        );
        Test.stopTest();

        // Verify first loan still has original value
        String key = LoanMomentumCacheService.buildBaselineKey(proposedLoan.Id, 'COVENANT', loans[0].Id);
        Loan_Momentum_Cache__c cached = [
            SELECT Cache_Payload__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
            LIMIT 1
        ];
        Assert.isTrue(cached.Cache_Payload__c.contains('Original First'),
            'Original baseline should be preserved for existing record');
    }

    @isTest
    static void testSaveBaselineValuesBulk_NullInputs() {
        Test.startTest();
        LoanMomentumCacheService.saveBaselineValuesBulk(null, null, null, null);
        LoanMomentumCacheService.saveBaselineValuesBulk(null, null, 'TEST', new Map<Id, Map<String, Object>>());
        Test.stopTest();

        // Should not throw
        Assert.isTrue(true, 'Should handle null inputs gracefully');
    }

    // ============================================================
    // SAVE ALL BASELINES BULK TESTS
    // ============================================================

    @isTest
    static void testSaveAllBaselinesBulk_Success() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];

        List<LoanMomentumCacheService.BaselineRecord> baselines = new List<LoanMomentumCacheService.BaselineRecord>();
        for (LLC_BI__Loan__c loan : loans) {
            LoanMomentumCacheService.BaselineRecord br = new LoanMomentumCacheService.BaselineRecord();
            br.proposedLoanId = loan.Id;
            br.recordType = 'COLLATERAL';
            br.recordId = loan.Id;
            br.fieldValues = new Map<String, Object>{ 'Name' => 'Baseline ' + loan.Id };
            baselines.add(br);
        }

        Test.startTest();
        LoanMomentumCacheService.saveAllBaselinesBulk(pp.Id, baselines);
        Test.stopTest();

        Integer count = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES
        ];
        Assert.areEqual(loans.size(), count, 'Should have saved all baseline records');
    }

    @isTest
    static void testSaveAllBaselinesBulk_NullInputs() {
        Test.startTest();
        LoanMomentumCacheService.saveAllBaselinesBulk(null, null);
        LoanMomentumCacheService.saveAllBaselinesBulk(null, new List<LoanMomentumCacheService.BaselineRecord>());
        Test.stopTest();

        Assert.isTrue(true, 'Should handle null inputs gracefully');
    }

    @isTest
    static void testSaveAllBaselinesBulk_SkipsInvalidRecords() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        List<LoanMomentumCacheService.BaselineRecord> baselines = new List<LoanMomentumCacheService.BaselineRecord>();
        // Add record with null proposedLoanId
        LoanMomentumCacheService.BaselineRecord brNull = new LoanMomentumCacheService.BaselineRecord();
        brNull.proposedLoanId = null;
        brNull.recordType = 'COLLATERAL';
        brNull.recordId = null;
        baselines.add(brNull);

        // Add record with blank recordType
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];
        LoanMomentumCacheService.BaselineRecord brBlank = new LoanMomentumCacheService.BaselineRecord();
        brBlank.proposedLoanId = loan.Id;
        brBlank.recordType = '';
        brBlank.recordId = loan.Id;
        baselines.add(brBlank);

        Test.startTest();
        LoanMomentumCacheService.saveAllBaselinesBulk(pp.Id, baselines);
        Test.stopTest();

        Integer count = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES
        ];
        Assert.areEqual(0, count, 'Should not save records with invalid keys');
    }

    // ============================================================
    // LOAD BASELINE VALUES TESTS
    // ============================================================

    @isTest
    static void testLoadBaselineValues_Success() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];
        LLC_BI__Loan__c proposedLoan = loans[0];

        // Save baselines
        for (LLC_BI__Loan__c loan : loans) {
            LoanMomentumCacheService.saveBaselineValues(
                proposedLoan.Id, pp.Id, 'COVENANT', loan.Id,
                new Map<String, Object>{ 'Name' => 'Baseline ' + loan.Id }
            );
        }

        Set<Id> recordIds = new Set<Id>();
        for (LLC_BI__Loan__c loan : loans) {
            recordIds.add(loan.Id);
        }

        Test.startTest();
        Map<Id, Map<String, Object>> results = LoanMomentumCacheService.loadBaselineValues(
            proposedLoan.Id, 'COVENANT', recordIds
        );
        Test.stopTest();

        Assert.areEqual(loans.size(), results.size(), 'Should load baselines for all records');
        for (LLC_BI__Loan__c loan : loans) {
            Assert.isTrue(results.containsKey(loan.Id), 'Should have baseline for record: ' + loan.Id);
            Assert.isTrue(results.get(loan.Id).containsKey('Name'), 'Baseline should contain Name field');
        }
    }

    @isTest
    static void testLoadBaselineValues_NullInputs() {
        Test.startTest();
        Map<Id, Map<String, Object>> result1 = LoanMomentumCacheService.loadBaselineValues(null, null, null);
        Map<Id, Map<String, Object>> result2 = LoanMomentumCacheService.loadBaselineValues(null, 'TEST', new Set<Id>());
        Test.stopTest();

        Assert.isNotNull(result1, 'Should return empty map for null inputs');
        Assert.areEqual(0, result1.size(), 'Map should be empty');
        Assert.areEqual(0, result2.size(), 'Map should be empty for empty set');
    }

    // ============================================================
    // DELETE BASELINE VALUES TESTS
    // ============================================================

    @isTest
    static void testDeleteBaselineValuesForProductPackage_Success() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        // Save baseline
        LoanMomentumCacheService.saveBaselineValues(
            loan.Id, pp.Id, 'COLLATERAL', loan.Id,
            new Map<String, Object>{ 'Name' => 'ToDelete' }
        );

        Integer before = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES
        ];
        Assert.isTrue(before > 0, 'Should have baseline records before delete');

        Test.startTest();
        LoanMomentumCacheService.deleteBaselineValuesForProductPackage(pp.Id);
        Test.stopTest();

        Integer after = [
            SELECT COUNT()
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES
        ];
        Assert.areEqual(0, after, 'All baseline records should be deleted');
    }

    @isTest
    static void testDeleteBaselineValuesForProductPackage_NullId() {
        Test.startTest();
        LoanMomentumCacheService.deleteBaselineValuesForProductPackage(null);
        Test.stopTest();

        // Should not throw
        Assert.isTrue(true, 'Should handle null Id gracefully');
    }

    // ============================================================
    // CONSTANTS VERIFICATION
    // ============================================================

    @isTest
    static void testConstants() {
        Assert.areEqual('LOAN_COMPARISON', LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON,
            'CACHE_TYPE_LOAN_COMPARISON should be LOAN_COMPARISON');
        Assert.areEqual('BASELINE_VALUES', LoanMomentumCacheService.CACHE_TYPE_BASELINE_VALUES,
            'CACHE_TYPE_BASELINE_VALUES should be BASELINE_VALUES');
        Assert.areEqual('CHILD_LOANS', LoanMomentumCacheService.CACHE_TYPE_CHILD_LOANS,
            'CACHE_TYPE_CHILD_LOANS should be CHILD_LOANS');
        Assert.areEqual('READY', LoanMomentumCacheService.STATUS_READY,
            'STATUS_READY should be READY');
        Assert.areEqual('BUILDING', LoanMomentumCacheService.STATUS_BUILDING,
            'STATUS_BUILDING should be BUILDING');
        Assert.areEqual('FAILED', LoanMomentumCacheService.STATUS_FAILED,
            'STATUS_FAILED should be FAILED');
    }

    // ============================================================
    // DTO COVERAGE
    // ============================================================

    @isTest
    static void testCacheStatusDto() {
        LoanMomentumCacheService.CacheStatusDto dto = new LoanMomentumCacheService.CacheStatusDto();
        dto.status = 'READY';
        dto.errorMessage = 'test';
        dto.lastBuiltOn = System.now();

        Assert.areEqual('READY', dto.status, 'DTO status should be accessible');
        Assert.areEqual('test', dto.errorMessage, 'DTO errorMessage should be accessible');
        Assert.isNotNull(dto.lastBuiltOn, 'DTO lastBuiltOn should be accessible');
    }

    @isTest
    static void testBaselineRecordDto() {
        LoanMomentumCacheService.BaselineRecord br = new LoanMomentumCacheService.BaselineRecord();
        br.proposedLoanId = null;
        br.recordType = 'COLLATERAL';
        br.recordId = null;
        br.fieldValues = new Map<String, Object>{ 'test' => 'value' };

        Assert.areEqual('COLLATERAL', br.recordType, 'BaselineRecord recordType should be accessible');
        Assert.isNotNull(br.fieldValues, 'BaselineRecord fieldValues should be accessible');
    }
}
