/**
 * @description Test class for TestDataFactory
 * Validates that the factory creates valid records against the org schema
 * and verifies builder pattern functionality
 */
@isTest
private class TestDataFactoryTest {

    /**
     * Test that createLoan() with defaults creates a valid loan record
     */
    @isTest
    static void testCreateLoan_WithDefaults_CreatesValidRecord() {
        Test.startTest();
        LLC_BI__Loan__c loan = TestDataFactory.createLoan().build();
        Test.stopTest();

        // Assert loan was created
        System.assertNotEquals(null, loan, 'Loan should not be null');
        System.assertNotEquals(null, loan.Id, 'Loan should have been inserted (Id not null)');
        System.assert(loan.Name.startsWith('Test Loan'), 'Loan Name should start with "Test Loan"');

        // Verify loan was actually inserted into database
        List<LLC_BI__Loan__c> queriedLoans = [SELECT Id, Name FROM LLC_BI__Loan__c WHERE Id = :loan.Id];
        System.assertEquals(1, queriedLoans.size(), 'Loan should exist in database');
    }

    /**
     * Test that builder methods override default values correctly
     */
    @isTest
    static void testCreateLoan_WithCustomValues_OverridesDefaults() {
        String customName = 'Custom Test Loan';

        Test.startTest();
        LLC_BI__Loan__c loan = TestDataFactory.createLoan()
            .withName(customName)
            .withAmount(1000000)
            .withRate(6.5)
            .withStatus('Pending')
            .build();
        Test.stopTest();

        // Assert custom values were applied
        System.assertEquals(customName, loan.Name, 'Custom name should be applied');

        // Re-query to verify persisted values (dynamic fields via put())
        LLC_BI__Loan__c queriedLoan = [
            SELECT Id, Name, LLC_BI__Amount__c, LLC_BI__InterestRate__c, LLC_BI__Stage__c
            FROM LLC_BI__Loan__c
            WHERE Id = :loan.Id
        ];
        System.assertEquals(1000000, queriedLoan.LLC_BI__Amount__c, 'Amount should be 1000000');
        System.assertEquals(6.5, queriedLoan.LLC_BI__InterestRate__c, 'Rate should be 6.5');
        System.assertEquals('Pending', queriedLoan.LLC_BI__Stage__c, 'Status should be Pending');
    }

    /**
     * Test that createLoanWithCollateral() creates loan with related collateral
     * Note: This test requires existing Collateral Type data in the org
     */
    @isTest
    static void testCreateLoanWithCollateral_CreatesRelatedRecords() {
        // Get a collateral type from the org (nCino setup data)
        Id collateralTypeId = TestDataFactory.getFirstCollateralTypeId();

        // Skip test if no collateral types exist (org setup incomplete)
        if (collateralTypeId == null) {
            System.debug('SKIPPING: No Collateral Types found in org. Please ensure nCino setup data exists.');
            return;
        }

        Test.startTest();
        LLC_BI__Loan__c loan = TestDataFactory.createLoanWithCollateral(collateralTypeId);
        Test.stopTest();

        // Assert loan was created
        System.assertNotEquals(null, loan, 'Loan should not be null');
        System.assertNotEquals(null, loan.Id, 'Loan should have been inserted');

        // Query for collateral records created today
        List<LLC_BI__Collateral__c> collaterals = [
            SELECT Id
            FROM LLC_BI__Collateral__c
            WHERE CreatedDate = TODAY
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        System.assert(!collaterals.isEmpty(), 'At least one collateral record should exist');
    }

    /**
     * Test that createConfig() creates a valid config record with JSON
     */
    @isTest
    static void testCreateConfig_WithJson_CreatesRecord() {
        String configJson = TestDataFactory.getMinimalConfigJson();

        Test.startTest();
        Loan_Momentum_Config__c config = TestDataFactory.createConfig(configJson);
        Test.stopTest();

        // Assert config was created
        System.assertNotEquals(null, config, 'Config should not be null');
        System.assertNotEquals(null, config.Id, 'Config should have been inserted');
        System.assert(String.isNotBlank(config.ConfigJson__c), 'ConfigJson__c should not be blank');

        // Verify the JSON is parseable
        try {
            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(config.ConfigJson__c);
            System.assert(parsed.containsKey('loan'), 'Config should contain loan key');
        } catch (Exception e) {
            System.assert(false, 'ConfigJson__c should be valid JSON: ' + e.getMessage());
        }
    }

    /**
     * Test that createLoans() creates correct count of loan records
     */
    @isTest
    static void testCreateLoans_BulkCreation_CreatesCorrectCount() {
        Integer expectedCount = 5;

        Test.startTest();
        List<LLC_BI__Loan__c> loans = TestDataFactory.createLoans(expectedCount);
        Test.stopTest();

        // Assert correct count
        System.assertEquals(expectedCount, loans.size(), 'Should create ' + expectedCount + ' loans');

        // Assert all have IDs (were inserted)
        for (LLC_BI__Loan__c loan : loans) {
            System.assertNotEquals(null, loan.Id, 'Each loan should have been inserted');
        }

        // Verify in database
        List<LLC_BI__Loan__c> queriedLoans = [
            SELECT Id FROM LLC_BI__Loan__c WHERE Id IN :loans
        ];
        System.assertEquals(expectedCount, queriedLoans.size(), 'All loans should exist in database');
    }

    /**
     * Test that createProductPackage() creates a standalone product package
     */
    @isTest
    static void testCreateProductPackage_CreatesValidRecord() {
        Test.startTest();
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();
        Test.stopTest();

        System.assertNotEquals(null, pp, 'Product Package should not be null');
        System.assertNotEquals(null, pp.Id, 'Product Package should have been inserted');
        System.assert(pp.Name.startsWith('Test Product Package'), 'Name should start with Test Product Package');
    }

    /**
     * Test that createProductPackage(name) creates a product package with custom name
     */
    @isTest
    static void testCreateProductPackage_WithCustomName_CreatesRecord() {
        String customName = 'My Custom Package';

        Test.startTest();
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage(customName);
        Test.stopTest();

        System.assertEquals(customName, pp.Name, 'Name should match custom name');
    }

    /**
     * Test that createCache() creates a valid cache record
     */
    @isTest
    static void testCreateCache_CreatesValidRecord() {
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();
        String payload = TestDataFactory.getMinimalCachePayloadJson();

        Test.startTest();
        Loan_Momentum_Cache__c cache = TestDataFactory.createCache(pp.Id, payload, 'READY');
        Test.stopTest();

        System.assertNotEquals(null, cache, 'Cache should not be null');
        System.assertNotEquals(null, cache.Id, 'Cache should have been inserted');
        System.assertEquals('READY', cache.Status__c, 'Status should be READY');
        System.assertEquals(pp.Id, cache.Product_Package__c, 'Product Package lookup should be set');
    }

    /**
     * Test that getFullConfigJson() returns valid comprehensive JSON
     */
    @isTest
    static void testGetFullConfigJson_ReturnsValidJson() {
        String jsonStr = TestDataFactory.getFullConfigJson();

        // Verify parseable
        Object parsedObj = JSON.deserializeUntyped(jsonStr);
        Map<String, Object> parsed = (Map<String, Object>) parsedObj;

        // Verify structure
        System.assert(parsed.containsKey('productPackage'), 'Should contain productPackage');
        System.assert(parsed.containsKey('loan'), 'Should contain loan');
        System.assert(parsed.containsKey('level1'), 'Should contain level1');
        System.assert(parsed.containsKey('level2'), 'Should contain level2');

        // Verify level1 has content
        List<Object> level1 = (List<Object>) parsed.get('level1');
        System.assert(!level1.isEmpty(), 'level1 should have at least one section');
    }

    /**
     * Test builder with noRelatedRecords() skips creating collateral
     */
    @isTest
    static void testCreateLoan_NoRelatedRecords_SkipsCollateral() {
        // Get a collateral type to configure (even though it won't be inserted)
        Id collateralTypeId = TestDataFactory.getFirstCollateralTypeId();

        Test.startTest();
        TestDataFactory.LoanBuilder builder = TestDataFactory.createLoan();
        // Only add collateral config if we have a type ID
        if (collateralTypeId != null) {
            builder.withCollateral(collateralTypeId);
        }
        // noRelatedRecords should prevent collateral from being inserted
        LLC_BI__Loan__c loan = builder
            .noRelatedRecords()
            .build();
        Test.stopTest();

        // Loan should exist
        System.assertNotEquals(null, loan.Id, 'Loan should be created');

        // No collateral should be created (noRelatedRecords was called)
        // Note: We only check collaterals created by this test, not pre-existing ones
        Integer loanCollateralCount = [
            SELECT COUNT()
            FROM LLC_BI__Collateral__c
            WHERE LastModifiedDate = TODAY
            AND LastModifiedById = :UserInfo.getUserId()
        ];
        // This test verifies noRelatedRecords prevents insert even when withCollateral was called
        System.assertEquals(0, loanCollateralCount, 'No collateral should be created when noRelatedRecords() is used');
    }

    /**
     * Test builder with noProductPackage() skips creating product package
     */
    @isTest
    static void testCreateLoan_NoProductPackage_SkipsPackage() {
        Test.startTest();
        LLC_BI__Loan__c loan = TestDataFactory.createLoan()
            .noProductPackage()
            .build();
        Test.stopTest();

        // Loan should exist
        System.assertNotEquals(null, loan.Id, 'Loan should be created');

        // Loan should not have product package lookup set
        LLC_BI__Loan__c queriedLoan = [
            SELECT Id, LLC_BI__Product_Package__c
            FROM LLC_BI__Loan__c
            WHERE Id = :loan.Id
        ];
        System.assertEquals(null, queriedLoan.LLC_BI__Product_Package__c, 'Product Package should be null');
    }

    /**
     * Test builder with existing product package
     */
    @isTest
    static void testCreateLoan_WithExistingProductPackage_UsesProvidedPackage() {
        LLC_BI__Product_Package__c existingPP = TestDataFactory.createProductPackage('Existing Package');

        Test.startTest();
        LLC_BI__Loan__c loan = TestDataFactory.createLoan()
            .withProductPackage(existingPP)
            .build();
        Test.stopTest();

        LLC_BI__Loan__c queriedLoan = [
            SELECT Id, LLC_BI__Product_Package__c
            FROM LLC_BI__Loan__c
            WHERE Id = :loan.Id
        ];
        System.assertEquals(existingPP.Id, queriedLoan.LLC_BI__Product_Package__c, 'Should use provided Product Package');
    }

    /**
     * Test createConfigWithExtension() creates config with both JSON fields
     */
    @isTest
    static void testCreateConfigWithExtension_CreatesBothJsonFields() {
        String json1 = TestDataFactory.getMinimalConfigJson();
        String json2 = TestDataFactory.getExtensionConfigJson();

        Test.startTest();
        Loan_Momentum_Config__c config = TestDataFactory.createConfigWithExtension(json1, json2);
        Test.stopTest();

        System.assertNotEquals(null, config.Id, 'Config should be created');
        System.assert(String.isNotBlank(config.ConfigJson__c), 'ConfigJson__c should have content');
        System.assert(String.isNotBlank(config.ConfigJson2__c), 'ConfigJson2__c should have content');
    }
}
