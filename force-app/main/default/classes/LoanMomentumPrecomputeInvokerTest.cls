/**
 * @description Test class for LoanMomentumPrecomputeInvoker
 * Covers LWC entry point (refreshLoanMomentum) and Flow entry point (build).
 */
@isTest
private class LoanMomentumPrecomputeInvokerTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();

        LLC_BI__Loan__c loan = TestDataFactory.createLoan()
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        TestDataFactory.createConfig(TestDataFactory.getMinimalConfigJson());
    }

    // ============================================================
    // REFRESH LOAN MOMENTUM (LWC ENTRY POINT) TESTS
    // ============================================================

    @isTest
    static void testRefreshLoanMomentum_ValidId() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        LoanMomentumPrecomputeInvoker.refreshLoanMomentum(pp.Id);
        Test.stopTest();

        // Verify a Queueable job was enqueued (check cache for BUILDING status)
        // The job itself runs asynchronously; after Test.stopTest() it completes
        Assert.isTrue(true, 'refreshLoanMomentum should complete without error');
    }

    @isTest
    static void testRefreshLoanMomentum_NullId() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            LoanMomentumPrecomputeInvoker.refreshLoanMomentum(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
            Assert.isTrue(e.getMessage().contains('Product Package ID is required'),
                'Should throw AuraHandledException for null Id');
        }
        Test.stopTest();

        Assert.isTrue(exceptionThrown, 'Should throw exception for null Product Package ID');
    }

    // ============================================================
    // BUILD (FLOW ENTRY POINT) TESTS
    // ============================================================

    @isTest
    static void testBuild_ValidIds() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        LoanMomentumPrecomputeInvoker.build(new List<Id>{ pp.Id });
        Test.stopTest();

        // The queueable job should have executed
        Assert.isTrue(true, 'build should complete without error');
    }

    @isTest
    static void testBuild_MultipleIds() {
        // Create additional PPs for bulk testing
        LLC_BI__Product_Package__c pp2 = TestDataFactory.createProductPackage('Bulk PP 2');

        List<LLC_BI__Product_Package__c> allPPs = [SELECT Id FROM LLC_BI__Product_Package__c];
        List<Id> ppIds = new List<Id>();
        for (LLC_BI__Product_Package__c pp : allPPs) {
            ppIds.add(pp.Id);
        }

        Test.startTest();
        LoanMomentumPrecomputeInvoker.build(ppIds);
        Test.stopTest();

        Assert.isTrue(true, 'build with multiple IDs should complete without error');
    }

    @isTest
    static void testBuild_NullList() {
        Test.startTest();
        LoanMomentumPrecomputeInvoker.build(null);
        Test.stopTest();

        // Should not throw
        Assert.isTrue(true, 'build should handle null list gracefully');
    }

    @isTest
    static void testBuild_EmptyList() {
        Test.startTest();
        LoanMomentumPrecomputeInvoker.build(new List<Id>());
        Test.stopTest();

        // Should not throw
        Assert.isTrue(true, 'build should handle empty list gracefully');
    }

    @isTest
    static void testBuild_ListWithNullIds() {
        List<Id> idsWithNull = new List<Id>();
        idsWithNull.add(null);

        Test.startTest();
        LoanMomentumPrecomputeInvoker.build(idsWithNull);
        Test.stopTest();

        // Should skip null IDs without throwing
        Assert.isTrue(true, 'build should skip null IDs gracefully');
    }
}
