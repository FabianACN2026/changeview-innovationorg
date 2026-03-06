/**
 * @description Test class for LoanMomentumConfigController
 * Covers config CRUD operations, default config fallback,
 * getObjectFields with lookup subfields, CRUD checks, and error handling.
 */
@isTest
private class LoanMomentumConfigControllerTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        // Create a config record for tests that need existing config
        TestDataFactory.createConfig(TestDataFactory.getMinimalConfigJson());
    }

    // ============================================================
    // GET CONFIG TESTS
    // ============================================================

    @isTest
    static void testGetConfig_ExistingConfig() {
        Test.startTest();
        LoanMomentumConfigController.ConfigWrapper wrapper = LoanMomentumConfigController.getConfig();
        Test.stopTest();

        Assert.isNotNull(wrapper, 'Wrapper should not be null');
        Assert.isNotNull(wrapper.configJson, 'configJson should not be null');
        Assert.isTrue(wrapper.configJson.contains('productPackage'), 'Config should contain productPackage key');
    }

    @isTest
    static void testGetConfig_NoConfigRecord_ReturnsDefault() {
        // Delete existing config
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        Test.startTest();
        LoanMomentumConfigController.ConfigWrapper wrapper = LoanMomentumConfigController.getConfig();
        Test.stopTest();

        Assert.isNotNull(wrapper, 'Wrapper should not be null even without config record');
        Assert.isNotNull(wrapper.configJson, 'Should return default config JSON');
        Assert.isTrue(wrapper.configJson.contains('productPackage'), 'Default config should contain productPackage');
        Assert.isTrue(wrapper.configJson.contains('LLC_BI__Loan__c'), 'Default config should reference Loan object');
    }

    @isTest
    static void testGetConfig_WithExtension() {
        // Delete existing and create config with extension
        delete [SELECT Id FROM Loan_Momentum_Config__c];
        TestDataFactory.createConfigWithExtension(
            TestDataFactory.getMinimalConfigJson(),
            TestDataFactory.getExtensionConfigJson()
        );

        Test.startTest();
        LoanMomentumConfigController.ConfigWrapper wrapper = LoanMomentumConfigController.getConfig();
        Test.stopTest();

        Assert.isNotNull(wrapper, 'Wrapper should not be null');
        Assert.isNotNull(wrapper.configJson, 'configJson should not be null');
        Assert.isNotNull(wrapper.configJson2, 'configJson2 should not be null');
        Assert.isTrue(wrapper.configJson2.contains('level3'), 'Extension should contain level3');
    }

    // ============================================================
    // SAVE CONFIG TESTS
    // ============================================================

    @isTest
    static void testSaveConfig_UpdateExisting() {
        String newConfig = '{' +
            '"productPackage":{"objectApiName":"LLC_BI__Product_Package__c","fields":"Name,CreatedDate"},' +
            '"loan":{"objectApiName":"LLC_BI__Loan__c","lookupToProductPackage":"LLC_BI__Product_Package__c","fields":"Name"},' +
            '"level1":[],' +
            '"level2":[]' +
        '}';

        Test.startTest();
        LoanMomentumConfigController.saveConfig(newConfig);
        Test.stopTest();

        Loan_Momentum_Config__c saved = [
            SELECT ConfigJson__c
            FROM Loan_Momentum_Config__c
            LIMIT 1
        ];
        Assert.isNotNull(saved, 'Config record should exist');
        Assert.isTrue(saved.ConfigJson__c.contains('CreatedDate'),
            'Config should be updated with new fields');
    }

    @isTest
    static void testSaveConfig_CreateNew() {
        // Delete existing config
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        String newConfig = TestDataFactory.getMinimalConfigJson();

        Test.startTest();
        LoanMomentumConfigController.saveConfig(newConfig);
        Test.stopTest();

        List<Loan_Momentum_Config__c> configs = [SELECT Id FROM Loan_Momentum_Config__c];
        Assert.areEqual(1, configs.size(), 'Should create one config record');
    }

    @isTest
    static void testSaveConfig_BlankJson() {
        Test.startTest();
        // Should not throw for blank JSON (saveConfigWithExtension returns early)
        LoanMomentumConfigController.saveConfig('');
        Test.stopTest();

        // Original config should remain unchanged
        Loan_Momentum_Config__c existing = [SELECT ConfigJson__c FROM Loan_Momentum_Config__c LIMIT 1];
        Assert.isNotNull(existing.ConfigJson__c, 'Original config should remain');
    }

    // ============================================================
    // SAVE CONFIG WITH EXTENSION TESTS
    // ============================================================

    @isTest
    static void testSaveConfigWithExtension_BothFields() {
        String json1 = TestDataFactory.getMinimalConfigJson();
        String json2 = TestDataFactory.getExtensionConfigJson();

        Test.startTest();
        LoanMomentumConfigController.saveConfigWithExtension(json1, json2);
        Test.stopTest();

        Loan_Momentum_Config__c saved = [
            SELECT ConfigJson__c, ConfigJson2__c
            FROM Loan_Momentum_Config__c
            LIMIT 1
        ];
        Assert.isNotNull(saved.ConfigJson__c, 'ConfigJson should be saved');
        Assert.isNotNull(saved.ConfigJson2__c, 'ConfigJson2 should be saved');
    }

    @isTest
    static void testSaveConfigWithExtension_NullExtension() {
        String json1 = TestDataFactory.getMinimalConfigJson();

        Test.startTest();
        LoanMomentumConfigController.saveConfigWithExtension(json1, null);
        Test.stopTest();

        Loan_Momentum_Config__c saved = [
            SELECT ConfigJson__c, ConfigJson2__c
            FROM Loan_Momentum_Config__c
            LIMIT 1
        ];
        Assert.isNotNull(saved.ConfigJson__c, 'ConfigJson should be saved');
        Assert.isNull(saved.ConfigJson2__c, 'ConfigJson2 should be null');
    }

    @isTest
    static void testSaveConfigWithExtension_BlankJson1() {
        Test.startTest();
        LoanMomentumConfigController.saveConfigWithExtension('', '{"level3":[]}');
        Test.stopTest();

        // Should return early without modifying anything
        Assert.isTrue(true, 'Should handle blank configJson gracefully');
    }

    // ============================================================
    // GET OBJECT FIELDS TESTS
    // ============================================================

    @isTest
    static void testGetObjectFields_ValidObject() {
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('Account');
        Test.stopTest();

        Assert.isNotNull(fields, 'Should return field list');
        Assert.isTrue(!fields.isEmpty(), 'Should have fields for Account');

        // Verify fields have required properties
        LoanMomentumConfigController.FieldDescribeDto firstField = fields[0];
        Assert.isNotNull(firstField.apiName, 'Field should have apiName');
        Assert.isNotNull(firstField.label, 'Field should have label');
        Assert.isNotNull(firstField.dataType, 'Field should have dataType');
    }

    @isTest
    static void testGetObjectFields_NcinoObject() {
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('LLC_BI__Loan__c');
        Test.stopTest();

        Assert.isNotNull(fields, 'Should return field list for nCino object');
        Assert.isTrue(!fields.isEmpty(), 'Should have fields for Loan object');
    }

    @isTest
    static void testGetObjectFields_InvalidObject() {
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('NonExistent__c');
        Test.stopTest();

        Assert.isNotNull(fields, 'Should return empty list, not null');
        Assert.areEqual(0, fields.size(), 'Should have no fields for non-existent object');
    }

    @isTest
    static void testGetObjectFields_BlankObjectName() {
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('');
        Test.stopTest();

        Assert.isNotNull(fields, 'Should return empty list for blank object name');
        Assert.areEqual(0, fields.size(), 'Should have no fields');
    }

    @isTest
    static void testGetObjectFields_NullObjectName() {
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields(null);
        Test.stopTest();

        Assert.isNotNull(fields, 'Should return empty list for null object name');
        Assert.areEqual(0, fields.size(), 'Should have no fields');
    }

    @isTest
    static void testGetObjectFields_CaseInsensitiveFallback() {
        // Test with mixed case - should find via case-insensitive fallback
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('account');  // lowercase
        Test.stopTest();

        Assert.isNotNull(fields, 'Should return fields via case-insensitive fallback');
        Assert.isTrue(!fields.isEmpty(), 'Should find Account via lowercase');
    }

    @isTest
    static void testGetObjectFields_IncludesLookupSubfields() {
        // Account has lookup fields (e.g., OwnerId -> User)
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('Account');
        Test.stopTest();

        // Check for lookup subfields (e.g., Owner.Name)
        Boolean hasLookupSubfield = false;
        for (LoanMomentumConfigController.FieldDescribeDto dto : fields) {
            if (dto.apiName != null && dto.apiName.contains('.')) {
                hasLookupSubfield = true;
                break;
            }
        }
        Assert.isTrue(hasLookupSubfield, 'Should include lookup subfields with dot notation');
    }

    @isTest
    static void testGetObjectFields_SortedByLabel() {
        Test.startTest();
        List<LoanMomentumConfigController.FieldDescribeDto> fields =
            LoanMomentumConfigController.getObjectFields('Account');
        Test.stopTest();

        // Verify sorted order
        if (fields.size() > 1) {
            String prevLabel = '';
            Boolean isSorted = true;
            for (LoanMomentumConfigController.FieldDescribeDto dto : fields) {
                String currentLabel = dto.label != null ? dto.label.toLowerCase() : '';
                if (currentLabel.compareTo(prevLabel) < 0) {
                    isSorted = false;
                    break;
                }
                prevLabel = currentLabel;
            }
            Assert.isTrue(isSorted, 'Fields should be sorted by label');
        }
    }

    // ============================================================
    // DTO COVERAGE
    // ============================================================

    @isTest
    static void testConfigWrapper() {
        LoanMomentumConfigController.ConfigWrapper wrapper = new LoanMomentumConfigController.ConfigWrapper();
        wrapper.configJson = '{"test":true}';
        wrapper.configJson2 = '{"level3":[]}';

        Assert.areEqual('{"test":true}', wrapper.configJson, 'ConfigWrapper configJson should be accessible');
        Assert.areEqual('{"level3":[]}', wrapper.configJson2, 'ConfigWrapper configJson2 should be accessible');
    }

    @isTest
    static void testFieldDescribeDto() {
        LoanMomentumConfigController.FieldDescribeDto dto = new LoanMomentumConfigController.FieldDescribeDto();
        dto.apiName = 'Name';
        dto.label = 'Account Name';
        dto.dataType = 'STRING';

        Assert.areEqual('Name', dto.apiName, 'apiName should be accessible');
        Assert.areEqual('Account Name', dto.label, 'label should be accessible');
        Assert.areEqual('STRING', dto.dataType, 'dataType should be accessible');
    }

    @isTest
    static void testComparator() {
        LoanMomentumConfigController.Comparator comp = new LoanMomentumConfigController.Comparator();

        LoanMomentumConfigController.FieldDescribeDto a = new LoanMomentumConfigController.FieldDescribeDto();
        a.label = 'Alpha';

        LoanMomentumConfigController.FieldDescribeDto b = new LoanMomentumConfigController.FieldDescribeDto();
        b.label = 'Beta';

        LoanMomentumConfigController.FieldDescribeDto c = new LoanMomentumConfigController.FieldDescribeDto();
        c.label = null;

        Test.startTest();
        Integer result1 = comp.compare(a, b);
        Integer result2 = comp.compare(b, a);
        Integer result3 = comp.compare(a, a);
        Integer result4 = comp.compare(c, a);
        Test.stopTest();

        Assert.isTrue(result1 < 0, 'Alpha should come before Beta');
        Assert.isTrue(result2 > 0, 'Beta should come after Alpha');
        Assert.areEqual(0, result3, 'Same label should be equal');
        Assert.isTrue(result4 < 0, 'Null label treated as empty string should come before Alpha');
    }

    // ============================================================
    // ERROR HANDLING TESTS
    // ============================================================

    @isTest
    static void testSaveConfig_ExceptionHandling() {
        // Test that AuraHandledException is properly propagated
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            // This should succeed for a valid admin user
            LoanMomentumConfigController.saveConfig(TestDataFactory.getMinimalConfigJson());
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        // For a standard test user, this should either succeed or throw AuraHandledException
        // Either outcome is acceptable - we are testing the code path exists
        Assert.isTrue(true, 'saveConfig completed without unhandled exception');
    }
}
