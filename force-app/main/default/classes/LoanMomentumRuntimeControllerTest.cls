/**
 * @description Test class for LoanMomentumRuntimeController
 * Covers public entry points, config loading, DTO construction,
 * Product Package DTO building, loan pair computation, and edge cases.
 */
@isTest
private class LoanMomentumRuntimeControllerTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage();

        LLC_BI__Loan__c loan1 = TestDataFactory.createLoan()
            .withName('Proposed Loan 1')
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        LLC_BI__Loan__c loan2 = TestDataFactory.createLoan()
            .withName('Proposed Loan 2')
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        // Create existing loan (not on the PP)
        LLC_BI__Loan__c existingLoan = TestDataFactory.createLoan()
            .withName('Existing Loan')
            .noProductPackage()
            .noRelatedRecords()
            .build();

        // Create LoanRenewal junction (proposed -> existing)
        LLC_BI__LoanRenewal__c renewal = new LLC_BI__LoanRenewal__c(
            LLC_BI__RenewalLoanId__c = loan1.Id,
            LLC_BI__ParentLoanId__c = existingLoan.Id
        );
        insert renewal;

        // Create config
        TestDataFactory.createConfig(TestDataFactory.getFullConfigJson());
    }

    // ============================================================
    // LOAD CONFIG TESTS
    // ============================================================

    @isTest
    static void testLoadConfig_Success() {
        Test.startTest();
        LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();
        Test.stopTest();

        Assert.isNotNull(cfg, 'Config should not be null');
        Assert.isNotNull(cfg.productPackage, 'Product package config should exist');
        Assert.isNotNull(cfg.loan, 'Loan config should exist');
        Assert.areEqual('LLC_BI__Product_Package__c', cfg.productPackage.objectApiName,
            'PP object API name should match config');
        Assert.areEqual('LLC_BI__Loan__c', cfg.loan.objectApiName,
            'Loan object API name should match config');
    }

    @isTest
    static void testLoadConfig_WithExtension() {
        // Delete existing and create config with extension
        delete [SELECT Id FROM Loan_Momentum_Config__c];
        TestDataFactory.createConfigWithExtension(
            TestDataFactory.getFullConfigJson(),
            TestDataFactory.getExtensionConfigJson()
        );

        Test.startTest();
        LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();
        Test.stopTest();

        Assert.isNotNull(cfg, 'Config should not be null');
        Assert.isNotNull(cfg.level3, 'Level3 from extension should be merged');
        Assert.isTrue(!cfg.level3.isEmpty(), 'Level3 should have entries');
    }

    @isTest
    static void testLoadConfig_NoConfigRecord() {
        delete [SELECT Id FROM Loan_Momentum_Config__c];

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        // loadConfig queries WITH SECURITY_ENFORCED and no records => QueryException
        Assert.isTrue(exceptionThrown, 'Should throw when no config record exists');
    }

    // ============================================================
    // GET LOANS FOR PRODUCT PACKAGE TESTS
    // ============================================================

    @isTest
    static void testGetLoansForProductPackage_ValidId() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];

        Test.startTest();
        List<LLC_BI__Loan__c> loans = LoanMomentumRuntimeController.getLoansForProductPackage(pp.Id);
        Test.stopTest();

        Assert.isNotNull(loans, 'Should return loan list');
        Assert.areEqual(2, loans.size(), 'Should return 2 loans for the PP');
    }

    @isTest
    static void testGetLoansForProductPackage_NullId() {
        Test.startTest();
        List<LLC_BI__Loan__c> loans = LoanMomentumRuntimeController.getLoansForProductPackage(null);
        Test.stopTest();

        Assert.isNotNull(loans, 'Should return empty list, not null');
        Assert.areEqual(0, loans.size(), 'Should have no loans for null Id');
    }

    @isTest
    static void testGetLoansForProductPackage_InvalidId() {
        // Use the existing loan's Id (which is not a PP Id)
        LLC_BI__Loan__c loan = [SELECT Id FROM LLC_BI__Loan__c LIMIT 1];

        Test.startTest();
        List<LLC_BI__Loan__c> loans = LoanMomentumRuntimeController.getLoansForProductPackage(loan.Id);
        Test.stopTest();

        Assert.isNotNull(loans, 'Should return list (possibly empty)');
    }

    // ============================================================
    // GET LOAN PAIRS FOR PRODUCT PACKAGE TESTS
    // ============================================================

    @isTest
    static void testGetLoanPairsForProductPackage_WithCachedData() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [
            SELECT Id FROM LLC_BI__Loan__c
            WHERE LLC_BI__Product_Package__c = :pp.Id
            LIMIT 1
        ];

        // Pre-populate cache
        String fakePairJson = '[{"proposedLoanId":"' + loan.Id + '","existingLoanId":null,"fields":[],"hasDifferences":false,"loanSections":[],"level1Sections":[],"level3Sections":[],"level4Sections":[]}]';
        LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, fakePairJson, System.now().addDays(1), '1.0.0', null
        );
        // Also save PP row as READY
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"name":"Test PP"}', System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        List<LoanMomentumRuntimeController.LoanPairDto> pairs =
            LoanMomentumRuntimeController.getLoanPairsForProductPackage(pp.Id);
        Test.stopTest();

        Assert.isNotNull(pairs, 'Should return loan pairs');
    }

    @isTest
    static void testGetLoanPairsForProductPackage_NullId() {
        Test.startTest();
        List<LoanMomentumRuntimeController.LoanPairDto> pairs =
            LoanMomentumRuntimeController.getLoanPairsForProductPackage(null);
        Test.stopTest();

        Assert.isNotNull(pairs, 'Should return empty list for null Id');
        Assert.areEqual(0, pairs.size(), 'Should have no pairs');
    }

    // ============================================================
    // GET LOAN MOMENTUM DATA TESTS
    // ============================================================

    @isTest
    static void testGetLoanMomentumData_ValidId() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LLC_BI__Loan__c loan = [
            SELECT Id FROM LLC_BI__Loan__c
            WHERE LLC_BI__Product_Package__c = :pp.Id
            LIMIT 1
        ];

        // Pre-populate cache for the combined response
        String fakePairJson = '[{"proposedLoanId":"' + loan.Id + '","existingLoanId":null,"fields":[],"hasDifferences":false,"loanSections":[],"level1Sections":[],"level3Sections":[],"level4Sections":[]}]';
        LoanMomentumCacheService.saveLoanComparisonForLoan(
            loan.Id, pp.Id, fakePairJson, System.now().addDays(1), '1.0.0', null
        );
        LoanMomentumCacheService.saveLoanComparison(
            pp.Id, '{"name":"Test PP","productPackageId":"' + pp.Id + '","fields":[]}',
            System.now().addDays(1), '1.0.0', null
        );

        Test.startTest();
        LoanMomentumRuntimeController.LoanMomentumResponseDto response =
            LoanMomentumRuntimeController.getLoanMomentumData(pp.Id);
        Test.stopTest();

        Assert.isNotNull(response, 'Should return response DTO');
    }

    @isTest
    static void testGetLoanMomentumData_NullId() {
        Test.startTest();
        LoanMomentumRuntimeController.LoanMomentumResponseDto response =
            LoanMomentumRuntimeController.getLoanMomentumData(null);
        Test.stopTest();

        Assert.isNotNull(response, 'Should return response DTO for null Id');
        Assert.isNotNull(response.loanPairs, 'Should have empty loan pairs list');
    }

    // ============================================================
    // BUILD PRODUCT PACKAGE DTO FOR CACHE TESTS
    // ============================================================

    @isTest
    static void testBuildProductPackageDtoForCache() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();

        Test.startTest();
        LoanMomentumRuntimeController.ProductPackageDto ppDto =
            LoanMomentumRuntimeController.buildProductPackageDtoForCache(cfg, pp.Id);
        Test.stopTest();

        Assert.isNotNull(ppDto, 'PP DTO should not be null');
        Assert.areEqual(pp.Id, ppDto.productPackageId, 'PP Id should match');
        Assert.isNotNull(ppDto.name, 'PP name should be set');
        Assert.isNotNull(ppDto.fields, 'PP fields should be initialized');
    }

    // ============================================================
    // COMPUTE LOAN PAIRS INTERNAL TESTS
    // ============================================================

    @isTest
    static void testComputeLoanPairsInternal() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();

        Test.startTest();
        List<LoanMomentumRuntimeController.LoanPairDto> pairs =
            LoanMomentumRuntimeController.computeLoanPairsInternal(cfg, pp.Id);
        Test.stopTest();

        Assert.isNotNull(pairs, 'Should return loan pairs');
        // We have 2 loans on the PP, so we expect 2 pairs
        Assert.areEqual(2, pairs.size(), 'Should have 2 loan pairs');

        // Verify the loan with a renewal has an existing loan paired
        Boolean foundPairedLoan = false;
        for (LoanMomentumRuntimeController.LoanPairDto pair : pairs) {
            Assert.isNotNull(pair.proposedLoanId, 'proposedLoanId should not be null');
            if (pair.existingLoanId != null) {
                foundPairedLoan = true;
            }
        }
        Assert.isTrue(foundPairedLoan, 'At least one loan should be paired via LoanRenewal');
    }

    // ============================================================
    // COMPUTE LOAN PAIRS FOR BATCH TESTS
    // ============================================================

    @isTest
    static void testComputeLoanPairsForBatch() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c LIMIT 1];
        List<LLC_BI__Loan__c> loans = [
            SELECT Id FROM LLC_BI__Loan__c
            WHERE LLC_BI__Product_Package__c = :pp.Id
        ];
        List<Id> batchLoanIds = new List<Id>();
        for (LLC_BI__Loan__c loan : loans) {
            batchLoanIds.add(loan.Id);
        }

        LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();

        Test.startTest();
        List<LoanMomentumRuntimeController.LoanPairDto> pairs =
            LoanMomentumRuntimeController.computeLoanPairsForBatch(cfg, pp.Id, batchLoanIds);
        Test.stopTest();

        Assert.isNotNull(pairs, 'Should return loan pairs for batch');
        Assert.areEqual(loans.size(), pairs.size(), 'Should have a pair per loan in batch');
    }

    // ============================================================
    // DTO COVERAGE TESTS
    // ============================================================

    @isTest
    static void testFieldValueDto() {
        LoanMomentumRuntimeController.FieldValueDto dto = new LoanMomentumRuntimeController.FieldValueDto();
        dto.apiName = 'Name';
        dto.label = 'Name';
        dto.displayLabel = 'Account Name';
        dto.value = 'Test Value';
        dto.helpText = 'Help text';
        dto.isChanged = false;

        Assert.areEqual('Name', dto.apiName, 'apiName should be accessible');
        Assert.areEqual('Account Name', dto.displayLabel, 'displayLabel should be accessible');
        Assert.areEqual('Help text', dto.helpText, 'helpText should be accessible');
        Assert.isFalse(dto.isChanged, 'isChanged should be false');
    }

    @isTest
    static void testChildRecordDto() {
        LoanMomentumRuntimeController.ChildRecordDto dto = new LoanMomentumRuntimeController.ChildRecordDto();
        dto.id = 'test-id';
        dto.isChanged = true;
        dto.fields = new List<LoanMomentumRuntimeController.FieldValueDto>();

        Assert.areEqual('test-id', dto.id, 'id should be accessible');
        Assert.isTrue(dto.isChanged, 'isChanged should be true');
        Assert.isNotNull(dto.fields, 'fields should be initialized');
    }

    @isTest
    static void testLevel1SectionDto() {
        LoanMomentumRuntimeController.Level1SectionDto dto = new LoanMomentumRuntimeController.Level1SectionDto();
        dto.id = 'lvl1-1';
        dto.label = 'Borrowing Structure';
        dto.objectApiName = 'LLC_BI__Legal_Entities__c';
        dto.instructionalText = 'Review borrowers';
        dto.existingRecords = new List<LoanMomentumRuntimeController.ChildRecordDto>();
        dto.proposedRecords = new List<LoanMomentumRuntimeController.ChildRecordDto>();
        dto.hasDifferences = false;
        dto.isVisible = true;

        Assert.areEqual('lvl1-1', dto.id, 'id should be accessible');
        Assert.isTrue(dto.isVisible, 'isVisible should be true');
    }

    @isTest
    static void testLoanFieldDto() {
        LoanMomentumRuntimeController.LoanFieldDto dto = new LoanMomentumRuntimeController.LoanFieldDto();
        dto.apiName = 'LLC_BI__Amount__c';
        dto.label = 'Loan Amount';
        dto.displayLabel = 'Amount';
        dto.existingValue = '100000';
        dto.proposedValue = '150000';
        dto.isDifferent = true;
        dto.helpText = 'Total loan amount';

        Assert.areEqual('Amount', dto.displayLabel, 'displayLabel should be accessible');
        Assert.isTrue(dto.isDifferent, 'isDifferent should be true');
    }

    @isTest
    static void testLoanPairDto() {
        LoanMomentumRuntimeController.LoanPairDto dto = new LoanMomentumRuntimeController.LoanPairDto();
        dto.proposedLoanId = null;
        dto.existingLoanId = null;
        dto.existingCreatedDateLabel = '01/01/2025';
        dto.proposedCreatedDateLabel = '01/15/2025';
        dto.fields = new List<LoanMomentumRuntimeController.LoanFieldDto>();
        dto.hasDifferences = true;
        dto.loanSections = new List<LoanMomentumRuntimeController.LoanSectionDto>();
        dto.level1Sections = new List<LoanMomentumRuntimeController.Level1SectionDto>();
        dto.level3Sections = new List<LoanMomentumRuntimeController.Level3SectionDto>();
        dto.level4Sections = new List<LoanMomentumRuntimeController.Level4SectionDto>();
        dto.loanInstructionalText = 'Review this loan';
        dto.isVisible = true;
        dto.childLoansSections = new List<LoanMomentumRuntimeController.ChildLoansSectionDto>();

        Assert.isTrue(dto.hasDifferences, 'hasDifferences should be true');
        Assert.isTrue(dto.isVisible, 'isVisible should be true');
    }

    @isTest
    static void testProductPackageDto() {
        LoanMomentumRuntimeController.ProductPackageDto dto = new LoanMomentumRuntimeController.ProductPackageDto();
        dto.productPackageId = null;
        dto.name = 'Test PP';
        dto.fields = new List<LoanMomentumRuntimeController.ProductPackageFieldDto>();
        dto.instructionalText = 'Review package';
        dto.sections = new List<LoanMomentumRuntimeController.ProductPackageSectionDto>();
        dto.isVisible = true;

        Assert.areEqual('Test PP', dto.name, 'name should be accessible');
    }

    @isTest
    static void testProductPackageSectionDto() {
        LoanMomentumRuntimeController.ProductPackageSectionDto dto =
            new LoanMomentumRuntimeController.ProductPackageSectionDto();
        dto.id = 'sec-1';
        dto.label = 'Key Terms';
        dto.sectionType = 'fields';
        dto.instructionalText = 'Review terms';
        dto.displayIndex = 1;
        dto.fields = new List<LoanMomentumRuntimeController.ProductPackageFieldDto>();
        dto.childObjectApiName = null;
        dto.relatedRecords = null;
        dto.isVisible = true;

        Assert.areEqual('fields', dto.sectionType, 'sectionType should be accessible');
    }

    @isTest
    static void testLoanSectionDto() {
        LoanMomentumRuntimeController.LoanSectionDto dto = new LoanMomentumRuntimeController.LoanSectionDto();
        dto.id = 'loan-sec-1';
        dto.label = 'Financial Details';
        dto.instructionalText = 'Review financials';
        dto.displayIndex = 0;
        dto.fields = new List<LoanMomentumRuntimeController.LoanFieldDto>();
        dto.hasDifferences = false;
        dto.isVisible = true;

        Assert.areEqual('loan-sec-1', dto.id, 'id should be accessible');
    }

    @isTest
    static void testLoanMomentumResponseDto() {
        LoanMomentumRuntimeController.LoanMomentumResponseDto dto =
            new LoanMomentumRuntimeController.LoanMomentumResponseDto();
        dto.productPackage = new LoanMomentumRuntimeController.ProductPackageDto();
        dto.loanPairs = new List<LoanMomentumRuntimeController.LoanPairDto>();

        Assert.isNotNull(dto.productPackage, 'productPackage should be accessible');
        Assert.isNotNull(dto.loanPairs, 'loanPairs should be accessible');
    }

    @isTest
    static void testChildLoansDtos() {
        LoanMomentumRuntimeController.ChildLoansSectionDto sectionDto =
            new LoanMomentumRuntimeController.ChildLoansSectionDto();
        sectionDto.id = 'child-1';
        sectionDto.label = 'Limits';
        sectionDto.childType = 'limit';
        sectionDto.instructionalText = 'Review limits';
        sectionDto.childLoanPairs = new List<LoanMomentumRuntimeController.ChildLoanPairDto>();
        sectionDto.hasDifferences = false;
        sectionDto.isVisible = true;

        LoanMomentumRuntimeController.ChildLoanPairDto pairDto =
            new LoanMomentumRuntimeController.ChildLoanPairDto();
        pairDto.proposedLoanId = null;
        pairDto.existingLoanId = null;
        pairDto.fields = new List<LoanMomentumRuntimeController.LoanFieldDto>();
        pairDto.hasDifferences = false;
        pairDto.isVisible = true;
        pairDto.level1Sections = new List<LoanMomentumRuntimeController.Level1SectionDto>();
        pairDto.nestedChildLoans = new List<LoanMomentumRuntimeController.ChildLoanPairDto>();

        Assert.areEqual('limit', sectionDto.childType, 'childType should be accessible');
    }

    @isTest
    static void testLevel3Dtos() {
        LoanMomentumRuntimeController.NestedChildRecordDto nestedDto =
            new LoanMomentumRuntimeController.NestedChildRecordDto();
        nestedDto.id = 'nested-1';
        nestedDto.isChanged = false;
        nestedDto.fields = new List<LoanMomentumRuntimeController.FieldValueDto>();

        LoanMomentumRuntimeController.ParentRecordDto parentDto =
            new LoanMomentumRuntimeController.ParentRecordDto();
        parentDto.id = 'parent-1';
        parentDto.isChanged = true;
        parentDto.fields = new List<LoanMomentumRuntimeController.FieldValueDto>();
        parentDto.nestedChildren = new List<LoanMomentumRuntimeController.NestedChildRecordDto>{ nestedDto };

        LoanMomentumRuntimeController.Level3SectionDto sectionDto =
            new LoanMomentumRuntimeController.Level3SectionDto();
        sectionDto.id = 'lvl3-1';
        sectionDto.label = 'Covenants';
        sectionDto.objectApiName = 'LLC_BI__Covenant2__c';
        sectionDto.instructionalText = 'Review covenants';
        sectionDto.nestedChildrenLabel = 'Sub-items';
        sectionDto.existingRecords = new List<LoanMomentumRuntimeController.ParentRecordDto>();
        sectionDto.proposedRecords = new List<LoanMomentumRuntimeController.ParentRecordDto>{ parentDto };
        sectionDto.hasDifferences = true;
        sectionDto.isVisible = true;

        Assert.areEqual('Covenants', sectionDto.label, 'label should be accessible');
    }

    @isTest
    static void testLevel4Dtos() {
        LoanMomentumRuntimeController.Level4FieldValueDto fieldDto =
            new LoanMomentumRuntimeController.Level4FieldValueDto();
        fieldDto.apiName = 'Name';
        fieldDto.label = 'Name';
        fieldDto.displayLabel = 'Collateral Name';
        fieldDto.value = 'Real Estate';
        fieldDto.baselineValue = 'Real Estate';
        fieldDto.isChanged = false;
        fieldDto.helpText = 'Name of collateral';

        LoanMomentumRuntimeController.Level4ChildRecordDto childDto =
            new LoanMomentumRuntimeController.Level4ChildRecordDto();
        childDto.id = 'child-rec-1';
        childDto.recordType = 'owner';
        childDto.isChanged = false;
        childDto.fields = new List<LoanMomentumRuntimeController.Level4FieldValueDto>{ fieldDto };
        childDto.children = null;
        childDto.childrenLabel = null;

        LoanMomentumRuntimeController.Level4CollateralRecordDto collateralDto =
            new LoanMomentumRuntimeController.Level4CollateralRecordDto();
        collateralDto.id = 'coll-1';
        collateralDto.isChanged = false;
        collateralDto.fields = new List<LoanMomentumRuntimeController.Level4FieldValueDto>();
        collateralDto.owners = new List<LoanMomentumRuntimeController.Level4ChildRecordDto>{ childDto };
        collateralDto.groups = new List<LoanMomentumRuntimeController.Level4ChildRecordDto>();
        collateralDto.valuations = new List<LoanMomentumRuntimeController.Level4ChildRecordDto>();
        collateralDto.ownersLabel = 'Owners';
        collateralDto.groupsLabel = 'Groups';
        collateralDto.valuationsLabel = 'Valuations';

        LoanMomentumRuntimeController.Level4PledgeRecordDto pledgeDto =
            new LoanMomentumRuntimeController.Level4PledgeRecordDto();
        pledgeDto.id = 'pledge-1';
        pledgeDto.isChanged = false;
        pledgeDto.fields = new List<LoanMomentumRuntimeController.Level4FieldValueDto>();
        pledgeDto.collateral = collateralDto;

        LoanMomentumRuntimeController.Level4SectionDto sectionDto =
            new LoanMomentumRuntimeController.Level4SectionDto();
        sectionDto.id = 'lvl4-1';
        sectionDto.label = 'Collateral';
        sectionDto.instructionalText = 'Review collateral';
        sectionDto.existingRecords = new List<LoanMomentumRuntimeController.Level4PledgeRecordDto>();
        sectionDto.proposedRecords = new List<LoanMomentumRuntimeController.Level4PledgeRecordDto>{ pledgeDto };
        sectionDto.hasDifferences = false;
        sectionDto.isVisible = true;

        Assert.areEqual('Collateral', sectionDto.label, 'label should be accessible');
        Assert.areEqual('Owners', collateralDto.ownersLabel, 'ownersLabel should be accessible');
    }

    @isTest
    static void testProductPackageRelatedRecordDto() {
        LoanMomentumRuntimeController.ProductPackageRelatedRecordDto dto =
            new LoanMomentumRuntimeController.ProductPackageRelatedRecordDto();
        dto.id = 'rec-1';
        dto.fields = new List<LoanMomentumRuntimeController.ProductPackageFieldDto>();

        Assert.areEqual('rec-1', dto.id, 'id should be accessible');
    }

    @isTest
    static void testProductPackageFieldDto() {
        LoanMomentumRuntimeController.ProductPackageFieldDto dto =
            new LoanMomentumRuntimeController.ProductPackageFieldDto();
        dto.apiName = 'Name';
        dto.label = 'Package Name';
        dto.displayLabel = 'PP Name';
        dto.value = 'Test';
        dto.helpText = 'Name of the package';

        Assert.areEqual('PP Name', dto.displayLabel, 'displayLabel should be accessible');
    }

    // ============================================================
    // CONFIG CLASS COVERAGE
    // ============================================================

    @isTest
    static void testConfigClasses() {
        // ProductPackageConfig
        LoanMomentumRuntimeController.ProductPackageConfig ppCfg =
            new LoanMomentumRuntimeController.ProductPackageConfig();
        ppCfg.objectApiName = 'LLC_BI__Product_Package__c';
        ppCfg.fields = 'Name';
        ppCfg.instructionalText = 'text';
        ppCfg.filterExpression = null;
        ppCfg.fieldOverrides = null;
        ppCfg.sectionVisibility = null;

        // LoanConfig
        LoanMomentumRuntimeController.LoanConfig loanCfg =
            new LoanMomentumRuntimeController.LoanConfig();
        loanCfg.objectApiName = 'LLC_BI__Loan__c';
        loanCfg.lookupToProductPackage = 'LLC_BI__Product_Package__c';
        loanCfg.fields = 'Name';
        loanCfg.instructionalText = 'text';
        loanCfg.filterExpression = null;
        loanCfg.fieldOverrides = null;
        loanCfg.sectionVisibility = null;

        // Level1Config
        LoanMomentumRuntimeController.Level1Config l1 =
            new LoanMomentumRuntimeController.Level1Config();
        l1.id = 'lvl1';
        l1.label = 'test';
        l1.objectApiName = 'LLC_BI__Legal_Entities__c';
        l1.lookupToLoan = 'LLC_BI__Loan__c';
        l1.fields = 'Name';
        l1.comparisonKeyField = null;
        l1.instructionalText = null;
        l1.filterExpression = null;
        l1.fieldOverrides = null;
        l1.sectionVisibility = null;
        l1.recordFilter = null;

        // Level2Config
        LoanMomentumRuntimeController.Level2Config l2 =
            new LoanMomentumRuntimeController.Level2Config();
        l2.id = 'lvl2';
        l2.label = 'test';
        l2.junctionObjectApiName = 'JunctionObj__c';
        l2.junctionLookupToLoan = 'Loan__c';
        l2.junctionLookupToTarget = 'Target__c';
        l2.junctionFields = 'Name';
        l2.targetObjectApiName = 'TargetObj__c';
        l2.targetFields = 'Name';
        l2.comparisonKeyField = null;
        l2.instructionalText = null;
        l2.filterExpression = null;
        l2.junctionFieldOverrides = null;
        l2.targetFieldOverrides = null;
        l2.enableBaselineCapture = false;

        // RootConfig
        LoanMomentumRuntimeController.RootConfig root =
            new LoanMomentumRuntimeController.RootConfig();
        root.productPackage = ppCfg;
        root.productPackageSections = null;
        root.loan = loanCfg;
        root.loanSections = null;
        root.level1 = new List<LoanMomentumRuntimeController.Level1Config>{ l1 };
        root.level2 = new List<LoanMomentumRuntimeController.Level2Config>{ l2 };
        root.level3 = null;
        root.level4 = null;
        root.childLoans = null;

        Assert.isNotNull(root.productPackage, 'RootConfig should have productPackage');

        // ChildLoansConfig
        LoanMomentumRuntimeController.ChildLoansConfig childCfg =
            new LoanMomentumRuntimeController.ChildLoansConfig();
        childCfg.id = 'cl-1';
        childCfg.label = 'Limits';
        childCfg.childType = 'limit';
        childCfg.identifierField = 'LLC_BI__Is_Limit__c';
        childCfg.parentLookupField = 'LLC_BI__ParentLoan__c';
        childCfg.fields = 'Name';
        childCfg.instructionalText = null;
        childCfg.fieldOverrides = null;
        childCfg.sectionVisibility = null;
        childCfg.recordFilter = null;
        childCfg.level1 = null;

        Assert.areEqual('limit', childCfg.childType, 'ChildLoansConfig childType should be accessible');

        // Level3Config
        LoanMomentumRuntimeController.Level3Config l3 =
            new LoanMomentumRuntimeController.Level3Config();
        l3.id = 'lvl3';
        l3.label = 'test';
        l3.parentObjectApiName = 'Parent__c';
        l3.parentLookupToLoan = 'Loan__c';
        l3.parentFields = 'Name';
        l3.comparisonKeyField = null;
        l3.nestedChildObjectApiName = 'Child__c';
        l3.nestedChildLookupToParent = 'Parent__c';
        l3.nestedChildFields = 'Name';
        l3.nestedComparisonKeyField = null;
        l3.nestedChildrenLabel = 'Children';
        l3.instructionalText = null;
        l3.filterExpression = null;
        l3.parentFieldOverrides = null;
        l3.nestedChildFieldOverrides = null;
        l3.sectionVisibility = null;
        l3.recordFilter = null;

        Assert.areEqual('Children', l3.nestedChildrenLabel, 'Level3Config nestedChildrenLabel should be accessible');

        // Level4Config
        LoanMomentumRuntimeController.Level4Config l4 =
            new LoanMomentumRuntimeController.Level4Config();
        l4.id = 'lvl4';
        l4.label = 'Collateral';
        l4.instructionalText = null;
        l4.pledgeObjectApiName = 'LLC_BI__Loan_Collateral2__c';
        l4.pledgeLookupToLoan = 'LLC_BI__Loan__c';
        l4.pledgeLookupToCollateral = 'LLC_BI__Collateral__c';
        l4.pledgeFields = 'Name';
        l4.pledgeComparisonKeyField = null;
        l4.pledgeFieldOverrides = null;
        l4.collateralObjectApiName = 'LLC_BI__Collateral__c';
        l4.collateralFields = 'Name';
        l4.collateralComparisonKeyField = null;
        l4.collateralFieldOverrides = null;
        l4.owners = null;
        l4.groups = null;
        l4.valuations = null;
        l4.sectionVisibility = null;
        l4.recordFilter = null;
        l4.enableBaselineCapture = true;

        Assert.isTrue(l4.enableBaselineCapture, 'Level4Config enableBaselineCapture should be accessible');

        // Level4ChildConfig
        LoanMomentumRuntimeController.Level4ChildConfig l4child =
            new LoanMomentumRuntimeController.Level4ChildConfig();
        l4child.id = 'l4c-1';
        l4child.label = 'Owners';
        l4child.objectApiName = 'LLC_BI__Account_Collateral__c';
        l4child.lookupToCollateral = 'LLC_BI__Collateral__c';
        l4child.fields = 'Name';
        l4child.comparisonKeyField = null;
        l4child.fieldOverrides = null;
        l4child.nestedChildObjectApiName = null;
        l4child.nestedChildLookupField = null;
        l4child.nestedChildFields = null;
        l4child.nestedComparisonKeyField = null;
        l4child.nestedChildLabel = null;
        l4child.nestedFieldOverrides = null;
        l4child.nestedChildCollateralLookup = null;
        l4child.nestedChildCollateralFields = null;
        l4child.nestedChildCollateralFieldOverrides = null;
        l4child.deepNestedObjectApiName = null;
        l4child.deepNestedLookupField = null;
        l4child.deepNestedFields = null;
        l4child.deepNestedComparisonKeyField = null;
        l4child.deepNestedLabel = null;
        l4child.deepNestedFieldOverrides = null;
        l4child.recordFilter = null;

        Assert.areEqual('Owners', l4child.label, 'Level4ChildConfig label should be accessible');

        // FieldOverrideConfig
        LoanMomentumRuntimeController.FieldOverrideConfig override1 =
            new LoanMomentumRuntimeController.FieldOverrideConfig();
        override1.label = 'Custom Label';
        override1.helpText = 'Custom help';
        Assert.areEqual('Custom Label', override1.label, 'FieldOverrideConfig label should be accessible');

        // ConditionConfig
        LoanMomentumRuntimeController.ConditionConfig condCfg =
            new LoanMomentumRuntimeController.ConditionConfig();
        condCfg.fieldPath = 'Status__c';
        condCfg.operator = 'equals';
        condCfg.value = 'Active';
        Assert.areEqual('equals', condCfg.operator, 'ConditionConfig operator should be accessible');

        // ConditionalRulesConfig
        LoanMomentumRuntimeController.ConditionalRulesConfig rulesCfg =
            new LoanMomentumRuntimeController.ConditionalRulesConfig();
        rulesCfg.conditions = new List<LoanMomentumRuntimeController.ConditionConfig>{ condCfg };
        rulesCfg.logicType = 'AND';
        Assert.areEqual('AND', rulesCfg.logicType, 'ConditionalRulesConfig logicType should be accessible');

        // ProductPackageSectionConfig
        LoanMomentumRuntimeController.ProductPackageSectionConfig ppSecCfg =
            new LoanMomentumRuntimeController.ProductPackageSectionConfig();
        ppSecCfg.id = 'pp-sec-1';
        ppSecCfg.label = 'Key Terms';
        ppSecCfg.sectionType = 'fields';
        Assert.areEqual('Key Terms', ppSecCfg.label, 'ProductPackageSectionConfig label should be accessible');

        // LoanSectionConfig
        LoanMomentumRuntimeController.LoanSectionConfig loanSecCfg =
            new LoanMomentumRuntimeController.LoanSectionConfig();
        loanSecCfg.id = 'loan-sec-1';
        loanSecCfg.label = 'Financial Details';
        Assert.areEqual('Financial Details', loanSecCfg.label, 'LoanSectionConfig label should be accessible');
    }
}
