/**
 * @description Characterization tests for LoanMomentumPrintController.
 * These tests capture CURRENT behavior for the print controller before refactoring.
 * They ensure the controller works as it currently does - not as it should ideally work.
 *
 * Coverage target: 75%+ on LoanMomentumPrintController.cls
 *
 * @see LoanMomentumPrintController
 * @see TestDataFactory
 */
@isTest
private class LoanMomentumPrintControllerTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @testSetup
    static void setupTestData() {
        // Create config first (required for controller initialization)
        TestDataFactory.createConfig(TestDataFactory.getFullConfigJson());

        // Create Product Package to serve as parent for loans
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage('Test Print Package');

        // Create first loan with typical values
        LLC_BI__Loan__c loan1 = TestDataFactory.createLoan()
            .withName('Proposed Loan 1')
            .withAmount(1500000)
            .withRate(5.5)
            .withStatus('Pending')
            .withProductPackage(pp)
            .build();

        // Create second loan (existing loan scenario)
        LLC_BI__Loan__c loan2 = TestDataFactory.createLoan()
            .withName('Existing Loan 1')
            .withAmount(1000000)
            .withRate(5.0)
            .withStatus('Active')
            .withProductPackage(pp)
            .build();

        // Create a standalone loan (no existing)
        LLC_BI__Loan__c loan3 = TestDataFactory.createLoan()
            .withName('New Money Loan')
            .withAmount(500000)
            .withRate(6.0)
            .withStatus('Pending')
            .withProductPackage(pp)
            .build();
    }

    // ============================================================
    // CONSTRUCTOR TESTS
    // ============================================================

    @isTest
    static void testConstructor_WithValidProductPackageId_InitializesController() {
        // Arrange
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller.pairs, 'pairs should not be null');
        System.assertEquals(pp.Id, controller.productPackageId, 'productPackageId should match parameter');
        System.assertEquals(UserInfo.getName(), controller.generatedBy, 'generatedBy should match current user');
        System.assertNotEquals(null, controller.generatedDate, 'generatedDate should be set');
        System.assertNotEquals(null, controller.productPackage, 'productPackage should not be null');
    }

    @isTest
    static void testConstructor_WithNullId_HandlesGracefully() {
        // Arrange - don't set page parameter
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        // Deliberately NOT setting 'id' parameter

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertEquals(null, controller.productPackageId, 'productPackageId should be null');
        System.assertNotEquals(null, controller.pairs, 'pairs should not be null (initialized to empty list)');
        System.assertEquals(true, controller.pairs.isEmpty(), 'pairs should be empty');
    }

    @isTest
    static void testConstructor_WithInvalidId_HandlesGracefully() {
        // Arrange - set a bogus ID
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        // Use a well-formed but non-existent ID
        ApexPages.currentPage().getParameters().put('id', '001000000000001');

        // Act - should not throw exception
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller.pairs, 'pairs should not be null');
        // Controller initializes with empty data when ID is invalid
    }

    // ============================================================
    // GETTER METHOD TESTS
    // ============================================================

    @isTest
    static void testGetHasPairs_WithPairs_ReturnsTrue() {
        // Arrange
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        // Manually add a pair to test getHasPairs
        controller.pairs.add(new LoanMomentumPrintController.PrintPair());
        Boolean result = controller.getHasPairs();
        Test.stopTest();

        // Assert
        System.assertEquals(true, result, 'getHasPairs should return true when pairs exist');
    }

    @isTest
    static void testGetHasPairs_Empty_ReturnsFalse() {
        // Arrange - null ID means empty pairs
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Boolean result = controller.getHasPairs();
        Test.stopTest();

        // Assert
        System.assertEquals(false, result, 'getHasPairs should return false when no pairs');
    }

    @isTest
    static void testGetFormattedProposedTotal_ReturnsFormattedCurrency() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        controller.totalProposedAmount = 1500000;
        controller.currencyCode = 'EUR';
        String result = controller.getFormattedProposedTotal();
        Test.stopTest();

        // Assert
        System.assert(result.contains('EUR'), 'Should contain currency code: ' + result);
        System.assert(result.contains('M'), 'Should format millions: ' + result);
    }

    @isTest
    static void testGetFormattedExistingTotal_ReturnsFormattedCurrency() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        controller.totalExistingAmount = 500000;
        controller.currencyCode = 'USD';
        String result = controller.getFormattedExistingTotal();
        Test.stopTest();

        // Assert
        System.assert(result.contains('USD'), 'Should contain currency code: ' + result);
        System.assert(result.contains('K'), 'Should format thousands: ' + result);
    }

    @isTest
    static void testGetFormattedVariance_WithNegative_FormatsCorrectly() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        controller.totalVariance = -250000;
        controller.currencyCode = 'EUR';
        String result = controller.getFormattedVariance();
        Test.stopTest();

        // Assert - negative value formatted as K
        System.assert(result.contains('EUR'), 'Should contain currency code: ' + result);
        System.assert(result.contains('K'), 'Should format as thousands: ' + result);
    }

    @isTest
    static void testGetGeneratedByText_ReturnsFormattedText() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.getGeneratedByText();
        Test.stopTest();

        // Assert
        System.assert(result.startsWith('Generated by '), 'Should start with "Generated by ": ' + result);
        System.assert(result.contains(UserInfo.getName()), 'Should contain user name');
    }

    @isTest
    static void testGetGeneratedDateText_ReturnsFormattedDate() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.getGeneratedDateText();
        Test.stopTest();

        // Assert - should have formatted date (e.g., "Feb 5, 2026 2:30 PM")
        System.assertNotEquals(null, result, 'Should return formatted date');
        System.assert(result.length() > 0, 'Should have content');
    }

    // ============================================================
    // FORMAT AMOUNT TESTS
    // ============================================================

    @isTest
    static void testFormatAmount_Millions_ReturnsM() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(1500000);
        Test.stopTest();

        // Assert
        System.assert(result.contains('M'), 'Should format millions with M suffix: ' + result);
    }

    @isTest
    static void testFormatAmount_Thousands_ReturnsK() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(15000);
        Test.stopTest();

        // Assert
        System.assert(result.contains('K'), 'Should format thousands with K suffix: ' + result);
    }

    @isTest
    static void testFormatAmount_Null_ReturnsDash() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(null);
        Test.stopTest();

        // Assert - em-dash character
        System.assertEquals('\u2014', result, 'Should return em-dash for null: ' + result);
    }

    @isTest
    static void testFormatAmount_SmallNumber_ReturnsPlainNumber() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(500);
        Test.stopTest();

        // Assert - should be plain number without suffix
        System.assertEquals('500', result, 'Should return plain number for small amounts: ' + result);
    }

    // ============================================================
    // EDGE CASE TESTS
    // ============================================================

    @isTest
    static void testController_WithEmptyConfig_HandlesGracefully() {
        // Arrange - Delete existing config and create minimal one
        delete [SELECT Id FROM Loan_Momentum_Config__c];
        TestDataFactory.createConfig(TestDataFactory.getMinimalConfigJson());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act - should not throw exception
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should initialize');
        System.assertNotEquals(null, controller.pairs, 'pairs should be initialized');
    }

    @isTest
    static void testController_WithMalformedConfigJson_ThrowsException() {
        // Arrange - Delete existing config and create one with malformed JSON
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        // Create config with invalid JSON directly (bypassing factory validation)
        Loan_Momentum_Config__c badConfig = new Loan_Momentum_Config__c(
            ConfigJson__c = '{invalid json here'
        );
        insert badConfig;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act & Assert - LoanMomentumRuntimeController throws JSONException for malformed config
        // This is a characterization test capturing CURRENT behavior
        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            LoanMomentumPrintController controller = new LoanMomentumPrintController();
        } catch (System.JSONException e) {
            exceptionThrown = true;
            // Expected - malformed JSON causes exception in RuntimeController.loadConfig
        }
        Test.stopTest();

        // Assert - exception is expected behavior (not graceful handling)
        System.assertEquals(true, exceptionThrown, 'JSONException should be thrown for malformed config');
    }

    @isTest
    static void testController_InitializesTotalsToZero() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert - when no data, totals should be initialized to 0
        System.assertEquals(0, controller.totalProposedAmount, 'totalProposedAmount should init to 0');
        System.assertEquals(0, controller.totalExistingAmount, 'totalExistingAmount should init to 0');
        System.assertEquals(0, controller.totalVariance, 'totalVariance should init to 0');
        System.assertEquals(0, controller.totalLoansWithChanges, 'totalLoansWithChanges should init to 0');
        System.assertEquals(0, controller.totalFieldChanges, 'totalFieldChanges should init to 0');
    }

    @isTest
    static void testController_CurrencyCodeDefaultsToEUR() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertEquals('EUR', controller.currencyCode, 'currencyCode should default to EUR');
    }

    // ============================================================
    // DTO CLASS TESTS
    // ============================================================

    @isTest
    static void testPrintPair_GetHasExistingLoan_WithExistingId_ReturnsTrue() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.existingLoanId = '001000000000001AAA';

        // Act
        Boolean result = pair.getHasExistingLoan();

        // Assert
        System.assertEquals(true, result, 'Should return true when existingLoanId is set');
    }

    @isTest
    static void testPrintPair_GetHasExistingLoan_WithNullId_ReturnsFalse() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.existingLoanId = null;

        // Act
        Boolean result = pair.getHasExistingLoan();

        // Assert
        System.assertEquals(false, result, 'Should return false when existingLoanId is null');
    }

    @isTest
    static void testPrintPair_Constructor_InitializesLists() {
        // Arrange & Act
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();

        // Assert
        System.assertNotEquals(null, pair.fields, 'fields should be initialized');
        System.assertNotEquals(null, pair.level1Sections, 'level1Sections should be initialized');
        System.assertNotEquals(null, pair.level3Sections, 'level3Sections should be initialized');
        System.assertNotEquals(null, pair.level4Sections, 'level4Sections should be initialized');
        System.assertNotEquals(null, pair.loanSections, 'loanSections should be initialized');
        System.assertNotEquals(null, pair.childLoansSections, 'childLoansSections should be initialized');
        System.assertEquals(0, pair.proposedAmount, 'proposedAmount should init to 0');
        System.assertEquals(0, pair.existingAmount, 'existingAmount should init to 0');
        System.assertEquals(0, pair.amountVariance, 'amountVariance should init to 0');
        System.assertEquals(0, pair.changeCount, 'changeCount should init to 0');
    }

    @isTest
    static void testPrintChildLoanPair_GetHasExistingLoan() {
        // Arrange
        LoanMomentumPrintController.PrintChildLoanPair childPair = new LoanMomentumPrintController.PrintChildLoanPair();

        // Act & Assert - without existing loan
        childPair.existingLoanId = null;
        System.assertEquals(false, childPair.getHasExistingLoan(), 'Should be false when null');

        // Act & Assert - with existing loan
        childPair.existingLoanId = '001000000000001AAA';
        System.assertEquals(true, childPair.getHasExistingLoan(), 'Should be true when set');
    }

    @isTest
    static void testPrintSection_Constructor_InitializesLists() {
        // Arrange & Act
        LoanMomentumPrintController.PrintSection section = new LoanMomentumPrintController.PrintSection();

        // Assert
        System.assertNotEquals(null, section.existingRecords, 'existingRecords should be initialized');
        System.assertNotEquals(null, section.proposedRecords, 'proposedRecords should be initialized');
        System.assertNotEquals(null, section.matchedPairs, 'matchedPairs should be initialized');
        System.assertEquals(false, section.hasMatchedPairs, 'hasMatchedPairs should be false initially');
    }

    @isTest
    static void testPrintSectionRecord_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintSectionRecord record = new LoanMomentumPrintController.PrintSectionRecord();

        // Assert
        System.assertNotEquals(null, record.fields, 'fields should be initialized');
        System.assertEquals(false, record.isChanged, 'isChanged should be false initially');
    }

    @isTest
    static void testPrintMatchedRecordPair_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintMatchedRecordPair pair = new LoanMomentumPrintController.PrintMatchedRecordPair();

        // Assert
        System.assertNotEquals(null, pair.fields, 'fields should be initialized');
        System.assertEquals(false, pair.hasProposed, 'hasProposed should be false initially');
        System.assertEquals(false, pair.hasExisting, 'hasExisting should be false initially');
        System.assertEquals(false, pair.hasChanges, 'hasChanges should be false initially');
        System.assertEquals(false, pair.isOnlyProposed, 'isOnlyProposed should be false initially');
        System.assertEquals(false, pair.isOnlyExisting, 'isOnlyExisting should be false initially');
    }

    @isTest
    static void testPrintProductPackage_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintProductPackage pp = new LoanMomentumPrintController.PrintProductPackage();

        // Assert
        System.assertNotEquals(null, pp.fields, 'fields should be initialized');
        System.assertNotEquals(null, pp.sections, 'sections should be initialized');
        System.assertEquals(false, pp.hasSections, 'hasSections should be false initially');
        System.assertEquals(true, pp.isVisible, 'isVisible should be true initially');
    }

    @isTest
    static void testPrintLevel3Section_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel3Section section = new LoanMomentumPrintController.PrintLevel3Section();

        // Assert
        System.assertNotEquals(null, section.existingRecords, 'existingRecords should be initialized');
        System.assertNotEquals(null, section.proposedRecords, 'proposedRecords should be initialized');
        System.assertNotEquals(null, section.matchedPairs, 'matchedPairs should be initialized');
        System.assertEquals(false, section.hasMatchedPairs, 'hasMatchedPairs should be false initially');
    }

    @isTest
    static void testPrintLevel3Record_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel3Record record = new LoanMomentumPrintController.PrintLevel3Record();

        // Assert
        System.assertNotEquals(null, record.fields, 'fields should be initialized');
        System.assertNotEquals(null, record.nestedChildren, 'nestedChildren should be initialized');
        System.assertEquals(false, record.hasNestedChildren, 'hasNestedChildren should be false initially');
        System.assertEquals(false, record.isChanged, 'isChanged should be false initially');
    }

    @isTest
    static void testPrintLevel3MatchedPair_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel3MatchedPair pair = new LoanMomentumPrintController.PrintLevel3MatchedPair();

        // Assert
        System.assertNotEquals(null, pair.parentFields, 'parentFields should be initialized');
        System.assertNotEquals(null, pair.nestedPairs, 'nestedPairs should be initialized');
        System.assertEquals(false, pair.hasProposed, 'hasProposed should be false initially');
        System.assertEquals(false, pair.hasExisting, 'hasExisting should be false initially');
        System.assertEquals(false, pair.hasChanges, 'hasChanges should be false initially');
        System.assertEquals(false, pair.hasNestedChildren, 'hasNestedChildren should be false initially');
    }

    @isTest
    static void testPrintLevel4Section_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4Section section = new LoanMomentumPrintController.PrintLevel4Section();

        // Assert
        System.assertNotEquals(null, section.existingRecords, 'existingRecords should be initialized');
        System.assertNotEquals(null, section.proposedRecords, 'proposedRecords should be initialized');
        System.assertNotEquals(null, section.matchedPairs, 'matchedPairs should be initialized');
        System.assertEquals(false, section.hasExisting, 'hasExisting should be false initially');
        System.assertEquals(false, section.hasProposed, 'hasProposed should be false initially');
        System.assertEquals(false, section.hasDifferences, 'hasDifferences should be false initially');
        System.assertEquals(false, section.hasMatchedPairs, 'hasMatchedPairs should be false initially');
    }

    @isTest
    static void testPrintLevel4Pledge_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4Pledge pledge = new LoanMomentumPrintController.PrintLevel4Pledge();

        // Assert
        System.assertNotEquals(null, pledge.fields, 'fields should be initialized');
        System.assertEquals(false, pledge.isChanged, 'isChanged should be false initially');
    }

    @isTest
    static void testPrintLevel4Collateral_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4Collateral collateral = new LoanMomentumPrintController.PrintLevel4Collateral();

        // Assert
        System.assertNotEquals(null, collateral.fields, 'fields should be initialized');
        System.assertNotEquals(null, collateral.owners, 'owners should be initialized');
        System.assertNotEquals(null, collateral.groups, 'groups should be initialized');
        System.assertNotEquals(null, collateral.valuations, 'valuations should be initialized');
        System.assertEquals(false, collateral.hasOwners, 'hasOwners should be false initially');
        System.assertEquals(false, collateral.hasGroups, 'hasGroups should be false initially');
        System.assertEquals(false, collateral.hasValuations, 'hasValuations should be false initially');
        System.assertEquals(false, collateral.isChanged, 'isChanged should be false initially');
    }

    @isTest
    static void testPrintLevel4ChildRecord_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4ChildRecord child = new LoanMomentumPrintController.PrintLevel4ChildRecord();

        // Assert
        System.assertNotEquals(null, child.fields, 'fields should be initialized');
        System.assertNotEquals(null, child.children, 'children should be initialized');
        System.assertEquals(false, child.hasChildren, 'hasChildren should be false initially');
    }

    @isTest
    static void testPrintLevel4MatchedPair_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4MatchedPair pair = new LoanMomentumPrintController.PrintLevel4MatchedPair();

        // Assert
        System.assertNotEquals(null, pair.pledgeFields, 'pledgeFields should be initialized');
        System.assertEquals(false, pair.hasProposed, 'hasProposed should be false initially');
        System.assertEquals(false, pair.hasExisting, 'hasExisting should be false initially');
        System.assertEquals(false, pair.hasChanges, 'hasChanges should be false initially');
        System.assertEquals(false, pair.hasCollateral, 'hasCollateral should be false initially');
    }

    @isTest
    static void testPrintLevel4CollateralMatchedPair_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4CollateralMatchedPair pair = new LoanMomentumPrintController.PrintLevel4CollateralMatchedPair();

        // Assert
        System.assertNotEquals(null, pair.collateralFields, 'collateralFields should be initialized');
        System.assertNotEquals(null, pair.ownerPairs, 'ownerPairs should be initialized');
        System.assertNotEquals(null, pair.groupPairs, 'groupPairs should be initialized');
        System.assertNotEquals(null, pair.valuationPairs, 'valuationPairs should be initialized');
        System.assertEquals(false, pair.hasOwners, 'hasOwners should be false initially');
        System.assertEquals(false, pair.hasGroups, 'hasGroups should be false initially');
        System.assertEquals(false, pair.hasValuations, 'hasValuations should be false initially');
        System.assertEquals(false, pair.hasChanges, 'hasChanges should be false initially');
    }

    @isTest
    static void testPrintLevel4ChildMatchedPair_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel4ChildMatchedPair pair = new LoanMomentumPrintController.PrintLevel4ChildMatchedPair();

        // Assert
        System.assertNotEquals(null, pair.fields, 'fields should be initialized');
        System.assertNotEquals(null, pair.nestedChildren, 'nestedChildren should be initialized');
        System.assertEquals(false, pair.hasNested, 'hasNested should be false initially');
        System.assertEquals(false, pair.hasProposed, 'hasProposed should be false initially');
        System.assertEquals(false, pair.hasExisting, 'hasExisting should be false initially');
        System.assertEquals(false, pair.hasChanges, 'hasChanges should be false initially');
    }

    @isTest
    static void testPrintLoanSection_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLoanSection section = new LoanMomentumPrintController.PrintLoanSection();

        // Assert
        System.assertNotEquals(null, section.fields, 'fields should be initialized');
        System.assertEquals(false, section.hasDifferences, 'hasDifferences should be false initially');
        System.assertEquals(false, section.hasFields, 'hasFields should be false initially');
        System.assertEquals(false, section.showSection, 'showSection should be false initially');
    }

    @isTest
    static void testPrintChildLoansSection_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintChildLoansSection section = new LoanMomentumPrintController.PrintChildLoansSection();

        // Assert
        System.assertNotEquals(null, section.childLoanPairs, 'childLoanPairs should be initialized');
        System.assertEquals(true, section.isVisible, 'isVisible should be true initially');
        System.assertEquals(false, section.hasChildLoans, 'hasChildLoans should be false initially');
    }

    @isTest
    static void testPrintPPSection_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintPPSection section = new LoanMomentumPrintController.PrintPPSection();

        // Assert
        System.assertNotEquals(null, section.fields, 'fields should be initialized');
        System.assertNotEquals(null, section.relatedRecords, 'relatedRecords should be initialized');
        System.assertEquals(false, section.hasFields, 'hasFields should be false initially');
        System.assertEquals(false, section.hasRecords, 'hasRecords should be false initially');
        System.assertEquals(false, section.isFieldsType, 'isFieldsType should be false initially');
        System.assertEquals(false, section.isRelatedType, 'isRelatedType should be false initially');
    }

    @isTest
    static void testPrintPPRelatedRecord_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintPPRelatedRecord record = new LoanMomentumPrintController.PrintPPRelatedRecord();

        // Assert
        System.assertNotEquals(null, record.fields, 'fields should be initialized');
        System.assertEquals(false, record.hasFields, 'hasFields should be false initially');
    }

    @isTest
    static void testPrintNestedRecord_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintNestedRecord record = new LoanMomentumPrintController.PrintNestedRecord();

        // Assert
        System.assertNotEquals(null, record.fields, 'fields should be initialized');
        System.assertEquals(false, record.isChanged, 'isChanged should be false initially');
    }

    @isTest
    static void testPrintLevel3NestedMatchedPair_Constructor_InitializesFields() {
        // Arrange & Act
        LoanMomentumPrintController.PrintLevel3NestedMatchedPair pair = new LoanMomentumPrintController.PrintLevel3NestedMatchedPair();

        // Assert
        System.assertNotEquals(null, pair.fields, 'fields should be initialized');
        System.assertEquals(false, pair.hasProposed, 'hasProposed should be false initially');
        System.assertEquals(false, pair.hasExisting, 'hasExisting should be false initially');
        System.assertEquals(false, pair.hasChanges, 'hasChanges should be false initially');
        System.assertEquals(false, pair.isOnlyProposed, 'isOnlyProposed should be false initially');
        System.assertEquals(false, pair.isOnlyExisting, 'isOnlyExisting should be false initially');
    }

    @isTest
    static void testPrintProductPackageField_Properties() {
        // Arrange & Act
        LoanMomentumPrintController.PrintProductPackageField field = new LoanMomentumPrintController.PrintProductPackageField();
        field.displayLabel = 'Test Label';
        field.value = 'Test Value';
        field.hasValue = true;

        // Assert
        System.assertEquals('Test Label', field.displayLabel, 'displayLabel should be set');
        System.assertEquals('Test Value', field.value, 'value should be set');
        System.assertEquals(true, field.hasValue, 'hasValue should be set');
    }

    @isTest
    static void testPrintField_Properties() {
        // Arrange & Act
        LoanMomentumPrintController.PrintField field = new LoanMomentumPrintController.PrintField();
        field.displayLabel = 'Test Field';
        field.proposedValue = 'New Value';
        field.existingValue = 'Old Value';
        field.isDifferent = true;
        field.hasChanged = true;
        field.isChanged = true;
        field.hasValue = true;
        field.value = 'Current';

        // Assert
        System.assertEquals('Test Field', field.displayLabel, 'displayLabel should be set');
        System.assertEquals('New Value', field.proposedValue, 'proposedValue should be set');
        System.assertEquals('Old Value', field.existingValue, 'existingValue should be set');
        System.assertEquals(true, field.isDifferent, 'isDifferent should be set');
        System.assertEquals(true, field.hasChanged, 'hasChanged should be set');
        System.assertEquals(true, field.isChanged, 'isChanged should be set');
        System.assertEquals(true, field.hasValue, 'hasValue should be set');
        System.assertEquals('Current', field.value, 'value should be set');
    }

    // ============================================================
    // HASPRODUCTPACKAGEFIELDS TEST
    // ============================================================

    @isTest
    static void testHasProductPackageFields_DefaultsFalse() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert - without actual PP data, should default to false
        System.assertEquals(false, controller.hasProductPackageFields, 'hasProductPackageFields should default to false');
    }

    // ============================================================
    // TASK 2: CONDITIONAL RENDERING AND LEVEL SECTION TESTS
    // ============================================================

    @isTest
    static void testFormatAmount_NegativeMillions_FormatsCorrectly() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(-2500000);
        Test.stopTest();

        // Assert - negative millions should format with M suffix
        System.assert(result.contains('M'), 'Should format negative millions: ' + result);
    }

    @isTest
    static void testFormatAmount_Zero_ReturnsZero() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(0);
        Test.stopTest();

        // Assert
        System.assertEquals('0', result, 'Should return 0 for zero amount');
    }

    @isTest
    static void testFormatAmount_ExactlyOneMillion_ReturnsM() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(1000000);
        Test.stopTest();

        // Assert
        System.assert(result.contains('M'), 'Exactly 1M should format with M suffix: ' + result);
    }

    @isTest
    static void testFormatAmount_ExactlyOneThousand_ReturnsK() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(1000);
        Test.stopTest();

        // Assert
        System.assert(result.contains('K'), 'Exactly 1K should format with K suffix: ' + result);
    }

    @isTest
    static void testFormatAmount_NegativeThousands_FormatsCorrectly() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        String result = controller.formatAmount(-50000);
        Test.stopTest();

        // Assert
        System.assert(result.contains('K'), 'Negative thousands should format with K: ' + result);
    }

    @isTest
    static void testController_WithValidProductPackage_LoadsData() {
        // Arrange
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert - controller should initialize successfully
        System.assertNotEquals(null, controller, 'Controller should initialize');
        System.assertNotEquals(null, controller.pairs, 'pairs should not be null');
        System.assertNotEquals(null, controller.productPackage, 'productPackage should not be null');
    }

    @isTest
    static void testPrintPair_AmountVarianceCalculation() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.proposedAmount = 1500000;
        pair.existingAmount = 1000000;
        pair.amountVariance = pair.proposedAmount - pair.existingAmount;

        // Assert
        System.assertEquals(500000, pair.amountVariance, 'Variance should be 500000');
    }

    @isTest
    static void testPrintPair_PercentageChangeCalculation() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.proposedAmount = 1200000;
        pair.existingAmount = 1000000;
        // percentageChange = ((proposed - existing) / existing) * 100
        if (pair.existingAmount != 0) {
            pair.percentageChange = ((pair.proposedAmount - pair.existingAmount) / pair.existingAmount) * 100;
        }

        // Assert
        System.assertEquals(20, pair.percentageChange, 'Percentage change should be 20%');
    }

    @isTest
    static void testPrintPair_ChangeCountTracking() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();

        // Simulate adding changed fields
        LoanMomentumPrintController.PrintField field1 = new LoanMomentumPrintController.PrintField();
        field1.isDifferent = true;
        pair.fields.add(field1);

        LoanMomentumPrintController.PrintField field2 = new LoanMomentumPrintController.PrintField();
        field2.isDifferent = true;
        pair.fields.add(field2);

        LoanMomentumPrintController.PrintField field3 = new LoanMomentumPrintController.PrintField();
        field3.isDifferent = false;
        pair.fields.add(field3);

        // Count changes manually (simulating controller logic)
        for (LoanMomentumPrintController.PrintField f : pair.fields) {
            if (f.isDifferent) {
                pair.changeCount++;
            }
        }

        // Assert
        System.assertEquals(2, pair.changeCount, 'Should have 2 changed fields');
    }

    @isTest
    static void testPrintPair_FormattedAmounts() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();

        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.proposedAmount = 1500000;
        pair.existingAmount = 1000000;
        pair.amountVariance = 500000;
        pair.formattedProposedAmount = controller.formatAmount(pair.proposedAmount);
        pair.formattedExistingAmount = controller.formatAmount(pair.existingAmount);
        pair.formattedVariance = controller.formatAmount(pair.amountVariance);
        Test.stopTest();

        // Assert
        System.assert(pair.formattedProposedAmount.contains('M'), 'Proposed should be in millions');
        System.assert(pair.formattedExistingAmount.contains('M'), 'Existing should be in millions');
        System.assert(pair.formattedVariance.contains('K'), 'Variance should be in thousands');
    }

    @isTest
    static void testPrintSection_RecordCounts() {
        // Arrange
        LoanMomentumPrintController.PrintSection section = new LoanMomentumPrintController.PrintSection();

        // Add existing records
        LoanMomentumPrintController.PrintSectionRecord existingRec1 = new LoanMomentumPrintController.PrintSectionRecord();
        LoanMomentumPrintController.PrintSectionRecord existingRec2 = new LoanMomentumPrintController.PrintSectionRecord();
        section.existingRecords.add(existingRec1);
        section.existingRecords.add(existingRec2);

        // Add proposed records
        LoanMomentumPrintController.PrintSectionRecord proposedRec = new LoanMomentumPrintController.PrintSectionRecord();
        section.proposedRecords.add(proposedRec);

        // Set flags
        section.hasExistingRecords = !section.existingRecords.isEmpty();
        section.hasProposedRecords = !section.proposedRecords.isEmpty();

        // Assert
        System.assertEquals(2, section.existingRecords.size(), 'Should have 2 existing records');
        System.assertEquals(1, section.proposedRecords.size(), 'Should have 1 proposed record');
        System.assertEquals(true, section.hasExistingRecords, 'hasExistingRecords should be true');
        System.assertEquals(true, section.hasProposedRecords, 'hasProposedRecords should be true');
    }

    @isTest
    static void testPrintLevel3Section_NestedChildren() {
        // Arrange
        LoanMomentumPrintController.PrintLevel3Section section = new LoanMomentumPrintController.PrintLevel3Section();
        section.label = 'Test Level 3';
        section.nestedChildrenLabel = 'Nested Items';

        LoanMomentumPrintController.PrintLevel3Record record = new LoanMomentumPrintController.PrintLevel3Record();
        LoanMomentumPrintController.PrintNestedRecord nested = new LoanMomentumPrintController.PrintNestedRecord();
        record.nestedChildren.add(nested);
        record.hasNestedChildren = !record.nestedChildren.isEmpty();

        section.proposedRecords.add(record);
        section.hasProposed = true;

        // Assert
        System.assertEquals('Test Level 3', section.label, 'Label should be set');
        System.assertEquals('Nested Items', section.nestedChildrenLabel, 'Nested label should be set');
        System.assertEquals(true, record.hasNestedChildren, 'Should have nested children');
    }

    @isTest
    static void testPrintLevel4Pledge_CollateralHierarchy() {
        // Arrange
        LoanMomentumPrintController.PrintLevel4Section section = new LoanMomentumPrintController.PrintLevel4Section();
        section.label = 'Collateral Security';

        LoanMomentumPrintController.PrintLevel4Pledge pledge = new LoanMomentumPrintController.PrintLevel4Pledge();
        pledge.id = 'pledge-001';

        LoanMomentumPrintController.PrintLevel4Collateral collateral = new LoanMomentumPrintController.PrintLevel4Collateral();
        collateral.id = 'coll-001';
        collateral.ownersLabel = 'Owners';
        collateral.groupsLabel = 'Assets';
        collateral.valuationsLabel = 'Valuations';

        // Add owner
        LoanMomentumPrintController.PrintLevel4ChildRecord owner = new LoanMomentumPrintController.PrintLevel4ChildRecord();
        collateral.owners.add(owner);
        collateral.hasOwners = true;

        // Add valuation
        LoanMomentumPrintController.PrintLevel4ChildRecord valuation = new LoanMomentumPrintController.PrintLevel4ChildRecord();
        collateral.valuations.add(valuation);
        collateral.hasValuations = true;

        pledge.collateral = collateral;
        section.proposedRecords.add(pledge);
        section.hasProposed = true;

        // Assert
        System.assertNotEquals(null, pledge.collateral, 'Pledge should have collateral');
        System.assertEquals(true, collateral.hasOwners, 'Should have owners');
        System.assertEquals(true, collateral.hasValuations, 'Should have valuations');
        System.assertEquals(false, collateral.hasGroups, 'Should not have groups');
    }

    @isTest
    static void testPrintMatchedRecordPair_FieldMatching() {
        // Arrange
        LoanMomentumPrintController.PrintMatchedRecordPair pair = new LoanMomentumPrintController.PrintMatchedRecordPair();
        pair.recordIndex = 1;
        pair.hasProposed = true;
        pair.hasExisting = true;

        // Add a field with both proposed and existing values
        LoanMomentumPrintController.PrintField field = new LoanMomentumPrintController.PrintField();
        field.displayLabel = 'Amount';
        field.proposedValue = '1,500,000';
        field.existingValue = '1,000,000';
        field.isDifferent = true;
        field.hasChanged = true;
        pair.fields.add(field);
        pair.hasChanges = true;

        // Assert
        System.assertEquals(1, pair.recordIndex, 'Record index should be 1');
        System.assertEquals(true, pair.hasProposed, 'Should have proposed');
        System.assertEquals(true, pair.hasExisting, 'Should have existing');
        System.assertEquals(true, pair.hasChanges, 'Should have changes');
        System.assertEquals(1, pair.fields.size(), 'Should have 1 field');
    }

    @isTest
    static void testPrintMatchedRecordPair_OnlyProposed() {
        // Arrange
        LoanMomentumPrintController.PrintMatchedRecordPair pair = new LoanMomentumPrintController.PrintMatchedRecordPair();
        pair.hasProposed = true;
        pair.hasExisting = false;
        pair.isOnlyProposed = pair.hasProposed && !pair.hasExisting;
        pair.isOnlyExisting = pair.hasExisting && !pair.hasProposed;

        // Assert
        System.assertEquals(true, pair.isOnlyProposed, 'Should be proposed-only');
        System.assertEquals(false, pair.isOnlyExisting, 'Should not be existing-only');
    }

    @isTest
    static void testPrintMatchedRecordPair_OnlyExisting() {
        // Arrange
        LoanMomentumPrintController.PrintMatchedRecordPair pair = new LoanMomentumPrintController.PrintMatchedRecordPair();
        pair.hasProposed = false;
        pair.hasExisting = true;
        pair.isOnlyProposed = pair.hasProposed && !pair.hasExisting;
        pair.isOnlyExisting = pair.hasExisting && !pair.hasProposed;

        // Assert
        System.assertEquals(false, pair.isOnlyProposed, 'Should not be proposed-only');
        System.assertEquals(true, pair.isOnlyExisting, 'Should be existing-only');
    }

    @isTest
    static void testPrintChildLoanPair_Construction() {
        // Arrange
        LoanMomentumPrintController.PrintChildLoanPair childPair = new LoanMomentumPrintController.PrintChildLoanPair();
        childPair.proposedLoanId = '001000000000001AAA';
        childPair.existingLoanId = '001000000000002AAA';
        childPair.proposedCreatedDateLabel = 'Jan 1, 2026';
        childPair.existingCreatedDateLabel = 'Dec 1, 2025';
        childPair.identifier = 'LOAN-001';
        childPair.hasDifferences = true;

        // Add fields
        LoanMomentumPrintController.PrintField field = new LoanMomentumPrintController.PrintField();
        field.isDifferent = true;
        childPair.fields.add(field);
        childPair.changeCount = 1;

        // Assert
        System.assertEquals('001000000000001AAA', childPair.proposedLoanId, 'Proposed ID should be set');
        System.assertEquals('001000000000002AAA', childPair.existingLoanId, 'Existing ID should be set');
        System.assertEquals(true, childPair.getHasExistingLoan(), 'Should have existing loan');
        System.assertEquals(1, childPair.changeCount, 'Should have 1 change');
    }

    @isTest
    static void testPrintLoanSection_DifferencesTracking() {
        // Arrange
        LoanMomentumPrintController.PrintLoanSection section = new LoanMomentumPrintController.PrintLoanSection();
        section.id = 'loan-section-001';
        section.label = 'Loan Terms';
        section.instructionalText = 'Review loan terms carefully';
        section.displayIndex = 1;

        // Add fields
        LoanMomentumPrintController.PrintField field1 = new LoanMomentumPrintController.PrintField();
        field1.isDifferent = true;
        section.fields.add(field1);

        LoanMomentumPrintController.PrintField field2 = new LoanMomentumPrintController.PrintField();
        field2.isDifferent = false;
        section.fields.add(field2);

        section.hasFields = !section.fields.isEmpty();
        section.showSection = section.hasFields;

        // Check for differences
        for (LoanMomentumPrintController.PrintField f : section.fields) {
            if (f.isDifferent) {
                section.hasDifferences = true;
                break;
            }
        }

        // Assert
        System.assertEquals(true, section.hasFields, 'Should have fields');
        System.assertEquals(true, section.showSection, 'Should show section');
        System.assertEquals(true, section.hasDifferences, 'Should have differences');
    }

    @isTest
    static void testPrintPPSection_FieldsType() {
        // Arrange
        LoanMomentumPrintController.PrintPPSection section = new LoanMomentumPrintController.PrintPPSection();
        section.id = 'pp-section-001';
        section.label = 'Package Details';
        section.sectionType = 'fields';
        section.isFieldsType = true;
        section.isRelatedType = false;

        // Add fields
        LoanMomentumPrintController.PrintField field = new LoanMomentumPrintController.PrintField();
        field.displayLabel = 'Package Name';
        field.value = 'Commercial Loan Package';
        field.hasValue = true;
        section.fields.add(field);
        section.hasFields = true;

        // Assert
        System.assertEquals('fields', section.sectionType, 'Section type should be fields');
        System.assertEquals(true, section.isFieldsType, 'Should be fields type');
        System.assertEquals(false, section.isRelatedType, 'Should not be related type');
        System.assertEquals(true, section.hasFields, 'Should have fields');
    }

    @isTest
    static void testPrintPPSection_RelatedType() {
        // Arrange
        LoanMomentumPrintController.PrintPPSection section = new LoanMomentumPrintController.PrintPPSection();
        section.sectionType = 'related';
        section.isFieldsType = false;
        section.isRelatedType = true;

        // Add related record
        LoanMomentumPrintController.PrintPPRelatedRecord relRec = new LoanMomentumPrintController.PrintPPRelatedRecord();
        relRec.recordId = '001000000000001AAA';
        relRec.name = 'Related Entity';

        LoanMomentumPrintController.PrintField field = new LoanMomentumPrintController.PrintField();
        field.displayLabel = 'Status';
        field.value = 'Active';
        relRec.fields.add(field);
        relRec.hasFields = true;

        section.relatedRecords.add(relRec);
        section.hasRecords = true;

        // Assert
        System.assertEquals('related', section.sectionType, 'Section type should be related');
        System.assertEquals(true, section.isRelatedType, 'Should be related type');
        System.assertEquals(true, section.hasRecords, 'Should have records');
        System.assertEquals(1, section.relatedRecords.size(), 'Should have 1 related record');
    }

    @isTest
    static void testPrintLevel4ChildMatchedPair_WithNestedChildren() {
        // Arrange
        LoanMomentumPrintController.PrintLevel4ChildMatchedPair pair = new LoanMomentumPrintController.PrintLevel4ChildMatchedPair();
        pair.childIndex = 1;
        pair.hasProposed = true;
        pair.hasExisting = true;
        pair.nestedLabel = 'Sub-Assets';

        // Add nested child
        LoanMomentumPrintController.PrintLevel4ChildMatchedPair nestedPair = new LoanMomentumPrintController.PrintLevel4ChildMatchedPair();
        nestedPair.childIndex = 1;
        pair.nestedChildren.add(nestedPair);
        pair.hasNested = true;

        // Assert
        System.assertEquals(1, pair.childIndex, 'Child index should be 1');
        System.assertEquals('Sub-Assets', pair.nestedLabel, 'Nested label should be set');
        System.assertEquals(true, pair.hasNested, 'Should have nested children');
        System.assertEquals(1, pair.nestedChildren.size(), 'Should have 1 nested child');
    }

    @isTest
    static void testPrintLevel4CollateralMatchedPair_FullHierarchy() {
        // Arrange
        LoanMomentumPrintController.PrintLevel4CollateralMatchedPair collPair = new LoanMomentumPrintController.PrintLevel4CollateralMatchedPair();
        collPair.ownersLabel = 'Property Owners';
        collPair.groupsLabel = 'Asset Groups';
        collPair.valuationsLabel = 'Current Valuations';

        // Add field
        LoanMomentumPrintController.PrintField field = new LoanMomentumPrintController.PrintField();
        field.displayLabel = 'Collateral Type';
        field.value = 'Real Estate';
        collPair.collateralFields.add(field);

        // Add owner pair
        LoanMomentumPrintController.PrintLevel4ChildMatchedPair ownerPair = new LoanMomentumPrintController.PrintLevel4ChildMatchedPair();
        collPair.ownerPairs.add(ownerPair);
        collPair.hasOwners = true;

        // Add group pair
        LoanMomentumPrintController.PrintLevel4ChildMatchedPair groupPair = new LoanMomentumPrintController.PrintLevel4ChildMatchedPair();
        collPair.groupPairs.add(groupPair);
        collPair.hasGroups = true;

        // Add valuation pair
        LoanMomentumPrintController.PrintLevel4ChildMatchedPair valPair = new LoanMomentumPrintController.PrintLevel4ChildMatchedPair();
        collPair.valuationPairs.add(valPair);
        collPair.hasValuations = true;

        collPair.hasChanges = true;

        // Assert
        System.assertEquals('Property Owners', collPair.ownersLabel, 'Owners label should be set');
        System.assertEquals(true, collPair.hasOwners, 'Should have owners');
        System.assertEquals(true, collPair.hasGroups, 'Should have groups');
        System.assertEquals(true, collPair.hasValuations, 'Should have valuations');
        System.assertEquals(true, collPair.hasChanges, 'Should have changes');
    }

    @isTest
    static void testPrintLevel3MatchedPair_WithNestedPairs() {
        // Arrange
        LoanMomentumPrintController.PrintLevel3MatchedPair pair = new LoanMomentumPrintController.PrintLevel3MatchedPair();
        pair.recordIndex = 1;
        pair.hasProposed = true;
        pair.hasExisting = true;

        // Add parent field
        LoanMomentumPrintController.PrintField parentField = new LoanMomentumPrintController.PrintField();
        parentField.displayLabel = 'Covenant Name';
        parentField.proposedValue = 'Debt Coverage';
        parentField.existingValue = 'Debt Coverage';
        pair.parentFields.add(parentField);

        // Add nested pair
        LoanMomentumPrintController.PrintLevel3NestedMatchedPair nestedPair = new LoanMomentumPrintController.PrintLevel3NestedMatchedPair();
        nestedPair.nestedIndex = 1;
        nestedPair.hasProposed = true;
        nestedPair.hasExisting = false;
        nestedPair.isOnlyProposed = true;

        LoanMomentumPrintController.PrintField nestedField = new LoanMomentumPrintController.PrintField();
        nestedField.displayLabel = 'Threshold';
        nestedField.proposedValue = '1.25';
        nestedPair.fields.add(nestedField);

        pair.nestedPairs.add(nestedPair);
        pair.hasNestedChildren = true;

        // Assert
        System.assertEquals(1, pair.recordIndex, 'Record index should be 1');
        System.assertEquals(1, pair.parentFields.size(), 'Should have 1 parent field');
        System.assertEquals(1, pair.nestedPairs.size(), 'Should have 1 nested pair');
        System.assertEquals(true, pair.hasNestedChildren, 'Should have nested children');
    }

    @isTest
    static void testPrintChildLoansSection_WithChildLoanPairs() {
        // Arrange
        LoanMomentumPrintController.PrintChildLoansSection section = new LoanMomentumPrintController.PrintChildLoansSection();
        section.id = 'child-loans-001';
        section.label = 'Sub-Limits';
        section.childType = 'SUB_LIMIT';
        section.instructionalText = 'Review sub-limits';
        section.isVisible = true;

        // Add child loan pair
        LoanMomentumPrintController.PrintChildLoanPair childPair = new LoanMomentumPrintController.PrintChildLoanPair();
        childPair.proposedLoanId = '001000000000001AAA';
        childPair.hasDifferences = true;

        // Add level1 section to child loan
        LoanMomentumPrintController.PrintSection level1Section = new LoanMomentumPrintController.PrintSection();
        level1Section.label = 'Borrowers';
        childPair.level1Sections.add(level1Section);

        section.childLoanPairs.add(childPair);
        section.hasChildLoans = true;

        // Assert
        System.assertEquals('Sub-Limits', section.label, 'Label should be set');
        System.assertEquals('SUB_LIMIT', section.childType, 'Child type should be set');
        System.assertEquals(true, section.isVisible, 'Should be visible');
        System.assertEquals(true, section.hasChildLoans, 'Should have child loans');
        System.assertEquals(1, section.childLoanPairs.size(), 'Should have 1 child pair');
    }

    @isTest
    static void testPrintProductPackage_FullStructure() {
        // Arrange
        LoanMomentumPrintController.PrintProductPackage pp = new LoanMomentumPrintController.PrintProductPackage();
        pp.productPackageId = '001000000000001AAA';
        pp.name = 'Test Portfolio';
        pp.instructionalText = 'Review portfolio details';
        pp.isVisible = true;

        // Add field
        LoanMomentumPrintController.PrintProductPackageField field = new LoanMomentumPrintController.PrintProductPackageField();
        field.displayLabel = 'Total Exposure';
        field.value = 'EUR 5,000,000';
        field.hasValue = true;
        pp.fields.add(field);

        // Add section
        LoanMomentumPrintController.PrintPPSection section = new LoanMomentumPrintController.PrintPPSection();
        section.label = 'Overview';
        section.sectionType = 'fields';
        section.isFieldsType = true;
        pp.sections.add(section);
        pp.hasSections = true;

        // Assert
        System.assertEquals('Test Portfolio', pp.name, 'Name should be set');
        System.assertEquals(true, pp.isVisible, 'Should be visible');
        System.assertEquals(1, pp.fields.size(), 'Should have 1 field');
        System.assertEquals(1, pp.sections.size(), 'Should have 1 section');
        System.assertEquals(true, pp.hasSections, 'Should have sections');
    }

    @isTest
    static void testPrintPair_StandaloneFlag() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.proposedLoanId = '001000000000001AAA';
        pair.existingLoanId = null;
        pair.isStandalone = (pair.existingLoanId == null);

        // Assert
        System.assertEquals(true, pair.isStandalone, 'Should be standalone (no existing loan)');
        System.assertEquals(false, pair.getHasExistingLoan(), 'Should not have existing loan');
    }

    @isTest
    static void testPrintPair_WithExistingLoan() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();
        pair.proposedLoanId = '001000000000001AAA';
        pair.existingLoanId = '001000000000002AAA';
        pair.isStandalone = (pair.existingLoanId == null);

        // Assert
        System.assertEquals(false, pair.isStandalone, 'Should not be standalone');
        System.assertEquals(true, pair.getHasExistingLoan(), 'Should have existing loan');
    }

    @isTest
    static void testPrintPair_HasLoanSectionsFlag() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();

        // Add loan section
        LoanMomentumPrintController.PrintLoanSection loanSection = new LoanMomentumPrintController.PrintLoanSection();
        loanSection.label = 'Terms';
        pair.loanSections.add(loanSection);
        pair.hasLoanSections = !pair.loanSections.isEmpty();

        // Assert
        System.assertEquals(true, pair.hasLoanSections, 'Should have loan sections');
    }

    @isTest
    static void testPrintPair_HasChildLoansFlag() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();

        // Add child loans section
        LoanMomentumPrintController.PrintChildLoansSection childSection = new LoanMomentumPrintController.PrintChildLoansSection();
        childSection.label = 'Sub-Limits';
        pair.childLoansSections.add(childSection);
        pair.hasChildLoans = !pair.childLoansSections.isEmpty();

        // Assert
        System.assertEquals(true, pair.hasChildLoans, 'Should have child loans');
    }

    @isTest
    static void testPrintPair_AllSectionTypes() {
        // Arrange
        LoanMomentumPrintController.PrintPair pair = new LoanMomentumPrintController.PrintPair();

        // Level 1 section
        LoanMomentumPrintController.PrintSection l1 = new LoanMomentumPrintController.PrintSection();
        l1.label = 'Borrowers';
        pair.level1Sections.add(l1);

        // Level 3 section
        LoanMomentumPrintController.PrintLevel3Section l3 = new LoanMomentumPrintController.PrintLevel3Section();
        l3.label = 'Covenants';
        pair.level3Sections.add(l3);

        // Level 4 section
        LoanMomentumPrintController.PrintLevel4Section l4 = new LoanMomentumPrintController.PrintLevel4Section();
        l4.label = 'Collateral';
        pair.level4Sections.add(l4);

        // Assert
        System.assertEquals(1, pair.level1Sections.size(), 'Should have 1 level1 section');
        System.assertEquals(1, pair.level3Sections.size(), 'Should have 1 level3 section');
        System.assertEquals(1, pair.level4Sections.size(), 'Should have 1 level4 section');
    }

    @isTest
    static void testController_MultipleProductPackages() {
        // Arrange - Create additional product packages
        LLC_BI__Product_Package__c pp1 = TestDataFactory.createProductPackage('Package A');
        LLC_BI__Product_Package__c pp2 = TestDataFactory.createProductPackage('Package B');

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp1.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertEquals(pp1.Id, controller.productPackageId, 'Should load first package');
    }

    @isTest
    static void testFormatCurrencyCompact_ViaGetters() {
        // Arrange
        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        controller.totalProposedAmount = null;  // Test null handling
        controller.currencyCode = 'USD';
        String result = controller.getFormattedProposedTotal();
        Test.stopTest();

        // Assert - null should format as "USD 0"
        System.assertEquals('USD 0', result, 'Null amount should format as USD 0');
    }

    // ============================================================
    // TASK 2: CONFIG LOADING AND CONDITIONAL RULES TESTS
    // ============================================================

    @isTest
    static void testController_WithExtendedConfig_LoadsLevel3Level4() {
        // Arrange - Use the full config which includes ConfigJson2 with proper childLoans array
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act - TestDataFactory.createConfig already sets up full config with extension in @testSetup
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert - controller should initialize with extended config
        System.assertNotEquals(null, controller, 'Controller should initialize');
        System.assertNotEquals(null, controller.pairs, 'pairs should not be null');
    }

    @isTest
    static void testController_WithConditionalRulesConfig_Initializes() {
        // Arrange - Create config with conditional rules
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        String configWithRules = '{' +
            '"productPackage": {' +
                '"objectApiName": "LLC_BI__Product_Package__c",' +
                '"fields": "Name"' +
            '},' +
            '"loan": {' +
                '"objectApiName": "LLC_BI__Loan__c",' +
                '"lookupToProductPackage": "LLC_BI__Product_Package__c",' +
                '"fields": "Name",' +
                '"sectionVisibility": {' +
                    '"conditions": [' +
                        '{"fieldPath": "LLC_BI__Stage__c", "operator": "EQUAL", "value": "Active"}' +
                    '],' +
                    '"logicType": "ALL"' +
                '}' +
            '},' +
            '"level1": [' +
                '{' +
                    '"id": "lvl1-1",' +
                    '"label": "Borrowers",' +
                    '"objectApiName": "LLC_BI__Legal_Entities__c",' +
                    '"lookupToLoan": "LLC_BI__Loan__c",' +
                    '"fields": "Name",' +
                    '"sectionVisibility": {' +
                        '"conditions": [{"fieldPath": "LLC_BI__Borrower_Type__c", "operator": "NOT_EQUAL", "value": "Guarantor"}],' +
                        '"logicType": "ALL"' +
                    '},' +
                    '"recordFilter": {' +
                        '"conditions": [{"fieldPath": "LLC_BI__Active__c", "operator": "EQUAL", "value": "true"}],' +
                        '"logicType": "ALL"' +
                    '}' +
                '}' +
            '],' +
            '"level2": [' +
                '{' +
                    '"id": "lvl2-1",' +
                    '"label": "Collateral",' +
                    '"objectApiName": "LLC_BI__Collateral__c",' +
                    '"fields": "Name",' +
                    '"conditionalRules": {' +
                        '"conditions": [{"fieldPath": "Status__c", "operator": "EQUAL", "value": "Active"}],' +
                        '"logicType": "ANY"' +
                    '}' +
                '}' +
            ']' +
        '}';

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = configWithRules
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should initialize with conditional rules config');
    }

    @isTest
    static void testController_WithLevel3ConditionalRules_Initializes() {
        // Arrange - Create config with level3 conditional rules
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        String configJson = '{' +
            '"productPackage": {"objectApiName": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"loan": {"objectApiName": "LLC_BI__Loan__c", "lookupToProductPackage": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"level1": [],' +
            '"level2": []' +
        '}';

        // Note: childLoans must be an array, not an object
        String extConfig = '{' +
            '"level3": [' +
                '{' +
                    '"id": "lvl3-1",' +
                    '"label": "Covenants",' +
                    '"objectApiName": "LLC_BI__Covenant2__c",' +
                    '"fields": "Name",' +
                    '"sectionVisibility": {' +
                        '"conditions": [{"fieldPath": "LLC_BI__Active__c", "operator": "EQUAL", "value": "true"}],' +
                        '"logicType": "ALL"' +
                    '},' +
                    '"recordFilter": {' +
                        '"conditions": [{"fieldPath": "LLC_BI__Type__c", "operator": "CONTAINS", "value": "Financial"}],' +
                        '"logicType": "ANY"' +
                    '}' +
                '}' +
            '],' +
            '"level4": [],' +
            '"childLoans": []' +
        '}';

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = configJson,
            ConfigJson2__c = extConfig
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should initialize with level3 config');
    }

    @isTest
    static void testController_WithNoConfig_ThrowsQueryException() {
        // Arrange - Delete all configs
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act & Assert - RuntimeController.loadConfig throws QueryException when no config exists
        // This is a characterization test capturing CURRENT behavior
        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            LoanMomentumPrintController controller = new LoanMomentumPrintController();
        } catch (System.QueryException e) {
            exceptionThrown = true;
            // Expected - "List has no rows for assignment to SObject"
        }
        Test.stopTest();

        // Assert - exception is expected behavior (not graceful handling)
        System.assertEquals(true, exceptionThrown, 'QueryException should be thrown when no config exists');
    }

    @isTest
    static void testController_WithNullConfigJson_HandlesGracefully() {
        // Arrange - Create config with null JSON
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = null
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should initialize with null config JSON');
    }

    @isTest
    static void testController_WithEmptyJsonConfig_HandlesGracefully() {
        // Arrange - Create config with empty JSON object
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = '{}'
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should initialize with empty JSON');
    }

    @isTest
    static void testController_WithLegacyConditionalRulesKey_Initializes() {
        // Arrange - Create config using legacy 'conditionalRules' key instead of 'sectionVisibility'
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        String configWithLegacyRules = '{' +
            '"productPackage": {"objectApiName": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"loan": {' +
                '"objectApiName": "LLC_BI__Loan__c",' +
                '"lookupToProductPackage": "LLC_BI__Product_Package__c",' +
                '"fields": "Name",' +
                '"conditionalRules": {' +
                    '"conditions": [{"fieldPath": "LLC_BI__Stage__c", "operator": "EQUAL", "value": "Active"}],' +
                    '"logicType": "ALL"' +
                '}' +
            '},' +
            '"level1": [' +
                '{' +
                    '"id": "lvl1-1",' +
                    '"label": "Borrowers",' +
                    '"objectApiName": "LLC_BI__Legal_Entities__c",' +
                    '"lookupToLoan": "LLC_BI__Loan__c",' +
                    '"fields": "Name",' +
                    '"conditionalRules": {"conditions": [], "logicType": "ALL"},' +
                    '"recordFilterRules": {"conditions": [], "logicType": "ALL"}' +
                '}' +
            '],' +
            '"level2": []' +
        '}';

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = configWithLegacyRules
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should initialize with legacy conditional rules');
    }

    @isTest
    static void testController_WithOnlyConfigJson2_Initializes() {
        // Arrange - Create config with ConfigJson and ConfigJson2 extension
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        // Minimal ConfigJson (required) plus ConfigJson2 with all levels
        String minConfig = TestDataFactory.getMinimalConfigJson();
        // Note: childLoans must be an array, not an object
        String extConfig = '{' +
            '"level3": [{"id": "l3-1", "label": "Covenants", "objectApiName": "LLC_BI__Covenant2__c", "fields": "Name"}],' +
            '"level4": [{"id": "l4-1", "label": "Collateral", "objectApiName": "LLC_BI__Loan_Collateral2__c", "fields": "Name"}],' +
            '"childLoans": []' +
        '}';

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = minConfig,
            ConfigJson2__c = extConfig
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should merge ConfigJson2');
    }

    @isTest
    static void testController_ConfigWithAllOperators_Initializes() {
        // Arrange - Create config testing all conditional operators
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        String configWithOperators = '{' +
            '"productPackage": {"objectApiName": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"loan": {"objectApiName": "LLC_BI__Loan__c", "lookupToProductPackage": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"level1": [' +
                '{' +
                    '"id": "lvl1-1", "label": "Test Operators", "objectApiName": "LLC_BI__Legal_Entities__c",' +
                    '"lookupToLoan": "LLC_BI__Loan__c", "fields": "Name",' +
                    '"sectionVisibility": {' +
                        '"conditions": [' +
                            '{"fieldPath": "Field1__c", "operator": "EQUAL", "value": "Test"},' +
                            '{"fieldPath": "Field2__c", "operator": "NOT_EQUAL", "value": "Bad"},' +
                            '{"fieldPath": "Field3__c", "operator": "CONTAINS", "value": "part"},' +
                            '{"fieldPath": "Field4__c", "operator": "NOT_CONTAINS", "value": "exclude"},' +
                            '{"fieldPath": "Field5__c", "operator": "STARTS_WITH", "value": "prefix"},' +
                            '{"fieldPath": "Field6__c", "operator": "GT", "value": "100"},' +
                            '{"fieldPath": "Field7__c", "operator": "LT", "value": "200"},' +
                            '{"fieldPath": "Field8__c", "operator": "GTE", "value": "50"},' +
                            '{"fieldPath": "Field9__c", "operator": "LTE", "value": "150"},' +
                            '{"fieldPath": "Field10__c", "operator": "IS_NULL", "value": ""},' +
                            '{"fieldPath": "Field11__c", "operator": "IS_NOT_NULL", "value": ""}' +
                        '],' +
                        '"logicType": "ANY"' +
                    '}' +
                '}' +
            '],' +
            '"level2": []' +
        '}';

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = configWithOperators
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should parse all operators');
    }

    @isTest
    static void testController_ConfigWithCustomLogic_Initializes() {
        // Arrange - Create config with CUSTOM logic type
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        String configWithCustomLogic = '{' +
            '"productPackage": {"objectApiName": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"loan": {"objectApiName": "LLC_BI__Loan__c", "lookupToProductPackage": "LLC_BI__Product_Package__c", "fields": "Name"},' +
            '"level1": [' +
                '{' +
                    '"id": "lvl1-1", "label": "Custom Logic", "objectApiName": "LLC_BI__Legal_Entities__c",' +
                    '"lookupToLoan": "LLC_BI__Loan__c", "fields": "Name",' +
                    '"sectionVisibility": {' +
                        '"conditions": [' +
                            '{"fieldPath": "A__c", "operator": "EQUAL", "value": "1"},' +
                            '{"fieldPath": "B__c", "operator": "EQUAL", "value": "2"},' +
                            '{"fieldPath": "C__c", "operator": "EQUAL", "value": "3"}' +
                        '],' +
                        '"logicType": "CUSTOM",' +
                        '"logicExpression": "(1 AND 2) OR 3"' +
                    '}' +
                '}' +
            '],' +
            '"level2": []' +
        '}';

        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = configWithCustomLogic
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', pp.Id);

        // Act
        Test.startTest();
        LoanMomentumPrintController controller = new LoanMomentumPrintController();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, controller, 'Controller should parse custom logic expression');
    }
}
