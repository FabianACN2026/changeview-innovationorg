/**
 * @description Centralized Test Data Factory for Loan Momentum application.
 * Provides builder pattern for creating test data with realistic defaults.
 * Use this factory in all Apex unit tests to ensure consistent test data creation.
 *
 * Usage:
 *   // Simple loan creation
 *   LLC_BI__Loan__c loan = TestDataFactory.createLoan().build();
 *
 *   // Loan with custom values
 *   LLC_BI__Loan__c loan = TestDataFactory.createLoan()
 *       .withAmount(1000000)
 *       .withRate(6.5)
 *       .withStatus('Pending')
 *       .build();
 *
 *   // Loan with collateral
 *   LLC_BI__Loan__c loan = TestDataFactory.createLoanWithCollateral();
 *
 *   // Config creation
 *   Loan_Momentum_Config__c config = TestDataFactory.createConfig(
 *       TestDataFactory.getMinimalConfigJson()
 *   );
 */
@isTest
public class TestDataFactory {

    // ============================================================
    // HELPER CLASSES - Must be at outer class level (Apex limitation)
    // ============================================================

    /**
     * Helper class to track valuation specifications before collateral is inserted
     */
    private class ValuationSpec {
        public Decimal value;
        public Date effectiveDate;
        public Integer collateralIndex;

        public ValuationSpec(Decimal v, Date d, Integer idx) {
            this.value = v;
            this.effectiveDate = d;
            this.collateralIndex = idx;
        }
    }

    // ============================================================
    // LOAN BUILDER - Builder pattern for flexible loan creation
    // ============================================================

    public class LoanBuilder {
        private LLC_BI__Loan__c loan;
        private LLC_BI__Product_Package__c productPackage;
        private List<LLC_BI__Legal_Entities__c> legalEntities;
        private List<LLC_BI__Collateral__c> collaterals;
        private List<ValuationSpec> valuationSpecs;
        private Boolean createRelated;
        private Boolean createProductPackage;

        public LoanBuilder() {
            // Initialize with realistic default values
            this.loan = new LLC_BI__Loan__c(
                Name = 'Test Loan ' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 6)
            );
            this.legalEntities = new List<LLC_BI__Legal_Entities__c>();
            this.collaterals = new List<LLC_BI__Collateral__c>();
            this.valuationSpecs = new List<ValuationSpec>();
            this.createRelated = true;
            this.createProductPackage = true;
        }

        /**
         * Set custom loan name
         */
        public LoanBuilder withName(String name) {
            this.loan.Name = name;
            return this;
        }

        /**
         * Set loan amount (LLC_BI__Amount__c)
         */
        public LoanBuilder withAmount(Decimal amount) {
            this.loan.put('LLC_BI__Amount__c', amount);
            return this;
        }

        /**
         * Set interest rate (LLC_BI__InterestRate__c)
         */
        public LoanBuilder withRate(Decimal rate) {
            this.loan.put('LLC_BI__InterestRate__c', rate);
            return this;
        }

        /**
         * Set loan status (LLC_BI__Stage__c)
         */
        public LoanBuilder withStatus(String status) {
            this.loan.put('LLC_BI__Stage__c', status);
            return this;
        }

        /**
         * Add a legal entity (borrower) to the loan
         */
        public LoanBuilder withLegalEntity(String borrowerType) {
            LLC_BI__Legal_Entities__c entity = new LLC_BI__Legal_Entities__c();
            entity.put('LLC_BI__Borrower_Type__c', borrowerType);
            this.legalEntities.add(entity);
            return this;
        }

        /**
         * Add a collateral record to the loan
         * Note: LLC_BI__Collateral__c requires LLC_BI__Collateral_Type__c (lookup to Collateral Type)
         * You must provide a valid Collateral Type ID from your org
         * @param collateralTypeId - ID of an existing LLC_BI__Collateral_Type__c record
         */
        public LoanBuilder withCollateral(Id collateralTypeId) {
            LLC_BI__Collateral__c collateral = new LLC_BI__Collateral__c();
            collateral.put('LLC_BI__Collateral_Type__c', collateralTypeId);
            this.collaterals.add(collateral);
            return this;
        }

        /**
         * Add a collateral record with a custom field value
         * Use this method to set org-specific collateral fields
         * Example: withCollateralField('LLC_BI__Collateral_Type__c', collateralTypeId)
         */
        public LoanBuilder withCollateralField(String fieldName, Object value) {
            if (this.collaterals.isEmpty()) {
                // Create empty collateral record, caller must set required fields
                this.collaterals.add(new LLC_BI__Collateral__c());
            }
            LLC_BI__Collateral__c lastCollateral = this.collaterals[this.collaterals.size() - 1];
            lastCollateral.put(fieldName, value);
            return this;
        }

        /**
         * Add a valuation record to the most recently added collateral
         */
        public LoanBuilder withValuation(Decimal value, Date effectiveDate) {
            Integer collateralIndex = this.collaterals.isEmpty() ? -1 : this.collaterals.size() - 1;
            this.valuationSpecs.add(new ValuationSpec(value, effectiveDate, collateralIndex));
            return this;
        }

        /**
         * Skip creating related records (collateral, legal entities, valuations)
         */
        public LoanBuilder noRelatedRecords() {
            this.createRelated = false;
            return this;
        }

        /**
         * Skip creating a product package (useful when you want to set your own)
         */
        public LoanBuilder noProductPackage() {
            this.createProductPackage = false;
            return this;
        }

        /**
         * Use an existing product package
         */
        public LoanBuilder withProductPackage(LLC_BI__Product_Package__c pp) {
            this.productPackage = pp;
            this.createProductPackage = false;
            return this;
        }

        /**
         * Build and insert the loan with all related records
         */
        public LLC_BI__Loan__c build() {
            // Create or use existing product package
            if (this.createProductPackage && this.productPackage == null) {
                this.productPackage = new LLC_BI__Product_Package__c(
                    Name = 'Test Product Package ' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 6)
                );
                insert this.productPackage;
            }

            // Set product package lookup on loan
            if (this.productPackage != null) {
                this.loan.put('LLC_BI__Product_Package__c', this.productPackage.Id);
            }

            // Insert the loan
            insert this.loan;

            // Create related records if enabled
            if (this.createRelated) {
                // Insert legal entities
                if (!this.legalEntities.isEmpty()) {
                    for (LLC_BI__Legal_Entities__c entity : this.legalEntities) {
                        entity.put('LLC_BI__Loan__c', this.loan.Id);
                    }
                    insert this.legalEntities;
                }

                // Insert collaterals
                if (!this.collaterals.isEmpty()) {
                    insert this.collaterals;

                    // Create loan-collateral junction records if needed
                    // Note: Depending on nCino setup, may need LLC_BI__Loan_Collateral2__c junction

                    // Insert valuations for collaterals
                    if (!this.valuationSpecs.isEmpty()) {
                        List<LLC_BI__Collateral_Valuation__c> valuations = new List<LLC_BI__Collateral_Valuation__c>();
                        for (ValuationSpec spec : this.valuationSpecs) {
                            if (spec.collateralIndex >= 0 && spec.collateralIndex < this.collaterals.size()) {
                                LLC_BI__Collateral_Valuation__c val = new LLC_BI__Collateral_Valuation__c();
                                val.put('LLC_BI__Collateral__c', this.collaterals[spec.collateralIndex].Id);
                                val.put('LLC_BI__Value__c', spec.value);
                                val.put('LLC_BI__Date__c', spec.effectiveDate);
                                valuations.add(val);
                            }
                        }
                        if (!valuations.isEmpty()) {
                            insert valuations;
                        }
                    }
                }
            }

            return this.loan;
        }

        /**
         * Get the product package associated with this builder
         */
        public LLC_BI__Product_Package__c getProductPackage() {
            return this.productPackage;
        }
    }

    // ============================================================
    // STATIC FACTORY METHODS
    // ============================================================

    /**
     * Create a new LoanBuilder with default values
     */
    public static LoanBuilder createLoan() {
        return new LoanBuilder();
    }

    /**
     * Create a loan with one collateral pre-configured
     * Requires a valid Collateral Type ID from your org
     * @param collateralTypeId - ID of an existing LLC_BI__Collateral_Type__c record
     */
    public static LLC_BI__Loan__c createLoanWithCollateral(Id collateralTypeId) {
        return createLoan()
            .withCollateral(collateralTypeId)
            .build();
    }

    /**
     * Get the first available Collateral Type ID from the org
     * Returns null if no Collateral Types exist
     * Used by tests that need to create collateral records
     */
    public static Id getFirstCollateralTypeId() {
        List<LLC_BI__Collateral_Type__c> types = [
            SELECT Id FROM LLC_BI__Collateral_Type__c LIMIT 1
        ];
        return types.isEmpty() ? null : types[0].Id;
    }

    /**
     * Create multiple loans in bulk
     */
    public static List<LLC_BI__Loan__c> createLoans(Integer count) {
        List<LLC_BI__Loan__c> loans = new List<LLC_BI__Loan__c>();

        // Create a shared product package for all loans
        LLC_BI__Product_Package__c pp = new LLC_BI__Product_Package__c(
            Name = 'Bulk Test Package ' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 6)
        );
        insert pp;

        // Create loans
        for (Integer i = 0; i < count; i++) {
            LLC_BI__Loan__c loan = new LLC_BI__Loan__c(
                Name = 'Bulk Test Loan ' + (i + 1)
            );
            loan.put('LLC_BI__Product_Package__c', pp.Id);
            loans.add(loan);
        }

        insert loans;
        return loans;
    }

    // ============================================================
    // CONFIG FACTORY METHODS
    // ============================================================

    /**
     * Create and insert a Loan_Momentum_Config__c record with provided JSON
     * Note: Loan_Momentum_Config__c uses auto-numbering for Name field
     */
    public static Loan_Momentum_Config__c createConfig(String jsonContent) {
        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = jsonContent
        );
        insert config;
        return config;
    }

    /**
     * Create config with both ConfigJson__c and ConfigJson2__c
     * Note: Loan_Momentum_Config__c uses auto-numbering for Name field
     */
    public static Loan_Momentum_Config__c createConfigWithExtension(String jsonContent, String json2Content) {
        Loan_Momentum_Config__c config = new Loan_Momentum_Config__c(
            ConfigJson__c = jsonContent,
            ConfigJson2__c = json2Content
        );
        insert config;
        return config;
    }

    /**
     * Get minimal valid config JSON for testing
     * Contains minimum required structure that won't break parsing
     */
    public static String getMinimalConfigJson() {
        return '{' +
            '"productPackage": {' +
                '"objectApiName": "LLC_BI__Product_Package__c",' +
                '"fields": "Name"' +
            '},' +
            '"loan": {' +
                '"objectApiName": "LLC_BI__Loan__c",' +
                '"lookupToProductPackage": "LLC_BI__Product_Package__c",' +
                '"fields": "Name"' +
            '},' +
            '"level1": [],' +
            '"level2": []' +
        '}';
    }

    /**
     * Get comprehensive config JSON with all levels for thorough testing
     * Note: Uses standard nCino fields - adjust if your org has custom field names
     */
    public static String getFullConfigJson() {
        return '{' +
            '"productPackage": {' +
                '"objectApiName": "LLC_BI__Product_Package__c",' +
                '"fields": "Name,CreatedDate"' +
            '},' +
            '"loan": {' +
                '"objectApiName": "LLC_BI__Loan__c",' +
                '"lookupToProductPackage": "LLC_BI__Product_Package__c",' +
                '"fields": "Name,LLC_BI__Amount__c,LLC_BI__InterestRate__c,LLC_BI__Stage__c"' +
            '},' +
            '"level1": [' +
                '{' +
                    '"id": "lvl1-1",' +
                    '"label": "Borrowing Structure",' +
                    '"objectApiName": "LLC_BI__Legal_Entities__c",' +
                    '"lookupToLoan": "LLC_BI__Loan__c",' +
                    '"fields": "Name"' +
                '}' +
            '],' +
            '"level2": [' +
                '{' +
                    '"id": "lvl2-1",' +
                    '"label": "Collateral",' +
                    '"objectApiName": "LLC_BI__Collateral__c",' +
                    '"fields": "Name"' +
                '}' +
            ']' +
        '}';
    }

    /**
     * Get extension config JSON (ConfigJson2) for level3/level4 testing
     */
    public static String getExtensionConfigJson() {
        return '{' +
            '"level3": [' +
                '{' +
                    '"id": "lvl3-1",' +
                    '"label": "Covenants",' +
                    '"objectApiName": "LLC_BI__Covenant2__c",' +
                    '"fields": "Name"' +
                '}' +
            '],' +
            '"level4": [],' +
            '"childLoans": {}' +
        '}';
    }

    // ============================================================
    // CACHE FACTORY METHODS
    // ============================================================

    /**
     * Create a cache record for testing print controller
     */
    public static Loan_Momentum_Cache__c createCache(
        Id productPackageId,
        String cachePayload,
        String status
    ) {
        Loan_Momentum_Cache__c cache = new Loan_Momentum_Cache__c(
            Product_Package__c = productPackageId,
            Cache_Payload__c = cachePayload,
            Status__c = status,
            Unique_Key__c = productPackageId + '_LOAN_COMPARISON',
            Cache_Type__c = 'LOAN_COMPARISON',
            Expires_At__c = Datetime.now().addDays(1),
            Last_Built_On__c = Datetime.now()
        );
        insert cache;
        return cache;
    }

    /**
     * Get minimal cache payload JSON for testing
     */
    public static String getMinimalCachePayloadJson() {
        return '{' +
            '"proposedLoanId": null,' +
            '"existingLoanId": null,' +
            '"loanFields": [],' +
            '"level1Sections": [],' +
            '"level2Sections": [],' +
            '"level3Sections": []' +
        '}';
    }

    // ============================================================
    // PRODUCT PACKAGE FACTORY METHODS
    // ============================================================

    /**
     * Create a standalone product package
     */
    public static LLC_BI__Product_Package__c createProductPackage() {
        LLC_BI__Product_Package__c pp = new LLC_BI__Product_Package__c(
            Name = 'Test Product Package ' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 6)
        );
        insert pp;
        return pp;
    }

    /**
     * Create a product package with a specific name
     */
    public static LLC_BI__Product_Package__c createProductPackage(String name) {
        LLC_BI__Product_Package__c pp = new LLC_BI__Product_Package__c(
            Name = name
        );
        insert pp;
        return pp;
    }

    // ============================================================
    // AI OBJECT FACTORY METHODS
    // ============================================================

    /**
     * Create an AI Prompt Template with default values
     */
    public static AI_Prompt_Template__c createPromptTemplate() {
        AI_Prompt_Template__c template = new AI_Prompt_Template__c(
            Name = 'Test Template ' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 6),
            Template_Type__c = 'Risk Analysis',
            System_Prompt__c = 'You are a risk analyst.',
            User_Prompt__c = 'Analyze {totalLoans} loans: {loanData}',
            Model__c = 'gpt-3.5-turbo',
            Max_Tokens__c = 1000,
            Temperature__c = 0.3,
            Response_Format__c = 'JSON',
            Data_Detail_Level__c = 'STRUCTURED',
            Active__c = true,
            Category__c = 'Risk',
            Expected_Cost_Per_Call__c = 0.10
        );
        insert template;
        return template;
    }

    /**
     * Create an AI Prompt Template with specific template type
     */
    public static AI_Prompt_Template__c createPromptTemplate(String templateType) {
        AI_Prompt_Template__c template = new AI_Prompt_Template__c(
            Name = 'Test ' + templateType,
            Template_Type__c = templateType,
            System_Prompt__c = 'You are an AI assistant.',
            User_Prompt__c = 'Analyze: {loanData}',
            Model__c = 'gpt-4',
            Max_Tokens__c = 2000,
            Temperature__c = 0.5,
            Response_Format__c = 'Text',
            Data_Detail_Level__c = 'FULL',
            Active__c = true,
            Category__c = 'General'
        );
        insert template;
        return template;
    }

    /**
     * Create an AI Configuration record (provider settings)
     */
    public static AI_Configuration__c createAIConfiguration(String provider, String apiKey) {
        AI_Configuration__c config = new AI_Configuration__c(
            Name = 'OpenAI',
            Provider__c = provider,
            API_Key__c = apiKey
        );
        insert config;
        return config;
    }

    /**
     * Create an AI Configuration for Azure OpenAI
     */
    public static AI_Configuration__c createAzureAIConfiguration(
        String apiKey, String endpoint, String deploymentName
    ) {
        AI_Configuration__c config = new AI_Configuration__c(
            Name = 'OpenAI',
            Provider__c = 'Azure OpenAI',
            API_Key__c = apiKey,
            Azure_Endpoint__c = endpoint,
            Azure_Deployment_Name__c = deploymentName
        );
        insert config;
        return config;
    }

    /**
     * Create an AI Analysis Result record
     */
    public static AI_Analysis_Result__c createAnalysisResult(
        Id productPackageId, Id templateId, String status
    ) {
        AI_Analysis_Result__c result = new AI_Analysis_Result__c(
            Product_Package__c = productPackageId,
            Prompt_Template__c = templateId,
            Analysis_Date__c = System.now(),
            User__c = UserInfo.getUserId(),
            Status__c = status,
            Tokens_Used__c = 500,
            Cost__c = 0.05,
            Result_JSON__c = '{"analysis": "test result"}'
        );
        insert result;
        return result;
    }

    /**
     * Create a chat usage AI Analysis Result record
     */
    public static AI_Analysis_Result__c createChatUsageResult(Id productPackageId) {
        AI_Analysis_Result__c result = new AI_Analysis_Result__c(
            Product_Package__c = productPackageId,
            Analysis_Date__c = System.now(),
            User__c = UserInfo.getUserId(),
            Status__c = 'Completed',
            Tokens_Used__c = 300,
            Cost__c = 0.03,
            Is_Chat__c = true,
            Result_JSON__c = '{"type":"chat","userMessage":"test"}'
        );
        insert result;
        return result;
    }
}
