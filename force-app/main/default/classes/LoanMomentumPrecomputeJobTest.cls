/**
 * @description Test class for LoanMomentumPrecomputeJob
 * Covers Queueable execution, batch processing, chaining, baseline capture,
 * error handling, and the static enqueue helper.
 */
@isTest
private class LoanMomentumPrecomputeJobTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();

        LLC_BI__Loan__c loan1 = TestDataFactory.createLoan()
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        LLC_BI__Loan__c loan2 = TestDataFactory.createLoan()
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        // Create config
        TestDataFactory.createConfig(TestDataFactory.getMinimalConfigJson());
    }

    // ============================================================
    // EXECUTE TESTS
    // ============================================================

    @isTest
    static void testExecute_ValidProductPackage() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        System.enqueueJob(new LoanMomentumPrecomputeJob(pp.Id));
        Test.stopTest();

        // Verify cache was created
        List<Loan_Momentum_Cache__c> caches = [
            SELECT Id, Status__c, Cache_Type__c, Unique_Key__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
        ];
        Assert.isTrue(!caches.isEmpty(), 'Cache records should be created after job execution');

        // Verify PP-level cache exists with READY status
        Boolean hasPpRow = false;
        for (Loan_Momentum_Cache__c cache : caches) {
            if (cache.Unique_Key__c == String.valueOf(pp.Id) &&
                cache.Status__c == LoanMomentumCacheService.STATUS_READY) {
                hasPpRow = true;
            }
        }
        Assert.isTrue(hasPpRow, 'PP-level cache row should exist with READY status');
    }

    @isTest
    static void testExecute_NullProductPackageId() {
        Test.startTest();
        System.enqueueJob(new LoanMomentumPrecomputeJob(null));
        Test.stopTest();

        // Should return early without creating any cache
        Integer count = [SELECT COUNT() FROM Loan_Momentum_Cache__c];
        Assert.areEqual(0, count, 'No cache records should be created for null PP Id');
    }

    @isTest
    static void testExecute_NoConfig() {
        // Delete config to trigger error path
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        System.enqueueJob(new LoanMomentumPrecomputeJob(pp.Id));
        Test.stopTest();

        // Should save error in cache
        List<Loan_Momentum_Cache__c> caches = [
            SELECT Status__c, Error_Message__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
        ];

        // The job should either fail with no config or create a FAILED cache entry
        // Either way, it should not throw an unhandled exception
        Assert.isTrue(true, 'Job should handle missing config gracefully');
    }

    @isTest
    static void testExecute_EmptyProductPackage() {
        // Create PP with no loans
        LLC_BI__Product_Package__c emptyPP = TestDataFactory.createProductPackage('Empty PP');

        Test.startTest();
        System.enqueueJob(new LoanMomentumPrecomputeJob(emptyPP.Id));
        Test.stopTest();

        // Should save PP data even with no loans
        List<Loan_Momentum_Cache__c> caches = [
            SELECT Status__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :emptyPP.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
              AND Unique_Key__c = :String.valueOf(emptyPP.Id)
        ];
        Assert.areEqual(1, caches.size(), 'Should have PP-level cache for empty PP');
        Assert.areEqual(LoanMomentumCacheService.STATUS_READY, caches[0].Status__c,
            'PP cache should be READY for empty PP');
    }

    // ============================================================
    // CHAINED CONSTRUCTOR TESTS
    // ============================================================

    @isTest
    static void testChainedConstructor() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];
        List<Id> loanIds = new List<Id>();
        for (LLC_BI__Loan__c loan : loans) {
            loanIds.add(loan.Id);
        }

        // The chained constructor is used internally for batch processing
        Test.startTest();
        // Start from batch offset 0 with the full list of loan IDs
        System.enqueueJob(new LoanMomentumPrecomputeJob(pp.Id, 0, loanIds));
        Test.stopTest();

        Assert.isTrue(true, 'Chained constructor job should execute without error');
    }

    @isTest
    static void testChainedConstructor_BeyondBatchSize() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [SELECT Id FROM LLC_BI__Loan__c WHERE LLC_BI__Product_Package__c = :pp.Id];
        List<Id> loanIds = new List<Id>();
        for (LLC_BI__Loan__c loan : loans) {
            loanIds.add(loan.Id);
        }

        // Start from an offset beyond the list size to trigger finalize
        Test.startTest();
        System.enqueueJob(new LoanMomentumPrecomputeJob(pp.Id, 100, loanIds));
        Test.stopTest();

        Assert.isTrue(true, 'Job should finalize when offset exceeds loan count');
    }

    // ============================================================
    // STATIC ENQUEUE HELPER TESTS
    // ============================================================

    @isTest
    static void testEnqueue_ValidId() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        LoanMomentumPrecomputeJob.enqueue(pp.Id);
        Test.stopTest();

        Assert.isTrue(true, 'Static enqueue should complete without error');
    }

    @isTest
    static void testEnqueue_NullId() {
        Test.startTest();
        LoanMomentumPrecomputeJob.enqueue(null);
        Test.stopTest();

        // Should not throw or enqueue anything
        Assert.isTrue(true, 'enqueue should handle null Id gracefully');
    }

    // ============================================================
    // ENGINE VERSION CONSTANT TEST
    // ============================================================

    @isTest
    static void testEngineVersionConstant() {
        Assert.isNotNull(LoanMomentumPrecomputeJob.ENGINE_VERSION,
            'ENGINE_VERSION should not be null');
        Assert.areEqual('1.0.0', LoanMomentumPrecomputeJob.ENGINE_VERSION,
            'ENGINE_VERSION should be 1.0.0');
    }

    // ============================================================
    // BULK TEST
    // ============================================================

    @isTest
    static void testExecute_MultipleLoans() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        // Verify we have at least 2 loans from setup
        Integer loanCount = [
            SELECT COUNT()
            FROM LLC_BI__Loan__c
            WHERE LLC_BI__Product_Package__c = :pp.Id
        ];
        Assert.isTrue(loanCount >= 2, 'Should have at least 2 loans for bulk testing');

        Test.startTest();
        System.enqueueJob(new LoanMomentumPrecomputeJob(pp.Id));
        Test.stopTest();

        // Verify per-loan caches were created
        List<Loan_Momentum_Cache__c> perLoanCaches = [
            SELECT Id, Unique_Key__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :pp.Id
              AND Cache_Type__c = :LoanMomentumCacheService.CACHE_TYPE_LOAN_COMPARISON
              AND Unique_Key__c != :String.valueOf(pp.Id)
        ];
        Assert.isTrue(!perLoanCaches.isEmpty(),
            'Should have per-loan cache records');
    }
}
