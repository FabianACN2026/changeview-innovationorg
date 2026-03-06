/**
 * Runtime controller for Loan Momentum LWC.
 *
 * SECURITY NOTE - Dynamic SOQL:
 * This controller uses Database.query() extensively with field and object API names
 * sourced from admin-controlled JSON configuration (Loan_Momentum_Config__c).
 * These values are NOT derived from end-user input and therefore do not require
 * String.escapeSingleQuotes(). The 'with sharing' declaration ensures row-level
 * security is enforced on all queries.
 */
public with sharing class LoanMomentumRuntimeController {

    // ===============================
    // DTOs exposed to LWC
    // ===============================

    public class FieldValueDto {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String displayLabel; // NEW
        @AuraEnabled public String value;
        @AuraEnabled public String helpText; // NEW
        @AuraEnabled public Boolean isChanged; // For baseline comparison highlighting
    }

    public class ChildRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isChanged;
        @AuraEnabled public List<FieldValueDto> fields;
    }

   public class Level1SectionDto {
    @AuraEnabled public String id;
    @AuraEnabled public String label;
    @AuraEnabled public String objectApiName;

    // NEW: section-level instructional text from config.level1[i].instructionalText
    // or config.level2[i].instructionalText
    @AuraEnabled public String instructionalText;

    @AuraEnabled public List<ChildRecordDto> existingRecords;
    @AuraEnabled public List<ChildRecordDto> proposedRecords;
    @AuraEnabled public Boolean hasDifferences;
    @AuraEnabled public Boolean isVisible;  // Conditional visibility from sectionVisibility rules
}

    public class LoanFieldDto {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String displayLabel; // NEW
        @AuraEnabled public String existingValue;
        @AuraEnabled public String proposedValue;
        @AuraEnabled public Boolean isDifferent;
        @AuraEnabled public String helpText; // NEW
    }

    public class LoanPairDto {
        @AuraEnabled public Id proposedLoanId;
        @AuraEnabled public Id existingLoanId;

        @AuraEnabled public String existingCreatedDateLabel;
        @AuraEnabled public String proposedCreatedDateLabel;

        @AuraEnabled public List<LoanFieldDto> fields;
        @AuraEnabled public Boolean hasDifferences;

        // NEW: Loan-level sections (grouped loan fields with Proposed/Existing comparison)
        @AuraEnabled public List<LoanSectionDto> loanSections;

        // includes both level1 + level2 sections
        @AuraEnabled public List<Level1SectionDto> level1Sections;

        // Level 3 sections (parent + nested children) - SEPARATE from level1Sections
        @AuraEnabled public List<Level3SectionDto> level3Sections;

        // Level 4 sections (Collateral: Pledge → Collateral → Groups/Owners/Valuations)
        @AuraEnabled public List<Level4SectionDto> level4Sections;

        // Loan-level instructional text (from config.loan.instructionalText)
        @AuraEnabled public String loanInstructionalText;
        
        // Conditional visibility for entire loan card (from config.loan.sectionVisibility)
        @AuraEnabled public Boolean isVisible;

        // NEW: Child loans (Limits/Sub-Limits) nested under this main loan
        @AuraEnabled public List<ChildLoansSectionDto> childLoansSections;
    }

    // ===============================
    // CHILD LOANS DTO (Limits/Sub-Limits)
    // ===============================

    public class ChildLoansSectionDto {
        @AuraEnabled public String id;
        @AuraEnabled public String label;
        @AuraEnabled public String childType;          // 'limit' or 'sublimit'
        @AuraEnabled public String instructionalText;
        @AuraEnabled public List<ChildLoanPairDto> childLoanPairs;
        @AuraEnabled public Boolean hasDifferences;
        @AuraEnabled public Boolean isVisible;
    }

    public class ChildLoanPairDto {
        @AuraEnabled public Id proposedLoanId;
        @AuraEnabled public Id existingLoanId;
        @AuraEnabled public String existingCreatedDateLabel;
        @AuraEnabled public String proposedCreatedDateLabel;
        @AuraEnabled public List<LoanFieldDto> fields;
        @AuraEnabled public Boolean hasDifferences;
        @AuraEnabled public Boolean isVisible;

        // Level 1 sections for child loan (e.g., Borrowing Structure)
        @AuraEnabled public List<Level1SectionDto> level1Sections;

        // Nested child loans (e.g., Sub-Limits nested under a Limit)
        @AuraEnabled public List<ChildLoanPairDto> nestedChildLoans;
    }

    // ===============================
    // PRODUCT PACKAGE DTO
    // ===============================

    public class ProductPackageFieldDto {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String displayLabel;
        @AuraEnabled public String value;
        @AuraEnabled public String helpText;
    }

    public class ProductPackageDto {
        @AuraEnabled public Id productPackageId;
        @AuraEnabled public String name;
        @AuraEnabled public List<ProductPackageFieldDto> fields;
        @AuraEnabled public String instructionalText;
        @AuraEnabled public List<ProductPackageSectionDto> sections;
        
        // Conditional visibility for entire PP card (from config.productPackage.sectionVisibility)
        @AuraEnabled public Boolean isVisible;
    }
    // ===============================
    // PRODUCT PACKAGE SECTION DTOs
    // ===============================

    // For sectionType = 'related' - child records from related object (no comparison)
    public class ProductPackageRelatedRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public List<ProductPackageFieldDto> fields;
    }

    public class ProductPackageSectionDto {
        @AuraEnabled public String id;
        @AuraEnabled public String label;
        @AuraEnabled public String sectionType;           // 'fields' or 'related'
        @AuraEnabled public String instructionalText;
        @AuraEnabled public Integer displayIndex;

        // For sectionType = 'fields' - reuses ProductPackageFieldDto
        @AuraEnabled public List<ProductPackageFieldDto> fields;

        // For sectionType = 'related' - child object records
        @AuraEnabled public String childObjectApiName;
        @AuraEnabled public List<ProductPackageRelatedRecordDto> relatedRecords;
        
        @AuraEnabled public Boolean isVisible;            // Conditional visibility from sectionVisibility rules
    }

    // ===============================
    // LOAN SECTION DTO
    // ===============================

    public class LoanSectionDto {
        @AuraEnabled public String id;
        @AuraEnabled public String label;
        @AuraEnabled public String instructionalText;
        @AuraEnabled public Integer displayIndex;
        @AuraEnabled public List<LoanFieldDto> fields;    // Proposed vs Existing comparison
        @AuraEnabled public Boolean hasDifferences;       // for "Changes Only" filtering
        @AuraEnabled public Boolean isVisible;            // Conditional visibility from sectionVisibility rules
    }

    // ===============================
    // COMBINED RESPONSE DTO (Product Package + Loan Pairs)
    // ===============================

    public class LoanMomentumResponseDto {
        @AuraEnabled public ProductPackageDto productPackage;
        @AuraEnabled public List<LoanPairDto> loanPairs;
    }

    // ===============================
    // LEVEL 3 DTOs (Parent + Nested Children)
    // ===============================

    public class NestedChildRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isChanged;
        @AuraEnabled public List<FieldValueDto> fields;
    }

    public class ParentRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isChanged;
        @AuraEnabled public List<FieldValueDto> fields;
        @AuraEnabled public List<NestedChildRecordDto> nestedChildren;
    }

    public class Level3SectionDto {
        @AuraEnabled public String id;
        @AuraEnabled public String label;
        @AuraEnabled public String objectApiName;
        @AuraEnabled public String instructionalText;
        @AuraEnabled public String nestedChildrenLabel;

        @AuraEnabled public List<ParentRecordDto> existingRecords;
        @AuraEnabled public List<ParentRecordDto> proposedRecords;
        @AuraEnabled public Boolean hasDifferences;
        @AuraEnabled public Boolean isVisible;            // Conditional visibility from sectionVisibility rules
    }

    // ===============================
    // LEVEL 4 DTOs (Collateral: Pledge → Collateral → Groups/Owners/Valuations)
    // ===============================

    // Represents a single field value with optional baseline for change detection
    public class Level4FieldValueDto {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String displayLabel;
        @AuraEnabled public String value;
        @AuraEnabled public String baselineValue;    // Value at time of renewal (for change detection)
        @AuraEnabled public Boolean isChanged;       // true if value != baselineValue
        @AuraEnabled public String helpText;
    }

    // Generic record DTO for Level 4 nested children (Owners, Groups, Valuations, Assets)
    public class Level4ChildRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public String recordType;       // 'owner', 'group', 'valuation', 'asset'
        @AuraEnabled public Boolean isChanged;
        @AuraEnabled public List<Level4FieldValueDto> fields;
        @AuraEnabled public List<Level4ChildRecordDto> children;  // For nested hierarchy (e.g., assets under groups)
        @AuraEnabled public String childrenLabel;                  // Label for nested children section
    }

    // Collateral record (Security Right) with all nested children
    public class Level4CollateralRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isChanged;
        @AuraEnabled public List<Level4FieldValueDto> fields;

        // Child sections under collateral
        @AuraEnabled public List<Level4ChildRecordDto> owners;           // LLC_BI__Account_Collateral__c
        @AuraEnabled public List<Level4ChildRecordDto> groups;           // LLC_BI__Collateral_Group__c (with nested assets)
        @AuraEnabled public List<Level4ChildRecordDto> valuations;       // LLC_BI__Collateral_Valuation__c

        // Labels for child sections (from config)
        @AuraEnabled public String ownersLabel;
        @AuraEnabled public String groupsLabel;
        @AuraEnabled public String valuationsLabel;
    }

    // Pledge record (junction between Loan and Collateral)
    public class Level4PledgeRecordDto {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isChanged;
        @AuraEnabled public List<Level4FieldValueDto> fields;
        @AuraEnabled public Level4CollateralRecordDto collateral;   // The linked collateral record
    }

    // Top-level section DTO for Level 4 Collateral
    public class Level4SectionDto {
        @AuraEnabled public String id;
        @AuraEnabled public String label;
        @AuraEnabled public String instructionalText;

        @AuraEnabled public List<Level4PledgeRecordDto> existingRecords;
        @AuraEnabled public List<Level4PledgeRecordDto> proposedRecords;
        @AuraEnabled public Boolean hasDifferences;
        @AuraEnabled public Boolean isVisible;
    }

    // ===============================
    // Config classes (JSON → Apex)
    // ===============================

    public class ProductPackageConfig {
        public String objectApiName;
        public String fields;
        public String instructionalText;
        public String filterExpression;

        // optional; not yet used in runtime, but kept for future
        public Map<String, FieldOverrideConfig> fieldOverrides;
        
        // Conditional visibility for root PP card
        public ConditionalRulesConfig sectionVisibility;
    }

    public class LoanConfig {
        public String objectApiName;
        public String lookupToProductPackage;
        public String fields;
        public String instructionalText;
        public String filterExpression;

        // NEW: field overrides for loan fields
        public Map<String, FieldOverrideConfig> fieldOverrides;
        
        // Conditional visibility for root Loan card
        public ConditionalRulesConfig sectionVisibility;
    }

    public class Level1Config {
        public String id;
        public String label;
        public String objectApiName;
        public String lookupToLoan;
        public String fields;
        public String comparisonKeyField; // optional – key on child
        public String instructionalText;
        public String filterExpression;

        // NEW: overrides for child fields in this section
        public Map<String, FieldOverrideConfig> fieldOverrides;
        
        // Conditional visibility/filtering
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
        public ConditionalRulesConfig recordFilter;       // Filters which child records are shown
    }

    // Level 2 config (junction + target)
    public class Level2Config {
        public String id;
        public String label;
        public String junctionObjectApiName;
        public String junctionLookupToLoan;
        public String junctionLookupToTarget;
        public String junctionFields;
        public String targetObjectApiName;
        public String targetFields;
        public String comparisonKeyField; // key on target object
        public String instructionalText;
        public String filterExpression;

        // NEW: overrides for junction / target fields
        public Map<String, FieldOverrideConfig> junctionFieldOverrides;
        public Map<String, FieldOverrideConfig> targetFieldOverrides;
        
        // Conditional visibility/filtering
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
        public ConditionalRulesConfig recordFilter;       // Filters which child records are shown

        // Baseline capture for change detection on shared target records
        public Boolean enableBaselineCapture;
    }

    // NEW: small override config
    public class FieldOverrideConfig {
        public String label;
        public String helpText;
    }

    // ===============================
    // CONDITIONAL RULES CONFIG (placeholder - not evaluated yet)
    // ===============================

    public class ConditionConfig {
        public Integer id;
        public String fieldPath;
        public String fieldLabel;
        public String operator;
        public String value;
        public String dataType;
    }

    public class ConditionalRulesConfig {
        public List<ConditionConfig> conditions;
        public String logicType;        // 'ALL' | 'ANY' | 'CUSTOM'
        public String logicExpression;  // only if logicType = 'CUSTOM'
    }

    // ===============================
    // PRODUCT PACKAGE SECTION CONFIG (JSON → Apex)
    // ===============================

    public class ProductPackageSectionConfig {
        public String id;
        public String label;
        public String sectionType;              // 'fields' or 'related'
        public String fields;                   // CSV of field API names
        public String instructionalText;
        public String childObjectApiName;       // only for sectionType = 'related'
        public String lookupToProductPackage;   // only for sectionType = 'related'
        public Integer displayIndex;
        public Map<String, FieldOverrideConfig> fieldOverrides;
        
        // Conditional visibility/filtering
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
        public ConditionalRulesConfig recordFilter;       // For 'related' type: filters which records are shown

        // Deduplication for 'related' type: field path to deduplicate by (e.g., 'LLC_BI__Account__c' or 'LLC_BI__Account__r.Id')
        public String deduplicateByField;
    }

    // ===============================
    // LOAN SECTION CONFIG (JSON → Apex)
    // ===============================

    public class LoanSectionConfig {
        public String id;
        public String label;
        public String fields;                   // CSV of field API names
        public String instructionalText;
        public Integer displayIndex;
        public Map<String, FieldOverrideConfig> fieldOverrides;
        
        // Conditional visibility
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
    }

    public class RootConfig {
        public ProductPackageConfig productPackage;
        public List<ProductPackageSectionConfig> productPackageSections;  // NEW
        public LoanConfig loan;
        public List<LoanSectionConfig> loanSections;                      // NEW
        public List<Level1Config> level1;
        public List<Level2Config> level2;
        public List<Level3Config> level3;
        public List<Level4Config> level4;                                 // Collateral sections
        public List<ChildLoansConfig> childLoans;                         // NEW: Limits/Sub-Limits
    }

    // ===============================
    // CHILD LOANS CONFIG (Limits/Sub-Limits)
    // ===============================

    public class ChildLoansConfig {
        public String id;
        public String label;
        public String childType;                    // 'limit' or 'sublimit'
        public String identifierField;              // e.g., 'LLC_BI__Is_Limit__c' or 'LLC_BI__Is_Sublimit__c'
        public String parentLookupField;            // e.g., 'LLC_BI__ParentLoan__c'
        public String fields;                       // CSV of field API names
        public String instructionalText;
        public Map<String, FieldOverrideConfig> fieldOverrides;

        // Conditional visibility/filtering
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
        public ConditionalRulesConfig recordFilter;       // Filters which child loans are shown

        // Level 1 sections for child loans (e.g., Borrowing Structure)
        public List<Level1Config> level1;
    }

    // Level 3 config (parent + nested children)
    public class Level3Config {
        public String id;
        public String label;

        // Parent object config
        public String parentObjectApiName;
        public String parentLookupToLoan;
        public String parentFields;
        public String comparisonKeyField; // key on parent object

        // Nested child object config
        public String nestedChildObjectApiName;
        public String nestedChildLookupToParent;
        public String nestedChildFields;
        public String nestedComparisonKeyField; // key on nested child

        public String nestedChildrenLabel; // UI label for nested section
        public String instructionalText;
        public String filterExpression;

        // Field overrides
        public Map<String, FieldOverrideConfig> parentFieldOverrides;
        public Map<String, FieldOverrideConfig> nestedChildFieldOverrides;

        // Conditional visibility/filtering
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
        public ConditionalRulesConfig recordFilter;       // Filters which parent records are shown
    }

    // ===============================
    // LEVEL 4 CONFIG (Collateral: Pledge → Collateral → Groups/Owners/Valuations)
    // ===============================

    // Sub-config for nested children under Collateral (Owners, Groups, Valuations)
    public class Level4ChildConfig {
        public String id;
        public String label;                          // UI label for this child section
        public String objectApiName;                  // e.g., LLC_BI__Account_Collateral__c
        public String lookupToCollateral;             // e.g., LLC_BI__Collateral__c
        public String fields;                         // CSV of field API names
        public String comparisonKeyField;             // Key for pairing records between existing/proposed
        public Map<String, FieldOverrideConfig> fieldOverrides;

        // For nested children (e.g., Asset Junctions under Groups)
        // Asset Junction = LLC_BI__Collateral_Group__c with self-lookup to parent group
        public String nestedChildObjectApiName;       // e.g., LLC_BI__Collateral_Group__c (the asset junction object)
        public String nestedChildLookupField;         // e.g., LLC_BI__Collateral_Group__c (lookup TO parent group)
        public String nestedChildFields;              // CSV of field API names on the junction record
        public String nestedComparisonKeyField;       // Key for pairing nested records
        public String nestedChildLabel;               // UI label for nested children
        public Map<String, FieldOverrideConfig> nestedFieldOverrides;

        // For the actual Asset Collateral record linked from the Asset Junction
        // Asset Junction (LLC_BI__Collateral_Group__c) → LLC_BI__Associated_Collateral__c → Asset Collateral (LLC_BI__Collateral__c)
        public String nestedChildCollateralLookup;    // e.g., LLC_BI__Associated_Collateral__c (on the junction, pointing to asset collateral)
        public String nestedChildCollateralFields;    // CSV of field API names to query from the actual asset collateral
        public Map<String, FieldOverrideConfig> nestedChildCollateralFieldOverrides;

        // Third level (e.g., Valuations under Assets)
        public String deepNestedObjectApiName;        // e.g., LLC_BI__Collateral_Valuation__c
        public String deepNestedLookupField;          // e.g., LLC_BI__Collateral__c (lookup to the asset collateral)
        public String deepNestedFields;               // CSV of field API names
        public String deepNestedComparisonKeyField;   // Key for pairing deep nested records
        public String deepNestedLabel;                // UI label
        public Map<String, FieldOverrideConfig> deepNestedFieldOverrides;

        // Conditional filtering for child records
        public ConditionalRulesConfig recordFilter;
    }

    // Main Level 4 config for Collateral sections
    public class Level4Config {
        public String id;
        public String label;
        public String instructionalText;

        // Pledge (junction) object config
        public String pledgeObjectApiName;            // LLC_BI__Loan_Collateral2__c
        public String pledgeLookupToLoan;             // LLC_BI__Loan__c
        public String pledgeLookupToCollateral;       // LLC_BI__Collateral__c
        public String pledgeFields;                   // CSV of field API names on pledge
        public String pledgeComparisonKeyField;       // Key for pairing pledges between existing/proposed
        public Map<String, FieldOverrideConfig> pledgeFieldOverrides;

        // Collateral (Security Right) object config
        public String collateralObjectApiName;        // LLC_BI__Collateral__c
        public String collateralFields;               // CSV of field API names on collateral
        public String collateralComparisonKeyField;   // Key for pairing collaterals
        public Map<String, FieldOverrideConfig> collateralFieldOverrides;

        // Child sections under Collateral
        public Level4ChildConfig owners;              // LLC_BI__Account_Collateral__c
        public Level4ChildConfig groups;              // LLC_BI__Collateral_Group__c (with nested assets)
        public Level4ChildConfig valuations;          // LLC_BI__Collateral_Valuation__c

        // Conditional visibility/filtering
        public ConditionalRulesConfig sectionVisibility;  // Controls if entire section is shown
        public ConditionalRulesConfig recordFilter;       // Filters which pledges are shown

        // Baseline field for change detection on shared collateral records
        // When true, capture field values at renewal time for comparison
        public Boolean enableBaselineCapture;
    }

    // ===============================
    // PUBLIC ENTRY
    // ===============================

    /**
     * Helper used by LoanMomentumUI ("Loans for this Product Package").
     * Uses configured loan object + lookup to Product Package.
     */
    @AuraEnabled(cacheable=true)
    public static List<LLC_BI__Loan__c> getLoansForProductPackage(Id productPackageId) {
        if (productPackageId == null) {
            return new List<LLC_BI__Loan__c>();
        }

        try {
            RootConfig cfg = loadConfig();
            if (cfg == null || cfg.loan == null) {
                return new List<LLC_BI__Loan__c>();
            }

            if (String.isBlank(cfg.loan.objectApiName) || String.isBlank(cfg.loan.lookupToProductPackage)) {
                return new List<LLC_BI__Loan__c>();
            }

            String fieldList = 'Id,Name,CreatedDate';
            if (String.isNotBlank(cfg.loan.fields)) {
                fieldList += ',' + cfg.loan.fields;
            }

            String soql =
                'SELECT ' + fieldList +
                '  FROM ' + cfg.loan.objectApiName +
                ' WHERE ' + cfg.loan.lookupToProductPackage + ' = :productPackageId' +
                ' ORDER BY CreatedDate DESC' +
                ' LIMIT 50';

            List<SObject> sobs = Database.query(soql);

            List<LLC_BI__Loan__c> loans = new List<LLC_BI__Loan__c>();
            for (SObject sob : sobs) {
                loans.add((LLC_BI__Loan__c)sob);
            }
            return loans;
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in getLoansForProductPackage: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<LoanPairDto> getLoanPairsForProductPackage(Id productPackageId) {
        if (productPackageId == null) {
            return new List<LoanPairDto>();
        }

        // =======================================
        // CACHE-ONLY MODE: Load from per-loan cache
        // No synchronous fallback - prevents CPU limit exceeded for large portfolios (40+ loans)
        // If cache is empty, UI shows "Update Loan Sync" button to trigger async build
        // =======================================
        try {
            List<Loan_Momentum_Cache__c> rows =
                LoanMomentumCacheService.loadLoanComparisonsForProductPackage(
                    productPackageId,
                    System.now()
                );

            if (rows != null && !rows.isEmpty()) {
                List<LoanPairDto> fromCache = new List<LoanPairDto>();

                for (Loan_Momentum_Cache__c row : rows) {
                    if (row == null || String.isBlank(row.Cache_Payload__c)) {
                        continue;
                    }

                    try {
                        List<LoanPairDto> partial =
                            (List<LoanPairDto>)JSON.deserialize(row.Cache_Payload__c, List<LoanPairDto>.class);
                        if (partial != null && !partial.isEmpty()) {
                            fromCache.addAll(partial);
                        }
                    } catch (Exception deserializeEx) {
                        // Skip rows that can't deserialize (e.g., PP metadata row)
                        System.debug('LoanMomentumRuntimeController: Skip cache row ' +
                            row.Unique_Key__c + ' - deserialize error: ' + deserializeEx.getMessage());
                    }
                }

                if (!fromCache.isEmpty()) {
                    // OPTIMIZATION: Bulk load all child loans in a single query (fixes N+1 problem)
                    Set<Id> loanIds = new Set<Id>();
                    for (LoanPairDto pair : fromCache) {
                        if (pair != null && pair.proposedLoanId != null) {
                            loanIds.add(pair.proposedLoanId);
                        }
                    }

                    if (!loanIds.isEmpty()) {
                        Map<Id, String> childLoansMap = LoanMomentumCacheService.bulkLoadChildLoansForLoans(
                            loanIds,
                            System.now()
                        );

                        // Merge child loans back into pairs
                        for (LoanPairDto pair : fromCache) {
                            if (pair != null && pair.proposedLoanId != null && childLoansMap.containsKey(pair.proposedLoanId)) {
                                String childLoansJson = childLoansMap.get(pair.proposedLoanId);
                                if (String.isNotBlank(childLoansJson)) {
                                    try {
                                        pair.childLoansSections = (List<ChildLoansSectionDto>)JSON.deserialize(
                                            childLoansJson,
                                            List<ChildLoansSectionDto>.class
                                        );

                                        // NEW: Restructure hierarchy - nest sub-limits under their parent limits
                                        pair.childLoansSections = restructureChildLoansHierarchy(pair.childLoansSections);

                                        System.debug('Loaded and restructured child loans for loan ' + pair.proposedLoanId);
                                    } catch (Exception childEx) {
                                        System.debug('Error deserializing child loans: ' + childEx.getMessage());
                                    }
                                }
                            }
                        }
                    }

                    return fromCache;
                }
            }
        } catch (System.QueryException e) {
            System.debug(LoggingLevel.ERROR, 'LoanMomentumRuntimeController: FLS error - ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            // Log but don't break UI
            System.debug(LoggingLevel.ERROR, 'LoanMomentumRuntimeController: Cache load error - ' + e.getMessage());
        }

        // =======================================
        // NO FALLBACK: Return empty list if cache not ready
        // The synchronous computeLoanPairsInternal() was causing CPU limit exceeded
        // for portfolios with 30+ loans due to O(N×M) query complexity
        // User must click "Update Loan Sync" to build cache asynchronously
        // =======================================
        return new List<LoanPairDto>();
    }

    // ===============================
    // NEW: COMBINED RESPONSE WITH PRODUCT PACKAGE
    // ===============================

    @AuraEnabled(cacheable=true)
    public static LoanMomentumResponseDto getLoanMomentumData(Id productPackageId) {
        LoanMomentumResponseDto response = new LoanMomentumResponseDto();
        response.loanPairs = new List<LoanPairDto>();

        if (productPackageId == null) {
            return response;
        }

        try {
            RootConfig cfg = loadConfig();
            if (cfg == null) {
                return response;
            }

            // =======================================
            // 1) Query Product Package
            // =======================================
            response.productPackage = buildProductPackageDto(cfg, productPackageId);

            // =======================================
            // 2) Get Loan Pairs (reuse existing logic)
            // =======================================
            response.loanPairs = getLoanPairsForProductPackage(productPackageId);
        } catch (AuraHandledException e) {
            throw e;
        } catch (System.QueryException e) {
            System.debug(LoggingLevel.ERROR, 'Error in getLoanMomentumData: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in getLoanMomentumData: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }

        return response;
    }

    // ===============================
    // BUILD PRODUCT PACKAGE DTO (UPDATED - Step 3)
    // ===============================

    /**
     * Public wrapper for cache job to build PP DTO with all fields, sections, related records
     * This is called by LoanMomentumPrecomputeJob to store PP data in cache for AI analysis
     */
    public static ProductPackageDto buildProductPackageDtoForCache(RootConfig cfg, Id productPackageId) {
        return buildProductPackageDto(cfg, productPackageId);
    }

    private static ProductPackageDto buildProductPackageDto(RootConfig cfg, Id productPackageId) {
        ProductPackageDto dto = new ProductPackageDto();
        dto.productPackageId = productPackageId;
        dto.fields = new List<ProductPackageFieldDto>();
        dto.sections = new List<ProductPackageSectionDto>();
        dto.isVisible = true; // Default to visible

        if (cfg.productPackage == null || String.isBlank(cfg.productPackage.objectApiName)) {
            return dto;
        }

        String ppObjectApiName = cfg.productPackage.objectApiName;

        // ---------------------------
        // Collect ALL PP fields to query (root + sections of type 'fields')
        // ---------------------------
        List<String> rootFieldList = splitCsv(cfg.productPackage.fields);
        Set<String> allPpFieldsToQuery = new Set<String>{ 'Id', 'Name' };

        for (String f : rootFieldList) {
            if (String.isNotBlank(f)) {
                allPpFieldsToQuery.add(f.trim());
            }
        }

        // Add fields from PP sections of type 'fields'
        if (cfg.productPackageSections != null) {
            for (ProductPackageSectionConfig sec : cfg.productPackageSections) {
                if (sec != null && sec.sectionType == 'fields' && String.isNotBlank(sec.fields)) {
                    for (String f : splitCsv(sec.fields)) {
                        if (String.isNotBlank(f)) {
                            allPpFieldsToQuery.add(f.trim());
                        }
                    }
                }
            }
        }

        // ---------------------------
        // CRITICAL: Add fields from sectionVisibility conditions (evaluated against PP)
        // ---------------------------
        // PP root sectionVisibility
        if (cfg.productPackage != null) {
            allPpFieldsToQuery.addAll(extractConditionFields(cfg.productPackage.sectionVisibility));
        }
        // PP section sectionVisibility
        if (cfg.productPackageSections != null) {
            for (ProductPackageSectionConfig sec : cfg.productPackageSections) {
                if (sec != null) {
                    allPpFieldsToQuery.addAll(extractConditionFields(sec.sectionVisibility));
                }
            }
        }

        // ---------------------------
        // Query Product Package
        // ---------------------------
        String soql =
            'SELECT ' + String.join(new List<String>(allPpFieldsToQuery), ',') +
            ' FROM ' + ppObjectApiName +
            ' WHERE Id = :productPackageId' +
            ' LIMIT 1';

        List<SObject> results = Database.query(soql);
        if (results.isEmpty()) {
            return dto;
        }

        SObject pp = results[0];
        dto.name = stringValue(pp.get('Name'));
        dto.instructionalText = cfg.productPackage.instructionalText;
        
        // ---------------------------
        // Evaluate ROOT PP visibility
        // ---------------------------
        dto.isVisible = evaluateConditionalRules(cfg.productPackage.sectionVisibility, pp);

        // ---------------------------
        // Build root-level field DTOs
        // ---------------------------
        Map<String, FieldOverrideConfig> rootOverrides = cfg.productPackage.fieldOverrides;

        for (String f : rootFieldList) {
            if (String.isBlank(f)) continue;
            String apiName = f.trim();

            ProductPackageFieldDto fieldDto = new ProductPackageFieldDto();
            fieldDto.apiName = apiName;
            fieldDto.value = getFieldValueFromPath(pp, apiName);

            FieldOverrideConfig fo = (rootOverrides != null && rootOverrides.containsKey(apiName))
                ? rootOverrides.get(apiName)
                : null;

            if (fo != null && !String.isBlank(fo.label)) {
                fieldDto.label = fo.label;
            } else {
                fieldDto.label = getFieldLabel(ppObjectApiName, apiName);
            }

            fieldDto.displayLabel = fieldDto.label;
            fieldDto.helpText = (fo != null) ? fo.helpText : null;

            dto.fields.add(fieldDto);
        }

        // ---------------------------
        // Build PP Sections
        // ---------------------------
        if (cfg.productPackageSections != null) {
            for (ProductPackageSectionConfig secCfg : cfg.productPackageSections) {
                if (secCfg == null) continue;

                ProductPackageSectionDto secDto = new ProductPackageSectionDto();
                secDto.id = secCfg.id;
                secDto.label = secCfg.label;
                secDto.sectionType = secCfg.sectionType;
                secDto.instructionalText = secCfg.instructionalText;
                secDto.displayIndex = secCfg.displayIndex;
                secDto.fields = new List<ProductPackageFieldDto>();
                secDto.relatedRecords = new List<ProductPackageRelatedRecordDto>();
                
                // Evaluate sectionVisibility against Product Package record
                secDto.isVisible = evaluateConditionalRules(secCfg.sectionVisibility, pp);

                if (secCfg.sectionType == 'fields') {
                    // ---------------------------
                    // Section type: 'fields' - PP fields grouped into a section
                    // ---------------------------
                    List<String> secFieldList = splitCsv(secCfg.fields);
                    Map<String, FieldOverrideConfig> secOverrides = secCfg.fieldOverrides;

                    for (String f : secFieldList) {
                        if (String.isBlank(f)) continue;
                        String apiName = f.trim();

                        ProductPackageFieldDto fieldDto = new ProductPackageFieldDto();
                        fieldDto.apiName = apiName;
                        fieldDto.value = getFieldValueFromPath(pp, apiName);

                        FieldOverrideConfig fo = (secOverrides != null && secOverrides.containsKey(apiName))
                            ? secOverrides.get(apiName)
                            : null;

                        if (fo != null && !String.isBlank(fo.label)) {
                            fieldDto.label = fo.label;
                        } else {
                            fieldDto.label = getFieldLabel(ppObjectApiName, apiName);
                        }

                        fieldDto.displayLabel = fieldDto.label;
                        fieldDto.helpText = (fo != null) ? fo.helpText : null;

                        secDto.fields.add(fieldDto);
                    }

                } else if (secCfg.sectionType == 'related') {
                    // ---------------------------
                    // Section type: 'related' - child records from related object
                    // ---------------------------
                    secDto.childObjectApiName = secCfg.childObjectApiName;

                    if (String.isNotBlank(secCfg.childObjectApiName) &&
                        String.isNotBlank(secCfg.lookupToProductPackage)) {

                        List<String> relFieldList = splitCsv(secCfg.fields);
                        Set<String> relFieldSet = new Set<String>{ 'Id' };
                        for (String f : relFieldList) {
                            if (String.isNotBlank(f)) {
                                relFieldSet.add(f.trim());
                            }
                        }

                        // Add fields needed for recordFilter evaluation
                        relFieldSet.addAll(extractConditionFields(secCfg.recordFilter));

                        // Add deduplication field if configured
                        if (String.isNotBlank(secCfg.deduplicateByField)) {
                            relFieldSet.add(secCfg.deduplicateByField.trim());
                        }

                        // Query related child records
                        String relSoql =
                            'SELECT ' + String.join(new List<String>(relFieldSet), ',') +
                            ' FROM ' + secCfg.childObjectApiName +
                            ' WHERE ' + secCfg.lookupToProductPackage + ' = :productPackageId';

                        List<SObject> relRecords = Database.query(relSoql);
                        Map<String, FieldOverrideConfig> relOverrides = secCfg.fieldOverrides;

                        // Track seen values for deduplication
                        Set<String> seenDedupeValues = new Set<String>();

                        for (SObject relRec : relRecords) {
                            // Apply recordFilter if configured
                            if (!evaluateConditionalRules(secCfg.recordFilter, relRec)) {
                                continue;
                            }

                            // Apply deduplication if configured
                            if (String.isNotBlank(secCfg.deduplicateByField)) {
                                String dedupeValue = getFieldValueFromPath(relRec, secCfg.deduplicateByField.trim());
                                if (dedupeValue != null && seenDedupeValues.contains(dedupeValue)) {
                                    continue; // Skip duplicate
                                }
                                if (dedupeValue != null) {
                                    seenDedupeValues.add(dedupeValue);
                                }
                            }

                            ProductPackageRelatedRecordDto recDto = new ProductPackageRelatedRecordDto();
                            recDto.id = stringValue(relRec.get('Id'));
                            recDto.fields = new List<ProductPackageFieldDto>();

                            for (String f : relFieldList) {
                                if (String.isBlank(f)) continue;
                                String apiName = f.trim();

                                ProductPackageFieldDto fieldDto = new ProductPackageFieldDto();
                                fieldDto.apiName = apiName;
                                fieldDto.value = getFieldValueFromPath(relRec, apiName);

                                FieldOverrideConfig fo = (relOverrides != null && relOverrides.containsKey(apiName))
                                    ? relOverrides.get(apiName)
                                    : null;

                                if (fo != null && !String.isBlank(fo.label)) {
                                    fieldDto.label = fo.label;
                                } else {
                                    fieldDto.label = getFieldLabel(secCfg.childObjectApiName, apiName);
                                }

                                fieldDto.displayLabel = fieldDto.label;
                                fieldDto.helpText = (fo != null) ? fo.helpText : null;

                                recDto.fields.add(fieldDto);
                            }

                            secDto.relatedRecords.add(recDto);
                        }
                    }
                }

                dto.sections.add(secDto);
            }
        }

        return dto;
    }

    // ===============================
    // INTERNAL: ORIGINAL COMPARISON LOGIC (UPDATED - Step 3)
    // ===============================

    public static List<LoanPairDto> computeLoanPairsInternal(RootConfig cfg, Id productPackageId) {
        // ---------------------------
        // Build list of loan fields to query (root + all loan sections)
        // ---------------------------
        List<String> loanFieldList = splitCsv(cfg.loan.fields);
        Set<String> loanFieldSet = new Set<String>{ 'Id', 'CreatedDate' };
        for (String f : loanFieldList) {
            if (String.isNotBlank(f)) {
                loanFieldSet.add(f.trim());
            }
        }

        // Also collect fields from Loan Sections
        if (cfg.loanSections != null) {
            for (LoanSectionConfig secCfg : cfg.loanSections) {
                if (secCfg != null && String.isNotBlank(secCfg.fields)) {
                    for (String f : splitCsv(secCfg.fields)) {
                        if (String.isNotBlank(f)) {
                            loanFieldSet.add(f.trim());
                        }
                    }
                }
            }
        }

        // ---------------------------
        // CRITICAL: Add fields from sectionVisibility conditions (evaluated against Loan)
        // ---------------------------
        // Loan-level sectionVisibility
        if (cfg.loan != null) {
            loanFieldSet.addAll(extractConditionFields(cfg.loan.sectionVisibility));
        }
        // LoanSection sectionVisibility
        if (cfg.loanSections != null) {
            for (LoanSectionConfig secCfg : cfg.loanSections) {
                if (secCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(secCfg.sectionVisibility));
                }
            }
        }
        // Level1 sectionVisibility (evaluated against Loan)
        if (cfg.level1 != null) {
            for (Level1Config lvlCfg : cfg.level1) {
                if (lvlCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(lvlCfg.sectionVisibility));
                }
            }
        }
        // Level2 sectionVisibility (evaluated against Loan)
        if (cfg.level2 != null) {
            for (Level2Config lvlCfg : cfg.level2) {
                if (lvlCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(lvlCfg.sectionVisibility));
                }
            }
        }
        // Level3 sectionVisibility (evaluated against Loan)
        if (cfg.level3 != null) {
            for (Level3Config lvlCfg : cfg.level3) {
                if (lvlCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(lvlCfg.sectionVisibility));
                }
            }
        }

        // ChildLoans config fields + visibility + identifier field
        if (cfg.childLoans != null) {
            for (ChildLoansConfig clCfg : cfg.childLoans) {
                if (clCfg != null) {
                    // Add child loan fields (they query the same Loan object)
                    if (String.isNotBlank(clCfg.fields)) {
                        for (String f : splitCsv(clCfg.fields)) {
                            if (String.isNotBlank(f)) {
                                loanFieldSet.add(f.trim());
                            }
                        }
                    }
                    // Add identifier field (e.g., LLC_BI__Is_Limit__c)
                    if (String.isNotBlank(clCfg.identifierField)) {
                        loanFieldSet.add(clCfg.identifierField.trim());
                    }
                    // Add parent lookup field (e.g., LLC_BI__ParentLoan__c)
                    if (String.isNotBlank(clCfg.parentLookupField)) {
                        loanFieldSet.add(clCfg.parentLookupField.trim());
                    }
                    // Add sectionVisibility condition fields
                    loanFieldSet.addAll(extractConditionFields(clCfg.sectionVisibility));
                    loanFieldSet.addAll(extractConditionFields(clCfg.recordFilter));
                    // Add Level1 fields for child loans
                    if (clCfg.level1 != null) {
                        for (Level1Config lvl1Cfg : clCfg.level1) {
                            if (lvl1Cfg != null) {
                                loanFieldSet.addAll(extractConditionFields(lvl1Cfg.sectionVisibility));
                            }
                        }
                    }
                }
            }
        }

        // ---------------------------
        // Query proposed loans
        // ---------------------------
        List<Id> proposedLoanIds = new List<Id>();
        Map<Id, SObject> proposedById = new Map<Id, SObject>();

        String loanSoql =
            'SELECT ' + String.join(new List<String>(loanFieldSet), ',') +
            ' FROM ' + cfg.loan.objectApiName +
            ' WHERE ' + cfg.loan.lookupToProductPackage + ' = :productPackageId';

        for (SObject sob : Database.query(loanSoql)) {
            Id lid = (Id)sob.get('Id');
            proposedLoanIds.add(lid);
            proposedById.put(lid, sob);
        }

        if (proposedLoanIds.isEmpty()) {
            return new List<LoanPairDto>();
        }

        // ---------------------------
        // Query LoanRenewal junction
        // ---------------------------
        Map<Id, Id> proposedToExisting = new Map<Id, Id>();
        for (LLC_BI__LoanRenewal__c lr : [
            SELECT LLC_BI__RenewalLoanId__c, LLC_BI__ParentLoanId__c
            FROM LLC_BI__LoanRenewal__c
            WHERE LLC_BI__RenewalLoanId__c IN :proposedLoanIds
        ]) {
            if (lr.LLC_BI__ParentLoanId__c != null) {
                proposedToExisting.put(lr.LLC_BI__RenewalLoanId__c, lr.LLC_BI__ParentLoanId__c);
            }
        }

        Set<Id> existingLoanIds = new Set<Id>();
        for (Id pId : proposedToExisting.keySet()) {
            existingLoanIds.add(proposedToExisting.get(pId));
        }

        // ---------------------------
        // Query existing loans
        // ---------------------------
        Map<Id, SObject> existingById = new Map<Id, SObject>();
        if (!existingLoanIds.isEmpty()) {
            String existingLoanSoql =
                'SELECT ' + String.join(new List<String>(loanFieldSet), ',') +
                ' FROM ' + cfg.loan.objectApiName +
                ' WHERE Id IN :existingLoanIds';

            for (SObject sob : Database.query(existingLoanSoql)) {
                existingById.put((Id)sob.get('Id'), sob);
            }
        }

        // ---------------------------
        // Identify child loans (Limits/Sub-Limits) and map them by parent
        // IMPORTANT: Sub-Limits point to Limit (not Main Loan), so we need
        // to traverse the hierarchy to find grandchildren too
        // ---------------------------
        Set<Id> childLoanIds = new Set<Id>();
        Map<Id, List<SObject>> proposedChildLoansByParent = new Map<Id, List<SObject>>();
        Map<Id, List<SObject>> existingChildLoansByParent = new Map<Id, List<SObject>>();

        // First pass: identify all child loan types and their direct parents
        // Also build a map of child loan ID -> parent ID for hierarchy traversal
        Map<Id, Id> proposedChildToParent = new Map<Id, Id>();
        Map<Id, Id> existingChildToParent = new Map<Id, Id>();

        if (cfg.childLoans != null && !cfg.childLoans.isEmpty()) {
            for (ChildLoansConfig clCfg : cfg.childLoans) {
                if (clCfg == null || String.isBlank(clCfg.identifierField) || String.isBlank(clCfg.parentLookupField)) {
                    continue;
                }

                String identField = clCfg.identifierField.trim();
                String parentField = clCfg.parentLookupField.trim();

                // Find proposed child loans for this type
                for (Id proposedId : proposedLoanIds) {
                    SObject loan = proposedById.get(proposedId);
                    if (loan == null) continue;

                    Object identVal = loan.get(identField);
                    Boolean isChildType = isTrue(identVal);

                    if (isChildType) {
                        // ALWAYS mark as child loan to exclude from main list
                        childLoanIds.add(proposedId);

                        // Map to direct parent if parent lookup exists
                        Object parentIdObj = loan.get(parentField);
                        if (parentIdObj != null && parentIdObj instanceof Id) {
                            Id parentId = (Id)parentIdObj;
                            proposedChildToParent.put(proposedId, parentId);
                            if (!proposedChildLoansByParent.containsKey(parentId)) {
                                proposedChildLoansByParent.put(parentId, new List<SObject>());
                            }
                            proposedChildLoansByParent.get(parentId).add(loan);
                        }
                    }
                }

                // Find existing child loans for this type
                for (Id existId : existingById.keySet()) {
                    SObject loan = existingById.get(existId);
                    if (loan == null) continue;

                    Object identVal = loan.get(identField);
                    Boolean isChildType = isTrue(identVal);

                    if (isChildType) {
                        Object parentIdObj = loan.get(parentField);
                        if (parentIdObj != null && parentIdObj instanceof Id) {
                            Id parentId = (Id)parentIdObj;
                            existingChildToParent.put(existId, parentId);
                            if (!existingChildLoansByParent.containsKey(parentId)) {
                                existingChildLoansByParent.put(parentId, new List<SObject>());
                            }
                            existingChildLoansByParent.get(parentId).add(loan);
                        }
                    }
                }
            }

            // Second pass: For Sub-Limits whose parent is a Limit (not Main Loan),
            // also map them to the grandparent (Main Loan) so they appear in the correct hierarchy
            // This handles: Main Loan -> Limit -> Sub-Limit
            for (Id childId : proposedChildToParent.keySet()) {
                Id directParentId = proposedChildToParent.get(childId);

                // Check if direct parent is itself a child loan (i.e., a Limit)
                if (childLoanIds.contains(directParentId)) {
                    // This is a grandchild (Sub-Limit) - find the grandparent (Main Loan)
                    Id grandparentId = proposedChildToParent.get(directParentId);

                    if (grandparentId != null) {
                        // Also map this Sub-Limit to the Main Loan for hierarchy building
                        if (!proposedChildLoansByParent.containsKey(grandparentId)) {
                            proposedChildLoansByParent.put(grandparentId, new List<SObject>());
                        }
                        SObject loan = proposedById.get(childId);
                        if (loan != null) {
                            proposedChildLoansByParent.get(grandparentId).add(loan);
                        }
                    }
                }
            }

            // Same for existing loans
            for (Id childId : existingChildToParent.keySet()) {
                Id directParentId = existingChildToParent.get(childId);
                if (existingChildLoansByParent.containsKey(directParentId) || childLoanIds.contains(directParentId)) {
                    // Check if parent is a child loan by seeing if it has a parent mapping
                    Id grandparentId = existingChildToParent.get(directParentId);
                    if (grandparentId != null) {
                        if (!existingChildLoansByParent.containsKey(grandparentId)) {
                            existingChildLoansByParent.put(grandparentId, new List<SObject>());
                        }
                        SObject loan = existingById.get(childId);
                        if (loan != null) {
                            existingChildLoansByParent.get(grandparentId).add(loan);
                        }
                    }
                }
            }
        }

        // ---------------------------
        // Build LoanPairDto list (excluding child loans - they will be nested)
        // ---------------------------
        List<LoanPairDto> result = new List<LoanPairDto>();

        for (Id proposedId : proposedLoanIds) {
            // Skip child loans (Limits/Sub-Limits) - they are attached to parent
            if (childLoanIds.contains(proposedId)) {
                continue;
            }
            LoanPairDto pair = new LoanPairDto();
            pair.proposedLoanId = proposedId;
            pair.existingLoanId = proposedToExisting.get(proposedId);

            SObject proposedLoan = proposedById.get(proposedId);
            SObject existingLoan = pair.existingLoanId != null ? existingById.get(pair.existingLoanId) : null;

            pair.existingCreatedDateLabel =
                existingLoan != null ? formatDate((Datetime)existingLoan.get('CreatedDate')) : '';
            pair.proposedCreatedDateLabel =
                proposedLoan != null ? formatDate((Datetime)proposedLoan.get('CreatedDate')) : '';

            // Loan fields with labels + diff flags + helpText (with overrides)
            Map<String, FieldOverrideConfig> loanOverrides =
                (cfg.loan != null) ? cfg.loan.fieldOverrides : null;

            pair.fields = buildLoanFields(
                cfg.loan.objectApiName,
                loanFieldList,
                existingLoan,
                proposedLoan,
                loanOverrides
            );

            pair.hasDifferences = false;
            for (LoanFieldDto lf : pair.fields) {
                if (lf.isDifferent == true) {
                    pair.hasDifferences = true;
                    break;
                }
            }

            // Loan-level instructional text passed through for UI
            pair.loanInstructionalText = (cfg.loan != null) ? cfg.loan.instructionalText : null;
            
            // ---------------------------
            // Evaluate ROOT LOAN visibility against proposed loan
            // ---------------------------
            pair.isVisible = evaluateConditionalRules(cfg.loan.sectionVisibility, proposedLoan);

            // ---------------------------
            // Build Loan Sections (grouped loan fields with comparison) - NEW Step 3
            // ---------------------------
            pair.loanSections = buildLoanSections(
                cfg.loanSections,
                cfg.loan.objectApiName,
                existingLoan,
                proposedLoan
            );

            // Level-1 sections (direct children)
            List<Level1SectionDto> lvl1 = buildLevel1Sections(
                cfg.level1,
                pair.existingLoanId,
                pair.proposedLoanId,
                proposedLoan
            );

            // Level-2 sections (junction + target)
            List<Level1SectionDto> lvl2 = buildLevel2Sections(
                cfg.level2,
                pair.existingLoanId,
                pair.proposedLoanId,
                proposedLoan
            );

            pair.level1Sections = new List<Level1SectionDto>();
            if (lvl1 != null) pair.level1Sections.addAll(lvl1);
            if (lvl2 != null) pair.level1Sections.addAll(lvl2);

            // Level-3 sections (parent + nested children) - SEPARATE array
            pair.level3Sections = buildLevel3Sections(
                cfg.level3,
                pair.existingLoanId,
                pair.proposedLoanId,
                proposedLoan
            );

            // Level-4 sections (Collateral: Pledge → Collateral → Groups/Owners/Valuations)
            pair.level4Sections = buildLevel4Sections(
                cfg.level4,
                pair.existingLoanId,
                pair.proposedLoanId,
                proposedLoan
            );

            // ---------------------------
            // Build Child Loans sections (Limits/Sub-Limits)
            // ---------------------------
            pair.childLoansSections = buildChildLoansSections(
                cfg,
                pair.proposedLoanId,
                pair.existingLoanId,
                proposedChildLoansByParent,
                existingChildLoansByParent,
                proposedToExisting,
                proposedById,
                existingById,
                proposedLoan
            );

            result.add(pair);
        }

        return result;
    }

    // ===============================
    // BATCH PROCESSING: Process specific subset of loans
    // Used by LoanMomentumPrecomputeJob for chained queueable processing
    // ===============================

    /**
     * Process a specific batch of loan IDs.
     * This is called by LoanMomentumPrecomputeJob to process loans in smaller batches
     * to avoid SOQL limit exceeded errors with large loan counts.
     *
     * @param cfg The root configuration
     * @param productPackageId The Product Package ID
     * @param batchLoanIds List of specific proposed loan IDs to process in this batch
     * @return List of LoanPairDto for the specified loans
     */
    public static List<LoanPairDto> computeLoanPairsForBatch(
        RootConfig cfg,
        Id productPackageId,
        List<Id> batchLoanIds
    ) {
        if (cfg == null || productPackageId == null || batchLoanIds == null || batchLoanIds.isEmpty()) {
            return new List<LoanPairDto>();
        }

        // ---------------------------
        // Build list of loan fields to query (same as computeLoanPairsInternal)
        // ---------------------------
        List<String> loanFieldList = splitCsv(cfg.loan.fields);
        Set<String> loanFieldSet = new Set<String>{ 'Id', 'CreatedDate' };
        for (String f : loanFieldList) {
            if (String.isNotBlank(f)) {
                loanFieldSet.add(f.trim());
            }
        }

        // Also collect fields from Loan Sections
        if (cfg.loanSections != null) {
            for (LoanSectionConfig secCfg : cfg.loanSections) {
                if (secCfg != null && String.isNotBlank(secCfg.fields)) {
                    for (String f : splitCsv(secCfg.fields)) {
                        if (String.isNotBlank(f)) {
                            loanFieldSet.add(f.trim());
                        }
                    }
                }
            }
        }

        // Add sectionVisibility condition fields
        if (cfg.loan != null) {
            loanFieldSet.addAll(extractConditionFields(cfg.loan.sectionVisibility));
        }
        if (cfg.loanSections != null) {
            for (LoanSectionConfig secCfg : cfg.loanSections) {
                if (secCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(secCfg.sectionVisibility));
                }
            }
        }
        if (cfg.level1 != null) {
            for (Level1Config lvlCfg : cfg.level1) {
                if (lvlCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(lvlCfg.sectionVisibility));
                }
            }
        }
        if (cfg.level2 != null) {
            for (Level2Config lvlCfg : cfg.level2) {
                if (lvlCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(lvlCfg.sectionVisibility));
                }
            }
        }
        if (cfg.level3 != null) {
            for (Level3Config lvlCfg : cfg.level3) {
                if (lvlCfg != null) {
                    loanFieldSet.addAll(extractConditionFields(lvlCfg.sectionVisibility));
                }
            }
        }

        // ChildLoans config fields
        if (cfg.childLoans != null) {
            for (ChildLoansConfig clCfg : cfg.childLoans) {
                if (clCfg != null) {
                    if (String.isNotBlank(clCfg.fields)) {
                        for (String f : splitCsv(clCfg.fields)) {
                            if (String.isNotBlank(f)) {
                                loanFieldSet.add(f.trim());
                            }
                        }
                    }
                    if (String.isNotBlank(clCfg.identifierField)) {
                        loanFieldSet.add(clCfg.identifierField.trim());
                    }
                    if (String.isNotBlank(clCfg.parentLookupField)) {
                        loanFieldSet.add(clCfg.parentLookupField.trim());
                    }
                    loanFieldSet.addAll(extractConditionFields(clCfg.sectionVisibility));
                    loanFieldSet.addAll(extractConditionFields(clCfg.recordFilter));
                    if (clCfg.level1 != null) {
                        for (Level1Config lvl1Cfg : clCfg.level1) {
                            if (lvl1Cfg != null) {
                                loanFieldSet.addAll(extractConditionFields(lvl1Cfg.sectionVisibility));
                            }
                        }
                    }
                }
            }
        }

        // ---------------------------
        // Query ONLY the batch loans (not all PP loans)
        // ---------------------------
        Set<Id> batchLoanIdSet = new Set<Id>(batchLoanIds);
        List<Id> proposedLoanIds = new List<Id>();
        Map<Id, SObject> proposedById = new Map<Id, SObject>();

        String loanSoql =
            'SELECT ' + String.join(new List<String>(loanFieldSet), ',') +
            ' FROM ' + cfg.loan.objectApiName +
            ' WHERE Id IN :batchLoanIdSet';

        for (SObject sob : Database.query(loanSoql)) {
            Id lid = (Id)sob.get('Id');
            proposedLoanIds.add(lid);
            proposedById.put(lid, sob);
        }

        if (proposedLoanIds.isEmpty()) {
            return new List<LoanPairDto>();
        }

        // ---------------------------
        // Query child loans (Limits/Sublimits) whose parent is in the batch
        // This ensures child loans are included even when in different batches
        // Uses iterative approach to handle nested children (Limit -> Sublimit)
        // ---------------------------
        if (cfg.childLoans != null && !cfg.childLoans.isEmpty()) {
            Set<String> parentLookupFields = new Set<String>();
            for (ChildLoansConfig clCfg : cfg.childLoans) {
                if (clCfg != null && String.isNotBlank(clCfg.parentLookupField)) {
                    parentLookupFields.add(clCfg.parentLookupField.trim());
                }
            }

            // Iteratively query child loans until no new ones are found
            Set<Id> parentIdsToQuery = new Set<Id>(batchLoanIdSet);
            Set<Id> allQueriedIds = new Set<Id>(proposedLoanIds);
            Boolean foundNewChildren = true;
            Integer maxIterations = 5; // Safety limit for deeply nested hierarchies
            Integer iteration = 0;

            while (foundNewChildren && iteration < maxIterations) {
                foundNewChildren = false;
                iteration++;
                Set<Id> newChildIds = new Set<Id>();

                for (String parentField : parentLookupFields) {
                    String childLoanSoql =
                        'SELECT ' + String.join(new List<String>(loanFieldSet), ',') +
                        ' FROM ' + cfg.loan.objectApiName +
                        ' WHERE ' + parentField + ' IN :parentIdsToQuery' +
                        ' AND Id NOT IN :allQueriedIds';

                    for (SObject sob : Database.query(childLoanSoql)) {
                        Id lid = (Id)sob.get('Id');
                        proposedLoanIds.add(lid);
                        proposedById.put(lid, sob);
                        newChildIds.add(lid);
                        allQueriedIds.add(lid);
                        foundNewChildren = true;
                    }
                }

                // Next iteration queries children of the children just found
                parentIdsToQuery = newChildIds;
            }
        }

        // ---------------------------
        // Query LoanRenewal junction for batch loans
        // ---------------------------
        Map<Id, Id> proposedToExisting = new Map<Id, Id>();
        for (LLC_BI__LoanRenewal__c lr : [
            SELECT LLC_BI__RenewalLoanId__c, LLC_BI__ParentLoanId__c
            FROM LLC_BI__LoanRenewal__c
            WHERE LLC_BI__RenewalLoanId__c IN :proposedLoanIds
        ]) {
            if (lr.LLC_BI__ParentLoanId__c != null) {
                proposedToExisting.put(lr.LLC_BI__RenewalLoanId__c, lr.LLC_BI__ParentLoanId__c);
            }
        }

        Set<Id> existingLoanIds = new Set<Id>();
        for (Id pId : proposedToExisting.keySet()) {
            existingLoanIds.add(proposedToExisting.get(pId));
        }

        // ---------------------------
        // Query existing loans for batch
        // ---------------------------
        Map<Id, SObject> existingById = new Map<Id, SObject>();
        if (!existingLoanIds.isEmpty()) {
            String existingLoanSoql =
                'SELECT ' + String.join(new List<String>(loanFieldSet), ',') +
                ' FROM ' + cfg.loan.objectApiName +
                ' WHERE Id IN :existingLoanIds';

            for (SObject sob : Database.query(existingLoanSoql)) {
                existingById.put((Id)sob.get('Id'), sob);
            }

            // Also query existing child loans whose parent is in existingLoanIds
            // Uses iterative approach to handle nested children (Limit -> Sublimit)
            if (cfg.childLoans != null && !cfg.childLoans.isEmpty()) {
                Set<String> parentLookupFields = new Set<String>();
                for (ChildLoansConfig clCfg : cfg.childLoans) {
                    if (clCfg != null && String.isNotBlank(clCfg.parentLookupField)) {
                        parentLookupFields.add(clCfg.parentLookupField.trim());
                    }
                }

                Set<Id> existingParentIdsToQuery = existingById.keySet().clone();
                Set<Id> allExistingQueriedIds = existingById.keySet().clone();
                Boolean foundNewExistingChildren = true;
                Integer maxExistingIterations = 5;
                Integer existingIteration = 0;

                while (foundNewExistingChildren && existingIteration < maxExistingIterations) {
                    foundNewExistingChildren = false;
                    existingIteration++;
                    Set<Id> newExistingChildIds = new Set<Id>();

                    for (String parentField : parentLookupFields) {
                        String existingChildLoanSoql =
                            'SELECT ' + String.join(new List<String>(loanFieldSet), ',') +
                            ' FROM ' + cfg.loan.objectApiName +
                            ' WHERE ' + parentField + ' IN :existingParentIdsToQuery' +
                            ' AND Id NOT IN :allExistingQueriedIds';

                        for (SObject sob : Database.query(existingChildLoanSoql)) {
                            Id lid = (Id)sob.get('Id');
                            existingLoanIds.add(lid);
                            existingById.put(lid, sob);
                            newExistingChildIds.add(lid);
                            allExistingQueriedIds.add(lid);
                            foundNewExistingChildren = true;
                        }
                    }

                    existingParentIdsToQuery = newExistingChildIds;
                }
            }
        }

        // ---------------------------
        // Identify child loans for batch (same logic as computeLoanPairsInternal)
        // ---------------------------
        Set<Id> childLoanIds = new Set<Id>();
        Map<Id, List<SObject>> proposedChildLoansByParent = new Map<Id, List<SObject>>();
        Map<Id, List<SObject>> existingChildLoansByParent = new Map<Id, List<SObject>>();
        Map<Id, Id> proposedChildToParent = new Map<Id, Id>();
        Map<Id, Id> existingChildToParent = new Map<Id, Id>();

        if (cfg.childLoans != null && !cfg.childLoans.isEmpty()) {
            for (ChildLoansConfig clCfg : cfg.childLoans) {
                if (clCfg == null || String.isBlank(clCfg.identifierField) || String.isBlank(clCfg.parentLookupField)) {
                    continue;
                }

                String identField = clCfg.identifierField.trim();
                String parentField = clCfg.parentLookupField.trim();

                // Find proposed child loans
                for (Id proposedId : proposedLoanIds) {
                    SObject loan = proposedById.get(proposedId);
                    if (loan == null) continue;

                    Object identVal = loan.get(identField);
                    Boolean isChildType = isTrue(identVal);

                    if (isChildType) {
                        childLoanIds.add(proposedId);
                        Object parentIdObj = loan.get(parentField);
                        if (parentIdObj != null && parentIdObj instanceof Id) {
                            Id parentId = (Id)parentIdObj;
                            proposedChildToParent.put(proposedId, parentId);
                            if (!proposedChildLoansByParent.containsKey(parentId)) {
                                proposedChildLoansByParent.put(parentId, new List<SObject>());
                            }
                            proposedChildLoansByParent.get(parentId).add(loan);
                        }
                    }
                }

                // Find existing child loans
                for (Id existingId : existingLoanIds) {
                    SObject loan = existingById.get(existingId);
                    if (loan == null) continue;

                    Object identVal = loan.get(identField);
                    Boolean isChildType = isTrue(identVal);

                    if (isChildType) {
                        childLoanIds.add(existingId);
                        Object parentIdObj = loan.get(parentField);
                        if (parentIdObj != null && parentIdObj instanceof Id) {
                            Id parentId = (Id)parentIdObj;
                            existingChildToParent.put(existingId, parentId);
                            if (!existingChildLoansByParent.containsKey(parentId)) {
                                existingChildLoansByParent.put(parentId, new List<SObject>());
                            }
                            existingChildLoansByParent.get(parentId).add(loan);
                        }
                    }
                }
            }

            // Second pass: For Sub-Limits whose parent is a Limit (not Main Loan),
            // also map them to the grandparent (Main Loan) so they appear in the correct hierarchy
            // This handles: Main Loan -> Limit -> Sub-Limit
            for (Id childId : proposedChildToParent.keySet()) {
                Id directParentId = proposedChildToParent.get(childId);

                // Check if direct parent is itself a child loan (i.e., a Limit)
                if (childLoanIds.contains(directParentId)) {
                    // This is a grandchild (Sub-Limit) - find the grandparent (Main Loan)
                    Id grandparentId = proposedChildToParent.get(directParentId);

                    if (grandparentId != null) {
                        // Also map this Sub-Limit to the Main Loan for hierarchy building
                        if (!proposedChildLoansByParent.containsKey(grandparentId)) {
                            proposedChildLoansByParent.put(grandparentId, new List<SObject>());
                        }
                        SObject loan = proposedById.get(childId);
                        if (loan != null) {
                            proposedChildLoansByParent.get(grandparentId).add(loan);
                        }
                    }
                }
            }

            // Same for existing loans
            for (Id childId : existingChildToParent.keySet()) {
                Id directParentId = existingChildToParent.get(childId);
                if (existingChildLoansByParent.containsKey(directParentId) || childLoanIds.contains(directParentId)) {
                    // Check if parent is a child loan by seeing if it has a parent mapping
                    Id grandparentId = existingChildToParent.get(directParentId);
                    if (grandparentId != null) {
                        if (!existingChildLoansByParent.containsKey(grandparentId)) {
                            existingChildLoansByParent.put(grandparentId, new List<SObject>());
                        }
                        SObject loan = existingById.get(childId);
                        if (loan != null) {
                            existingChildLoansByParent.get(grandparentId).add(loan);
                        }
                    }
                }
            }
        }

        // ---------------------------
        // Build main loan pairs (excluding child loans)
        // ---------------------------
        List<Id> mainProposedLoanIds = new List<Id>();
        for (Id pId : proposedLoanIds) {
            if (!childLoanIds.contains(pId)) {
                mainProposedLoanIds.add(pId);
            }
        }

        List<LoanPairDto> result = new List<LoanPairDto>();

        for (Id proposedId : mainProposedLoanIds) {
            Id existingId = proposedToExisting.get(proposedId);
            SObject proposedLoan = proposedById.get(proposedId);
            SObject existingLoan = existingId != null ? existingById.get(existingId) : null;

            LoanPairDto pair = new LoanPairDto();
            pair.proposedLoanId = proposedId;
            pair.existingLoanId = existingId;

            pair.proposedCreatedDateLabel =
                proposedLoan != null ? formatDate((Datetime)proposedLoan.get('CreatedDate')) : '';
            pair.existingCreatedDateLabel =
                existingLoan != null ? formatDate((Datetime)existingLoan.get('CreatedDate')) : '';

            // Loan fields
            Map<String, FieldOverrideConfig> loanOverrides =
                (cfg.loan != null) ? cfg.loan.fieldOverrides : null;

            pair.fields = buildLoanFields(
                cfg.loan.objectApiName,
                loanFieldList,
                existingLoan,
                proposedLoan,
                loanOverrides
            );

            pair.hasDifferences = false;
            for (LoanFieldDto lf : pair.fields) {
                if (lf.isDifferent == true) {
                    pair.hasDifferences = true;
                    break;
                }
            }

            pair.loanInstructionalText = (cfg.loan != null) ? cfg.loan.instructionalText : null;
            pair.isVisible = evaluateConditionalRules(cfg.loan.sectionVisibility, proposedLoan);

            // Build Loan Sections
            pair.loanSections = buildLoanSections(
                cfg.loanSections,
                cfg.loan.objectApiName,
                existingLoan,
                proposedLoan
            );

            // Level-1 sections
            List<Level1SectionDto> lvl1 = buildLevel1Sections(
                cfg.level1,
                existingId,
                proposedId,
                proposedLoan
            );

            // Level-2 sections
            List<Level1SectionDto> lvl2 = buildLevel2Sections(
                cfg.level2,
                existingId,
                proposedId,
                proposedLoan
            );

            pair.level1Sections = new List<Level1SectionDto>();
            if (lvl1 != null) pair.level1Sections.addAll(lvl1);
            if (lvl2 != null) pair.level1Sections.addAll(lvl2);

            // Level-3 sections
            pair.level3Sections = buildLevel3Sections(
                cfg.level3,
                existingId,
                proposedId,
                proposedLoan
            );

            // Level-4 sections
            pair.level4Sections = buildLevel4Sections(
                cfg.level4,
                existingId,
                proposedId,
                proposedLoan
            );

            // Child Loans sections
            pair.childLoansSections = buildChildLoansSections(
                cfg,
                proposedId,
                existingId,
                proposedChildLoansByParent,
                existingChildLoansByParent,
                proposedToExisting,
                proposedById,
                existingById,
                proposedLoan
            );

            result.add(pair);
        }

        return result;
    }

    // ===============================
    // CHILD LOANS SECTION BUILDER (Limits/Sub-Limits)
    // ===============================

    private static List<ChildLoansSectionDto> buildChildLoansSections(
        RootConfig cfg,
        Id parentProposedId,
        Id parentExistingId,
        Map<Id, List<SObject>> proposedChildLoansByParent,
        Map<Id, List<SObject>> existingChildLoansByParent,
        Map<Id, Id> proposedToExisting,
        Map<Id, SObject> proposedById,
        Map<Id, SObject> existingById,
        SObject parentProposedLoan
    ) {
        List<ChildLoansSectionDto> sections = new List<ChildLoansSectionDto>();

        if (cfg.childLoans == null || cfg.childLoans.isEmpty()) {
            return sections;
        }

        for (ChildLoansConfig clCfg : cfg.childLoans) {
            if (clCfg == null) continue;

            ChildLoansSectionDto secDto = new ChildLoansSectionDto();
            secDto.id = clCfg.id;
            secDto.label = clCfg.label;
            secDto.childType = clCfg.childType;
            secDto.instructionalText = clCfg.instructionalText;
            secDto.childLoanPairs = new List<ChildLoanPairDto>();
            secDto.hasDifferences = false;
            secDto.isVisible = evaluateConditionalRules(clCfg.sectionVisibility, parentProposedLoan);

            if (!secDto.isVisible) {
                sections.add(secDto);
                continue;
            }

            String identField = String.isNotBlank(clCfg.identifierField) ? clCfg.identifierField.trim() : null;
            String parentField = String.isNotBlank(clCfg.parentLookupField) ? clCfg.parentLookupField.trim() : null;

            if (identField == null || parentField == null) {
                sections.add(secDto);
                continue;
            }

            // Get child loans for this parent
            List<SObject> proposedChildren = proposedChildLoansByParent.get(parentProposedId);
            List<SObject> existingChildren = parentExistingId != null ? existingChildLoansByParent.get(parentExistingId) : null;

            if (proposedChildren == null) proposedChildren = new List<SObject>();
            if (existingChildren == null) existingChildren = new List<SObject>();

            // Filter by this specific child type
            List<SObject> filteredProposed = new List<SObject>();
            for (SObject child : proposedChildren) {
                Object identVal = child.get(identField);
                if (isTrue(identVal)) {
                    filteredProposed.add(child);
                }
            }

            List<SObject> filteredExisting = new List<SObject>();
            for (SObject child : existingChildren) {
                Object identVal = child.get(identField);
                if (isTrue(identVal)) {
                    filteredExisting.add(child);
                }
            }

            // Build ChildLoanPairDto for each child loan
            List<String> childFieldList = splitCsv(clCfg.fields);
            Map<String, FieldOverrideConfig> childOverrides = clCfg.fieldOverrides;

            // Map proposed children by Id for comparison
            Map<Id, SObject> proposedChildById = new Map<Id, SObject>();
            for (SObject pc : filteredProposed) {
                proposedChildById.put((Id)pc.get('Id'), pc);
            }

            // Map existing children by Id
            Map<Id, SObject> existingChildById = new Map<Id, SObject>();
            for (SObject ec : filteredExisting) {
                existingChildById.put((Id)ec.get('Id'), ec);
            }

            // Find renewal pairs for child loans
            Set<Id> childProposedIds = proposedChildById.keySet();
            Map<Id, Id> childProposedToExisting = new Map<Id, Id>();
            if (!childProposedIds.isEmpty()) {
                for (LLC_BI__LoanRenewal__c lr : [
                    SELECT LLC_BI__RenewalLoanId__c, LLC_BI__ParentLoanId__c
                    FROM LLC_BI__LoanRenewal__c
                    WHERE LLC_BI__RenewalLoanId__c IN :childProposedIds
                ]) {
                    if (lr.LLC_BI__ParentLoanId__c != null) {
                        childProposedToExisting.put(lr.LLC_BI__RenewalLoanId__c, lr.LLC_BI__ParentLoanId__c);
                    }
                }
            }

            // Build pairs for each proposed child loan
            for (Id proposedChildId : proposedChildById.keySet()) {
                SObject proposedChild = proposedChildById.get(proposedChildId);
                Id existingChildId = childProposedToExisting.get(proposedChildId);
                SObject existingChild = existingChildId != null ? existingById.get(existingChildId) : null;

                // Apply record filter if defined
                if (!evaluateConditionalRules(clCfg.recordFilter, proposedChild)) {
                    continue;
                }

                ChildLoanPairDto childPair = new ChildLoanPairDto();
                childPair.proposedLoanId = proposedChildId;
                childPair.existingLoanId = existingChildId;
                childPair.existingCreatedDateLabel = existingChild != null ? formatDate((Datetime)existingChild.get('CreatedDate')) : '';
                childPair.proposedCreatedDateLabel = proposedChild != null ? formatDate((Datetime)proposedChild.get('CreatedDate')) : '';

                // Build fields with comparison
                childPair.fields = buildLoanFields(
                    cfg.loan.objectApiName,
                    childFieldList,
                    existingChild,
                    proposedChild,
                    childOverrides
                );

                childPair.hasDifferences = false;
                for (LoanFieldDto lf : childPair.fields) {
                    if (lf.isDifferent == true) {
                        childPair.hasDifferences = true;
                        secDto.hasDifferences = true;
                        break;
                    }
                }

                childPair.isVisible = true; // Already passed record filter

                // Build Level 1 sections for this child loan (e.g., Borrowing Structure)
                if (clCfg.level1 != null && !clCfg.level1.isEmpty()) {
                    childPair.level1Sections = buildLevel1Sections(
                        clCfg.level1,
                        existingChildId,
                        proposedChildId,
                        proposedChild
                    );
                } else {
                    childPair.level1Sections = new List<Level1SectionDto>();
                }

                secDto.childLoanPairs.add(childPair);
            }

            // Only add section if it has child loans - otherwise hide it completely
            // This prevents empty Limit/Sub-Limit sections from showing on main-only loans
            if (secDto.childLoanPairs.isEmpty()) {
                secDto.isVisible = false;
            }

            sections.add(secDto);
        }

        return sections;
    }

    // ===============================
    // HIERARCHY RESTRUCTURING
    // ===============================
    // Nest sub-limits under their parent limits for hierarchical display
    // instead of showing them in separate chronological sections
    private static List<ChildLoansSectionDto> restructureChildLoansHierarchy(List<ChildLoansSectionDto> sections) {
        if (sections == null || sections.isEmpty()) {
            return sections;
        }

        // Identify Limits and Sub-Limits sections by childType
        ChildLoansSectionDto limitsSection = null;
        ChildLoansSectionDto subLimitsSection = null;

        for (ChildLoansSectionDto section : sections) {
            if (section == null) continue;

            String childType = section.childType != null ? section.childType.toLowerCase() : '';
            if (childType.contains('limit') && !childType.contains('sub')) {
                limitsSection = section;
            } else if (childType.contains('sublimit') || childType.contains('sub-limit') || childType.contains('sub limit')) {
                subLimitsSection = section;
            }
        }

        // If we don't have both sections, no restructuring needed
        if (limitsSection == null || subLimitsSection == null) {
            return sections;
        }

        // If no sub-limits, no restructuring needed
        if (subLimitsSection.childLoanPairs == null || subLimitsSection.childLoanPairs.isEmpty()) {
            return sections;
        }

        // Build a map of limit ID -> limit pair for quick lookup
        Map<Id, ChildLoanPairDto> limitById = new Map<Id, ChildLoanPairDto>();
        if (limitsSection.childLoanPairs != null) {
            for (ChildLoanPairDto limitPair : limitsSection.childLoanPairs) {
                if (limitPair != null && limitPair.proposedLoanId != null) {
                    limitById.put(limitPair.proposedLoanId, limitPair);
                    // Initialize nestedChildLoans list
                    if (limitPair.nestedChildLoans == null) {
                        limitPair.nestedChildLoans = new List<ChildLoanPairDto>();
                    }
                }
            }
        }

        // Query sub-limit loans to get their parent relationships
        Set<Id> subLimitIds = new Set<Id>();
        for (ChildLoanPairDto subLimitPair : subLimitsSection.childLoanPairs) {
            if (subLimitPair != null && subLimitPair.proposedLoanId != null) {
                subLimitIds.add(subLimitPair.proposedLoanId);
            }
        }

        if (!subLimitIds.isEmpty()) {
            // Query to find which limit each sub-limit belongs to
            Map<Id, Id> subLimitToParentLimit = new Map<Id, Id>();
            try {
                for (LLC_BI__Loan__c subLimit : [
                    SELECT Id, LLC_BI__ParentLoan__c
                    FROM LLC_BI__Loan__c
                    WHERE Id IN :subLimitIds
                      AND LLC_BI__ParentLoan__c != null
                ]) {
                    // Check if the parent is one of our limits
                    if (limitById.containsKey(subLimit.LLC_BI__ParentLoan__c)) {
                        subLimitToParentLimit.put(subLimit.Id, subLimit.LLC_BI__ParentLoan__c);
                    }
                }

                // Nest sub-limits under their parent limits
                for (ChildLoanPairDto subLimitPair : subLimitsSection.childLoanPairs) {
                    if (subLimitPair != null && subLimitPair.proposedLoanId != null) {
                        Id parentLimitId = subLimitToParentLimit.get(subLimitPair.proposedLoanId);
                        if (parentLimitId != null) {
                            ChildLoanPairDto parentLimit = limitById.get(parentLimitId);
                            if (parentLimit != null) {
                                parentLimit.nestedChildLoans.add(subLimitPair);
                                System.debug('Nested sub-limit ' + subLimitPair.proposedLoanId + ' under limit ' + parentLimitId);
                            }
                        }
                    }
                }

                // Hide the Sub-Limits section since all sub-limits are now nested
                subLimitsSection.isVisible = false;
                System.debug('Hierarchical restructuring complete - sub-limits nested under parent limits');

            } catch (Exception ex) {
                // If query fails, log but don't break - fall back to chronological display
                System.debug('Could not restructure hierarchy: ' + ex.getMessage());
            }
        }

        return sections;
    }

    // ===============================
    // LEVEL 1 SECTION BUILDER
    // ===============================

    private static List<Level1SectionDto> buildLevel1Sections(
        List<Level1Config> level1Configs,
        Id existingLoanId,
        Id proposedLoanId,
        SObject proposedLoan
    ) {
        List<Level1SectionDto> sections = new List<Level1SectionDto>();
        if (level1Configs == null) return sections;

        for (Integer i = 0; i < level1Configs.size(); i++) {
            Level1Config cfg = level1Configs[i];
            if (cfg == null || String.isBlank(cfg.objectApiName) || String.isBlank(cfg.lookupToLoan)) continue;

            List<String> fieldList = splitCsv(cfg.fields);

            Set<String> fieldSet = new Set<String>{ 'Id' };
            for (String f : fieldList) {
                if (String.isNotBlank(f)) fieldSet.add(f.trim());
            }
            // Ensure comparison key field is queried as well (or we can't use it)
            if (String.isNotBlank(cfg.comparisonKeyField)) {
                fieldSet.add(cfg.comparisonKeyField.trim());
            }
            // Add fields needed for recordFilter evaluation
            fieldSet.addAll(extractConditionFields(cfg.recordFilter));

            // Batch both loan IDs into single query for performance
            List<SObject> existingChildren = new List<SObject>();
            List<SObject> proposedChildren = new List<SObject>();

            Set<Id> loanIdsToQuery = new Set<Id>();
            if (existingLoanId != null) loanIdsToQuery.add(existingLoanId);
            if (proposedLoanId != null) loanIdsToQuery.add(proposedLoanId);

            if (!loanIdsToQuery.isEmpty()) {
                Set<String> batchFieldSet = new Set<String>(fieldSet);
                batchFieldSet.add(cfg.lookupToLoan);

                String soqlChildren =
                    'SELECT ' + String.join(new List<String>(batchFieldSet), ',') +
                    ' FROM ' + cfg.objectApiName +
                    ' WHERE ' + cfg.lookupToLoan + ' IN :loanIdsToQuery';

                for (SObject c : Database.query(soqlChildren)) {
                    Id childLoanId = (Id)c.get(cfg.lookupToLoan);
                    if (childLoanId == existingLoanId) {
                        existingChildren.add(c);
                    }
                    if (childLoanId == proposedLoanId) {
                        proposedChildren.add(c);
                    }
                }
            }

            // comparison key: either configured field or Id
            String keyField = String.isNotBlank(cfg.comparisonKeyField)
                ? cfg.comparisonKeyField.trim()
                : 'Id';

            Map<String, SObject> existingByKey = new Map<String, SObject>();
            for (SObject e : existingChildren) {
                // Apply recordFilter - skip records that don't pass
                if (!evaluateConditionalRules(cfg.recordFilter, e)) {
                    continue;
                }
                String k = childKey(e, keyField);
                if (k != null) existingByKey.put(k, e);
            }

            Map<String, SObject> proposedByKey = new Map<String, SObject>();
            for (SObject p : proposedChildren) {
                // Apply recordFilter - skip records that don't pass
                if (!evaluateConditionalRules(cfg.recordFilter, p)) {
                    continue;
                }
                String k = childKey(p, keyField);
                if (k != null) proposedByKey.put(k, p);
            }

            Set<String> allKeys = new Set<String>();
            allKeys.addAll(existingByKey.keySet());
            allKeys.addAll(proposedByKey.keySet());

            Level1SectionDto section = new Level1SectionDto();
            section.id = cfg.id;
            section.label = cfg.label;
            section.objectApiName = cfg.objectApiName;
            section.existingRecords = new List<ChildRecordDto>();
            section.proposedRecords = new List<ChildRecordDto>();
            section.hasDifferences = false;
            section.instructionalText = cfg.instructionalText;
            section.isVisible = evaluateConditionalRules(cfg.sectionVisibility, proposedLoan);

            for (String k : allKeys) {
                SObject e = existingByKey.get(k);
                SObject p = proposedByKey.get(k);

                Boolean changed = false;

                if (e == null || p == null) {
                    changed = true;
                } else {
                    for (String f : fieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        String ev = getFieldValueFromPath(e, api);
                        String pv = getFieldValueFromPath(p, api);
                        if (ev != pv) {
                            changed = true;
                            break;
                        }
                    }
                }

                // Existing side
                if (e != null) {
                    ChildRecordDto dto = new ChildRecordDto();
                    dto.id = (String)e.get('Id');
                    dto.isChanged = changed;
                    dto.fields = new List<FieldValueDto>();
                    for (String f : fieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        // apply overrides
                        applyFieldLabelAndHelp(
                            fv,
                            cfg.fieldOverrides,
                            cfg.objectApiName
                        );
                        fv.value = getFieldValueFromPath(e, api);
                        dto.fields.add(fv);
                    }
                    section.existingRecords.add(dto);
                }

                // Proposed side
                if (p != null) {
                    ChildRecordDto dto = new ChildRecordDto();
                    dto.id = (String)p.get('Id');
                    dto.isChanged = changed;
                    dto.fields = new List<FieldValueDto>();
                    for (String f : fieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(
                            fv,
                            cfg.fieldOverrides,
                            cfg.objectApiName
                        );
                        fv.value = getFieldValueFromPath(p, api);
                        dto.fields.add(fv);
                    }
                    section.proposedRecords.add(dto);
                }

                if (changed) section.hasDifferences = true;
            }

            sections.add(section);
        }

        return sections;
    }

    // ===============================
    // LEVEL 2 SECTION BUILDER (JUNCTION + TARGET, with comparisonKeyField on target)
    // ===============================
    private static List<Level1SectionDto> buildLevel2Sections(
        List<Level2Config> level2Configs,
        Id existingLoanId,
        Id proposedLoanId,
        SObject proposedLoan
    ) {
        List<Level1SectionDto> sections = new List<Level1SectionDto>();
        if (level2Configs == null) return sections;

        for (Integer i = 0; i < level2Configs.size(); i++) {
            Level2Config cfg = level2Configs[i];
            if (cfg == null) continue;

            if (String.isBlank(cfg.junctionObjectApiName) ||
                String.isBlank(cfg.junctionLookupToLoan) ||
                String.isBlank(cfg.junctionLookupToTarget) ||
                String.isBlank(cfg.targetObjectApiName)) {
                continue;
            }

            // comparisonKeyField is ALWAYS on target object
            String targetKeyField =
                String.isNotBlank(cfg.comparisonKeyField) ? cfg.comparisonKeyField.trim() : null;

            // --- Fields configuration ---
            List<String> junctionFieldList = splitCsv(cfg.junctionFields);
            List<String> targetFieldList   = splitCsv(cfg.targetFields);

            // Junction field set
            Set<String> junctionFieldSet = new Set<String>{ 'Id', cfg.junctionLookupToTarget };
            for (String f : junctionFieldList) {
                if (String.isNotBlank(f)) junctionFieldSet.add(f.trim());
            }

            // Target field set (always includes Id and comparisonKeyField, even if not in targetFields)
            Set<String> targetFieldSet = new Set<String>{ 'Id' };
            for (String f : targetFieldList) {
                if (String.isNotBlank(f)) targetFieldSet.add(f.trim());
            }
            if (!String.isBlank(targetKeyField)) {
                targetFieldSet.add(targetKeyField);
            }
            // Add fields needed for recordFilter evaluation (applied against target)
            targetFieldSet.addAll(extractConditionFields(cfg.recordFilter));

            // ==================================
            // QUERY JUNCTIONS FOR BOTH LOANS (BATCHED)
            // ==================================
            List<SObject> existingJunctions = new List<SObject>();
            List<SObject> proposedJunctions = new List<SObject>();

            Set<Id> loanIdsToQuery = new Set<Id>();
            if (existingLoanId != null) loanIdsToQuery.add(existingLoanId);
            if (proposedLoanId != null) loanIdsToQuery.add(proposedLoanId);

            if (!loanIdsToQuery.isEmpty()) {
                Set<String> batchJunctionFields = new Set<String>(junctionFieldSet);
                batchJunctionFields.add(cfg.junctionLookupToLoan);

                String soqlJunctions =
                    'SELECT ' + String.join(new List<String>(batchJunctionFields), ',') +
                    ' FROM ' + cfg.junctionObjectApiName +
                    ' WHERE ' + cfg.junctionLookupToLoan + ' IN :loanIdsToQuery';

                for (SObject j : Database.query(soqlJunctions)) {
                    Id junctionLoanId = (Id)j.get(cfg.junctionLookupToLoan);
                    if (junctionLoanId == existingLoanId) {
                        existingJunctions.add(j);
                    }
                    if (junctionLoanId == proposedLoanId) {
                        proposedJunctions.add(j);
                    }
                }
            }

            // Collect target IDs from both sides
            Set<Id> existingTargetIds = new Set<Id>();
            for (SObject j : existingJunctions) {
                Object ref = j.get(cfg.junctionLookupToTarget);
                if (ref instanceof Id) {
                    existingTargetIds.add((Id)ref);
                }
            }

            Set<Id> proposedTargetIds = new Set<Id>();
            for (SObject j : proposedJunctions) {
                Object ref = j.get(cfg.junctionLookupToTarget);
                if (ref instanceof Id) {
                    proposedTargetIds.add((Id)ref);
                }
            }

            // ==================================
            // QUERY ALL TARGETS IN SINGLE BATCH
            // ==================================
            Set<Id> allTargetIds = new Set<Id>();
            allTargetIds.addAll(existingTargetIds);
            allTargetIds.addAll(proposedTargetIds);

            Map<Id, SObject> allTargetsById = new Map<Id, SObject>();
            if (!allTargetIds.isEmpty()) {
                String soqlTargets =
                    'SELECT ' + String.join(new List<String>(targetFieldSet), ',') +
                    ' FROM ' + cfg.targetObjectApiName +
                    ' WHERE Id IN :allTargetIds';
                for (SObject t : Database.query(soqlTargets)) {
                    allTargetsById.put((Id)t.get('Id'), t);
                }
            }

            // Split targets by side for existing logic compatibility
            Map<Id, SObject> existingTargetsById = new Map<Id, SObject>();
            for (Id tId : existingTargetIds) {
                if (allTargetsById.containsKey(tId)) {
                    existingTargetsById.put(tId, allTargetsById.get(tId));
                }
            }

            Map<Id, SObject> proposedTargetsById = new Map<Id, SObject>();
            for (Id tId : proposedTargetIds) {
                if (allTargetsById.containsKey(tId)) {
                    proposedTargetsById.put(tId, allTargetsById.get(tId));
                }
            }

            // ==================================
            // PAIR BY TARGET KEY (COMPARISON FIELD OR TARGET ID)
            // ==================================
            Map<String, SObject> existingJunctionByKey = new Map<String, SObject>();
            Map<String, SObject> existingTargetByKey   = new Map<String, SObject>();

            for (SObject j : existingJunctions) {
                Id tgtId = null;
                Object ref = j.get(cfg.junctionLookupToTarget);
                if (ref instanceof Id) {
                    tgtId = (Id)ref;
                }
                SObject tgt = (tgtId != null) ? existingTargetsById.get(tgtId) : null;

                // Apply recordFilter against target record - skip if doesn't pass
                if (tgt != null && !evaluateConditionalRules(cfg.recordFilter, tgt)) {
                    continue;
                }

                String key = level2KeyByTarget(j, tgt, targetKeyField);
                if (String.isBlank(key)) {
                    continue;
                }

                existingJunctionByKey.put(key, j);
                if (tgt != null) {
                    existingTargetByKey.put(key, tgt);
                }
            }

            Map<String, SObject> proposedJunctionByKey = new Map<String, SObject>();
            Map<String, SObject> proposedTargetByKey   = new Map<String, SObject>();

            for (SObject j : proposedJunctions) {
                Id tgtId = null;
                Object ref = j.get(cfg.junctionLookupToTarget);
                if (ref instanceof Id) {
                    tgtId = (Id)ref;
                }
                SObject tgt = (tgtId != null) ? proposedTargetsById.get(tgtId) : null;

                // Apply recordFilter against target record - skip if doesn't pass
                if (tgt != null && !evaluateConditionalRules(cfg.recordFilter, tgt)) {
                    continue;
                }

                String key = level2KeyByTarget(j, tgt, targetKeyField);
                if (String.isBlank(key)) {
                    continue;
                }

                proposedJunctionByKey.put(key, j);
                if (tgt != null) {
                    proposedTargetByKey.put(key, tgt);
                }
            }

            Set<String> allKeys = new Set<String>();
            allKeys.addAll(existingJunctionByKey.keySet());
            allKeys.addAll(proposedJunctionByKey.keySet());

            // ==================================
            // LOAD CACHED BASELINE VALUES FOR SHARED TARGETS
            // ==================================
            Map<Id, Map<String, Object>> cachedBaselinesByTargetId = new Map<Id, Map<String, Object>>();
            if (cfg.enableBaselineCapture == true && proposedLoanId != null) {
                // Identify shared target IDs (same ID on both existing and proposed)
                Set<Id> sharedTargetIds = new Set<Id>();
                sharedTargetIds.addAll(existingTargetIds);
                sharedTargetIds.retainAll(proposedTargetIds);

                if (!sharedTargetIds.isEmpty()) {
                    cachedBaselinesByTargetId = LoanMomentumCacheService.loadBaselineValues(
                        proposedLoanId,
                        'COVENANT',
                        sharedTargetIds
                    );
                }
            }

            Level1SectionDto section = new Level1SectionDto();
            section.id = cfg.id;
            section.label = cfg.label;
            section.objectApiName = cfg.junctionObjectApiName + ' → ' + cfg.targetObjectApiName;
            section.existingRecords = new List<ChildRecordDto>();
            section.proposedRecords = new List<ChildRecordDto>();
            section.hasDifferences = false;
            section.instructionalText = cfg.instructionalText;
            section.isVisible = evaluateConditionalRules(cfg.sectionVisibility, proposedLoan);

            for (String key : allKeys) {
                SObject eJ = existingJunctionByKey.get(key);
                SObject eT = existingTargetByKey.get(key);
                SObject pJ = proposedJunctionByKey.get(key);
                SObject pT = proposedTargetByKey.get(key);

                Boolean changed = false;

                // If one side missing, that's a difference
                if ((eJ == null && pJ != null) || (eJ != null && pJ == null) ||
                    (eT == null && pT != null) || (eT != null && pT == null)) {
                    changed = true;
                } else {
                    // Compare junction fields
                    for (String f : junctionFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        String ev = eJ != null ? getFieldValueFromPath(eJ, api) : '';
                        String pv = pJ != null ? getFieldValueFromPath(pJ, api) : '';
                        if (ev != pv) {
                            changed = true;
                            break;
                        }
                    }
                }

                // Check if this is a shared target (same ID on both sides) - defined here for use in comparison and record building
                Id eTargetId = eT != null ? (Id)eT.get('Id') : null;
                Id pTargetId = pT != null ? (Id)pT.get('Id') : null;
                Boolean isSharedTarget = (eTargetId != null && pTargetId != null && eTargetId == pTargetId);

                // Get cached baseline values if available for shared targets
                Map<String, Object> cachedBaseline = isSharedTarget && eTargetId != null
                    ? cachedBaselinesByTargetId.get(eTargetId)
                    : null;

                // Compare target fields (if still equal so far)
                if (!changed) {
                    for (String f : targetFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        String pv = pT != null ? getFieldValueFromPath(pT, api) : '';

                        // Use cached baseline for comparison if available, otherwise use existing value
                        // Note: cached keys are lowercase due to JSON serialization, so use lowercase lookup
                        String baselineValue;
                        String apiLower = api.toLowerCase();
                        if (cachedBaseline != null && cachedBaseline.containsKey(apiLower)) {
                            Object baselineObj = cachedBaseline.get(apiLower);
                            baselineValue = baselineObj != null ? String.valueOf(baselineObj) : '';
                        } else {
                            baselineValue = eT != null ? getFieldValueFromPath(eT, api) : '';
                        }

                        if (baselineValue != pv) {
                            changed = true;
                            break;
                        }
                    }
                }

                // Existing composite record
                if (eJ != null || eT != null) {
                    ChildRecordDto dto = new ChildRecordDto();
                    dto.id = eJ != null
                        ? stringValue(eJ.get('Id'))
                        : (eT != null ? stringValue(eT.get('Id')) : null);
                    dto.isChanged = changed;
                    dto.fields = new List<FieldValueDto>();

                    // Junction fields
                    for (String f : junctionFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(
                            fv,
                            cfg.junctionFieldOverrides,
                            cfg.junctionObjectApiName
                        );
                        fv.value = eJ != null ? getFieldValueFromPath(eJ, api) : '';
                        dto.fields.add(fv);
                    }
                    // Target fields - for shared targets, show baseline value (original) instead of current DB value
                    for (String f : targetFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(
                            fv,
                            cfg.targetFieldOverrides,
                            cfg.targetObjectApiName
                        );
                        // For shared targets, use baseline value on existing side and mark as changed if differs
                        String apiLower = api.toLowerCase();
                        if (cachedBaseline != null && cachedBaseline.containsKey(apiLower)) {
                            Object baselineObj = cachedBaseline.get(apiLower);
                            fv.value = baselineObj != null ? String.valueOf(baselineObj) : '';
                            // Compare baseline to current DB value to determine if changed
                            String currentValue = eT != null ? getFieldValueFromPath(eT, api) : '';
                            fv.isChanged = (fv.value != currentValue);
                        } else {
                            fv.value = eT != null ? getFieldValueFromPath(eT, api) : '';
                            fv.isChanged = false;
                        }
                        dto.fields.add(fv);
                    }

                    section.existingRecords.add(dto);
                }

                // Proposed composite record
                if (pJ != null || pT != null) {
                    ChildRecordDto dto = new ChildRecordDto();
                    dto.id = pJ != null
                        ? stringValue(pJ.get('Id'))
                        : (pT != null ? stringValue(pT.get('Id')) : null);
                    dto.isChanged = changed;
                    dto.fields = new List<FieldValueDto>();

                    // Junction fields
                    for (String f : junctionFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(
                            fv,
                            cfg.junctionFieldOverrides,
                            cfg.junctionObjectApiName
                        );
                        fv.value = pJ != null ? getFieldValueFromPath(pJ, api) : '';
                        fv.isChanged = false;
                        dto.fields.add(fv);
                    }
                    // Target fields - mark as changed if differs from baseline
                    for (String f : targetFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(
                            fv,
                            cfg.targetFieldOverrides,
                            cfg.targetObjectApiName
                        );
                        fv.value = pT != null ? getFieldValueFromPath(pT, api) : '';
                        // Compare to baseline if available
                        String apiLower = api.toLowerCase();
                        if (cachedBaseline != null && cachedBaseline.containsKey(apiLower)) {
                            Object baselineObj = cachedBaseline.get(apiLower);
                            String baselineValue = baselineObj != null ? String.valueOf(baselineObj) : '';
                            fv.isChanged = (fv.value != baselineValue);
                        } else {
                            fv.isChanged = false;
                        }
                        dto.fields.add(fv);
                    }

                    section.proposedRecords.add(dto);
                }

                if (changed) {
                    section.hasDifferences = true;
                }
            }

            sections.add(section);
        }

        return sections;
    }

    // ===============================
    // LEVEL 3 SECTION BUILDER (PARENT + NESTED CHILDREN)
    // ===============================
    private static List<Level3SectionDto> buildLevel3Sections(
        List<Level3Config> level3Configs,
        Id existingLoanId,
        Id proposedLoanId,
        SObject proposedLoan
    ) {
        List<Level3SectionDto> sections = new List<Level3SectionDto>();
        if (level3Configs == null) return sections;

        for (Integer i = 0; i < level3Configs.size(); i++) {
            Level3Config cfg = level3Configs[i];
            if (cfg == null) continue;

            if (String.isBlank(cfg.parentObjectApiName) ||
                String.isBlank(cfg.parentLookupToLoan) ||
                String.isBlank(cfg.nestedChildObjectApiName) ||
                String.isBlank(cfg.nestedChildLookupToParent)) {
                continue;
            }

            // Parse field lists
            List<String> parentFieldList = splitCsv(cfg.parentFields);
            List<String> nestedFieldList = splitCsv(cfg.nestedChildFields);

            // Parent field set
            Set<String> parentFieldSet = new Set<String>{ 'Id' };
            for (String f : parentFieldList) {
                if (String.isNotBlank(f)) parentFieldSet.add(f.trim());
            }
            if (String.isNotBlank(cfg.comparisonKeyField)) {
                parentFieldSet.add(cfg.comparisonKeyField.trim());
            }
            // Add fields needed for recordFilter evaluation (applied against parent)
            parentFieldSet.addAll(extractConditionFields(cfg.recordFilter));

            // Nested child field set
            Set<String> nestedFieldSet = new Set<String>{ 'Id', cfg.nestedChildLookupToParent };
            for (String f : nestedFieldList) {
                if (String.isNotBlank(f)) nestedFieldSet.add(f.trim());
            }
            if (String.isNotBlank(cfg.nestedComparisonKeyField)) {
                nestedFieldSet.add(cfg.nestedComparisonKeyField.trim());
            }

            // ==================================
            // EXISTING SIDE
            // ==================================
            List<SObject> existingParents = new List<SObject>();
            Map<Id, List<SObject>> existingNestedByParent = new Map<Id, List<SObject>>();

            if (existingLoanId != null) {
                String soqlExistingParent =
                    'SELECT ' + String.join(new List<String>(parentFieldSet), ',') +
                    ' FROM ' + cfg.parentObjectApiName +
                    ' WHERE ' + cfg.parentLookupToLoan + ' = :existingLoanId';
                existingParents = Database.query(soqlExistingParent);

                // Get all parent IDs
                Set<Id> existingParentIds = new Set<Id>();
                for (SObject p : existingParents) {
                    existingParentIds.add((Id)p.get('Id'));
                }

                // Query nested children for all parents
                if (!existingParentIds.isEmpty()) {
                    String soqlExistingNested =
                        'SELECT ' + String.join(new List<String>(nestedFieldSet), ',') +
                        ' FROM ' + cfg.nestedChildObjectApiName +
                        ' WHERE ' + cfg.nestedChildLookupToParent + ' IN :existingParentIds';
                    for (SObject nc : Database.query(soqlExistingNested)) {
                        Id parentId = (Id)nc.get(cfg.nestedChildLookupToParent);
                        if (!existingNestedByParent.containsKey(parentId)) {
                            existingNestedByParent.put(parentId, new List<SObject>());
                        }
                        existingNestedByParent.get(parentId).add(nc);
                    }
                }
            }

            // ==================================
            // PROPOSED SIDE
            // ==================================
            List<SObject> proposedParents = new List<SObject>();
            Map<Id, List<SObject>> proposedNestedByParent = new Map<Id, List<SObject>>();

            if (proposedLoanId != null) {
                String soqlProposedParent =
                    'SELECT ' + String.join(new List<String>(parentFieldSet), ',') +
                    ' FROM ' + cfg.parentObjectApiName +
                    ' WHERE ' + cfg.parentLookupToLoan + ' = :proposedLoanId';
                proposedParents = Database.query(soqlProposedParent);

                // Get all parent IDs
                Set<Id> proposedParentIds = new Set<Id>();
                for (SObject p : proposedParents) {
                    proposedParentIds.add((Id)p.get('Id'));
                }

                // Query nested children for all parents
                if (!proposedParentIds.isEmpty()) {
                    String soqlProposedNested =
                        'SELECT ' + String.join(new List<String>(nestedFieldSet), ',') +
                        ' FROM ' + cfg.nestedChildObjectApiName +
                        ' WHERE ' + cfg.nestedChildLookupToParent + ' IN :proposedParentIds';
                    for (SObject nc : Database.query(soqlProposedNested)) {
                        Id parentId = (Id)nc.get(cfg.nestedChildLookupToParent);
                        if (!proposedNestedByParent.containsKey(parentId)) {
                            proposedNestedByParent.put(parentId, new List<SObject>());
                        }
                        proposedNestedByParent.get(parentId).add(nc);
                    }
                }
            }

            // ==================================
            // PAIR PARENTS BY COMPARISON KEY
            // ==================================
            String parentKeyField = String.isNotBlank(cfg.comparisonKeyField)
                ? cfg.comparisonKeyField.trim()
                : 'Id';

            Map<String, SObject> existingParentByKey = new Map<String, SObject>();
            for (SObject p : existingParents) {
                // Apply recordFilter - skip records that don't pass
                if (!evaluateConditionalRules(cfg.recordFilter, p)) {
                    continue;
                }
                String k = childKey(p, parentKeyField);
                if (k != null) existingParentByKey.put(k, p);
            }

            Map<String, SObject> proposedParentByKey = new Map<String, SObject>();
            for (SObject p : proposedParents) {
                // Apply recordFilter - skip records that don't pass
                if (!evaluateConditionalRules(cfg.recordFilter, p)) {
                    continue;
                }
                String k = childKey(p, parentKeyField);
                if (k != null) proposedParentByKey.put(k, p);
            }

            Set<String> allParentKeys = new Set<String>();
            allParentKeys.addAll(existingParentByKey.keySet());
            allParentKeys.addAll(proposedParentByKey.keySet());

            // Build section
            Level3SectionDto section = new Level3SectionDto();
            section.id = cfg.id;
            section.label = cfg.label;
            section.objectApiName = cfg.parentObjectApiName;
            section.instructionalText = cfg.instructionalText;
            section.nestedChildrenLabel = cfg.nestedChildrenLabel;
            section.existingRecords = new List<ParentRecordDto>();
            section.proposedRecords = new List<ParentRecordDto>();
            section.hasDifferences = false;
            section.isVisible = evaluateConditionalRules(cfg.sectionVisibility, proposedLoan);

            String nestedKeyField = String.isNotBlank(cfg.nestedComparisonKeyField)
                ? cfg.nestedComparisonKeyField.trim()
                : 'Id';

            for (String pk : allParentKeys) {
                SObject eParent = existingParentByKey.get(pk);
                SObject pParent = proposedParentByKey.get(pk);

                Boolean parentChanged = (eParent == null || pParent == null);

                // Compare parent fields if both exist
                if (!parentChanged && eParent != null && pParent != null) {
                    for (String f : parentFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        String ev = getFieldValueFromPath(eParent, api);
                        String pv = getFieldValueFromPath(pParent, api);
                        if (ev != pv) {
                            parentChanged = true;
                            break;
                        }
                    }
                }

                // Build existing parent record
                if (eParent != null) {
                    ParentRecordDto dto = new ParentRecordDto();
                    dto.id = stringValue(eParent.get('Id'));
                    dto.isChanged = parentChanged;
                    dto.fields = new List<FieldValueDto>();

                    for (String f : parentFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(fv, cfg.parentFieldOverrides, cfg.parentObjectApiName);
                        fv.value = getFieldValueFromPath(eParent, api);
                        dto.fields.add(fv);
                    }

                    // Build nested children for this parent
                    dto.nestedChildren = buildNestedChildren(
                        existingNestedByParent.get((Id)eParent.get('Id')),
                        nestedFieldList,
                        nestedKeyField,
                        cfg.nestedChildFieldOverrides,
                        cfg.nestedChildObjectApiName
                    );

                    section.existingRecords.add(dto);
                }

                // Build proposed parent record
                if (pParent != null) {
                    ParentRecordDto dto = new ParentRecordDto();
                    dto.id = stringValue(pParent.get('Id'));
                    dto.isChanged = parentChanged;
                    dto.fields = new List<FieldValueDto>();

                    for (String f : parentFieldList) {
                        if (String.isBlank(f)) continue;
                        String api = f.trim();
                        FieldValueDto fv = new FieldValueDto();
                        fv.apiName = api;
                        applyFieldLabelAndHelp(fv, cfg.parentFieldOverrides, cfg.parentObjectApiName);
                        fv.value = getFieldValueFromPath(pParent, api);
                        dto.fields.add(fv);
                    }

                    // Build nested children for this parent
                    dto.nestedChildren = buildNestedChildren(
                        proposedNestedByParent.get((Id)pParent.get('Id')),
                        nestedFieldList,
                        nestedKeyField,
                        cfg.nestedChildFieldOverrides,
                        cfg.nestedChildObjectApiName
                    );

                    section.proposedRecords.add(dto);
                }

                if (parentChanged) section.hasDifferences = true;
            }

            sections.add(section);
        }

        return sections;
    }

    // Helper to build nested children list
    private static List<NestedChildRecordDto> buildNestedChildren(
        List<SObject> nestedRecords,
        List<String> fieldList,
        String keyField,
        Map<String, FieldOverrideConfig> overrides,
        String objectApiName
    ) {
        List<NestedChildRecordDto> result = new List<NestedChildRecordDto>();
        if (nestedRecords == null || nestedRecords.isEmpty()) return result;

        for (SObject nc : nestedRecords) {
            NestedChildRecordDto dto = new NestedChildRecordDto();
            dto.id = stringValue(nc.get('Id'));
            dto.isChanged = false; // Can be enhanced with comparison logic
            dto.fields = new List<FieldValueDto>();

            for (String f : fieldList) {
                if (String.isBlank(f)) continue;
                String api = f.trim();
                FieldValueDto fv = new FieldValueDto();
                fv.apiName = api;
                applyFieldLabelAndHelp(fv, overrides, objectApiName);
                fv.value = getFieldValueFromPath(nc, api);
                dto.fields.add(fv);
            }

            result.add(dto);
        }

        return result;
    }

    // ===============================
    // LEVEL 4 SECTION BUILDER (Collateral: Pledge → Collateral → Groups/Owners/Valuations)
    // ===============================

    private static List<Level4SectionDto> buildLevel4Sections(
        List<Level4Config> level4Configs,
        Id existingLoanId,
        Id proposedLoanId,
        SObject proposedLoan
    ) {
        List<Level4SectionDto> sections = new List<Level4SectionDto>();
        if (level4Configs == null || level4Configs.isEmpty()) return sections;

        for (Level4Config cfg : level4Configs) {
            if (cfg == null) continue;

            // Validate required config
            if (String.isBlank(cfg.pledgeObjectApiName) ||
                String.isBlank(cfg.pledgeLookupToLoan) ||
                String.isBlank(cfg.pledgeLookupToCollateral) ||
                String.isBlank(cfg.collateralObjectApiName)) {
                continue;
            }

            Level4SectionDto section = new Level4SectionDto();
            section.id = cfg.id;
            section.label = cfg.label;
            section.instructionalText = cfg.instructionalText;
            section.existingRecords = new List<Level4PledgeRecordDto>();
            section.proposedRecords = new List<Level4PledgeRecordDto>();
            section.hasDifferences = false;
            section.isVisible = evaluateConditionalRules(cfg.sectionVisibility, proposedLoan);

            if (!section.isVisible) {
                sections.add(section);
                continue;
            }

            // Parse field lists
            List<String> pledgeFieldList = splitCsv(cfg.pledgeFields);
            List<String> collateralFieldList = splitCsv(cfg.collateralFields);

            // Build field sets for pledge query
            Set<String> pledgeFieldSet = new Set<String>{ 'Id', cfg.pledgeLookupToCollateral };
            for (String f : pledgeFieldList) {
                if (String.isNotBlank(f)) pledgeFieldSet.add(f.trim());
            }
            if (String.isNotBlank(cfg.pledgeComparisonKeyField)) {
                pledgeFieldSet.add(cfg.pledgeComparisonKeyField.trim());
            }

            // Build field sets for collateral query
            Set<String> collateralFieldSet = new Set<String>{ 'Id' };
            for (String f : collateralFieldList) {
                if (String.isNotBlank(f)) collateralFieldSet.add(f.trim());
            }
            if (String.isNotBlank(cfg.collateralComparisonKeyField)) {
                collateralFieldSet.add(cfg.collateralComparisonKeyField.trim());
            }
            // Add fields needed for recordFilter evaluation (applied against collateral)
            collateralFieldSet.addAll(extractConditionFields(cfg.recordFilter));

            // ==================================
            // QUERY PLEDGES FOR BOTH LOANS (BATCHED)
            // ==================================
            List<SObject> existingPledges = new List<SObject>();
            List<SObject> proposedPledges = new List<SObject>();
            Set<Id> existingCollateralIds = new Set<Id>();
            Set<Id> proposedCollateralIds = new Set<Id>();

            // Batch both loan IDs into single query for performance
            Set<Id> loanIdsToQuery = new Set<Id>();
            if (existingLoanId != null) loanIdsToQuery.add(existingLoanId);
            if (proposedLoanId != null) loanIdsToQuery.add(proposedLoanId);

            if (!loanIdsToQuery.isEmpty()) {
                // Include the loan lookup field so we can split results
                Set<String> batchPledgeFields = new Set<String>(pledgeFieldSet);
                batchPledgeFields.add(cfg.pledgeLookupToLoan);

                String soqlPledges =
                    'SELECT ' + String.join(new List<String>(batchPledgeFields), ',') +
                    ' FROM ' + cfg.pledgeObjectApiName +
                    ' WHERE ' + cfg.pledgeLookupToLoan + ' IN :loanIdsToQuery';

                for (SObject p : Database.query(soqlPledges)) {
                    Id pledgeLoanId = (Id)p.get(cfg.pledgeLookupToLoan);
                    Id collId = (Id)p.get(cfg.pledgeLookupToCollateral);

                    if (pledgeLoanId == existingLoanId) {
                        existingPledges.add(p);
                        if (collId != null) existingCollateralIds.add(collId);
                    }
                    if (pledgeLoanId == proposedLoanId) {
                        proposedPledges.add(p);
                        if (collId != null) proposedCollateralIds.add(collId);
                    }
                }
            }

            // ==================================
            // QUERY COLLATERAL RECORDS
            // ==================================
            Set<Id> allCollateralIds = new Set<Id>();
            allCollateralIds.addAll(existingCollateralIds);
            allCollateralIds.addAll(proposedCollateralIds);

            Map<Id, SObject> collateralById = new Map<Id, SObject>();
            if (!allCollateralIds.isEmpty()) {
                String soqlCollateral =
                    'SELECT ' + String.join(new List<String>(collateralFieldSet), ',') +
                    ' FROM ' + cfg.collateralObjectApiName +
                    ' WHERE Id IN :allCollateralIds';
                for (SObject c : Database.query(soqlCollateral)) {
                    collateralById.put((Id)c.get('Id'), c);
                }
            }

            // ==================================
            // QUERY CHILD RECORDS (Owners, Groups, Valuations)
            // ==================================
            Map<Id, List<SObject>> ownersByCollateral = new Map<Id, List<SObject>>();
            Map<Id, List<SObject>> groupsByCollateral = new Map<Id, List<SObject>>();
            Map<Id, List<SObject>> valuationsByCollateral = new Map<Id, List<SObject>>();
            Map<Id, SObject> assetCollateralsById = new Map<Id, SObject>();
            Map<Id, List<SObject>> assetsByGroup = new Map<Id, List<SObject>>();
            Map<Id, List<SObject>> valuationsByAsset = new Map<Id, List<SObject>>();

            if (!allCollateralIds.isEmpty()) {
                // Query Owners
                if (cfg.owners != null && String.isNotBlank(cfg.owners.objectApiName)) {
                    ownersByCollateral = queryLevel4Children(
                        cfg.owners,
                        allCollateralIds
                    );
                }

                // Query Groups (with linked Asset Collaterals)
                // Data Model: Groups link to parent Collateral via lookupToCollateral field
                //             Groups link to Asset Collateral via nestedChildCollateralLookup field (e.g., LLC_BI__Associated_Collateral__c)
                if (cfg.groups != null && String.isNotBlank(cfg.groups.objectApiName)) {
                    // Build enhanced field set for groups query - include the asset collateral lookup
                    Map<Id, List<SObject>> rawGroups = queryLevel4ChildrenWithAssetLookup(
                        cfg.groups,
                        allCollateralIds
                    );
                    groupsByCollateral = rawGroups;

                    // Extract Asset Collateral IDs directly from the Group records
                    // Groups ARE the junction to Asset Collaterals (no separate nested child object)
                    if (String.isNotBlank(cfg.groups.nestedChildCollateralLookup)) {
                        Set<Id> assetCollateralIds = new Set<Id>();

                        for (List<SObject> grpList : rawGroups.values()) {
                            for (SObject grp : grpList) {
                                // Get the asset collateral ID from the group's lookup field
                                Id assetCollId = (Id)grp.get(cfg.groups.nestedChildCollateralLookup);
                                if (assetCollId != null) {
                                    assetCollateralIds.add(assetCollId);
                                }
                            }
                        }

                        // Query actual Asset Collateral records (LLC_BI__Collateral__c)
                        if (!assetCollateralIds.isEmpty() &&
                            String.isNotBlank(cfg.groups.nestedChildCollateralFields)) {
                            Set<String> assetCollFieldSet = new Set<String>{ 'Id' };
                            for (String f : splitCsv(cfg.groups.nestedChildCollateralFields)) {
                                if (String.isNotBlank(f)) assetCollFieldSet.add(f.trim());
                            }

                            // Query actual asset collateral records
                            String soqlAssetColls =
                                'SELECT ' + String.join(new List<String>(assetCollFieldSet), ',') +
                                ' FROM LLC_BI__Collateral__c' +
                                ' WHERE Id IN :assetCollateralIds';

                            for (SObject assetColl : Database.query(soqlAssetColls)) {
                                assetCollateralsById.put((Id)assetColl.get('Id'), assetColl);
                            }
                        }

                        // Query valuations on asset collaterals (deep nested) - if configured
                        if (!assetCollateralIds.isEmpty() &&
                            String.isNotBlank(cfg.groups.deepNestedObjectApiName) &&
                            String.isNotBlank(cfg.groups.deepNestedLookupField)) {
                            Set<String> deepFieldSet = new Set<String>{ 'Id', 'Name', cfg.groups.deepNestedLookupField };
                            if (String.isNotBlank(cfg.groups.deepNestedFields)) {
                                for (String f : splitCsv(cfg.groups.deepNestedFields)) {
                                    if (String.isNotBlank(f)) deepFieldSet.add(f.trim());
                                }
                            }

                            // Query valuations where lookup is to the ACTUAL asset collateral ID
                            String soqlDeepNested =
                                'SELECT ' + String.join(new List<String>(deepFieldSet), ',') +
                                ' FROM ' + cfg.groups.deepNestedObjectApiName +
                                ' WHERE ' + cfg.groups.deepNestedLookupField + ' IN :assetCollateralIds';

                            for (SObject deepRec : Database.query(soqlDeepNested)) {
                                Id parentAssetId = (Id)deepRec.get(cfg.groups.deepNestedLookupField);
                                if (!valuationsByAsset.containsKey(parentAssetId)) {
                                    valuationsByAsset.put(parentAssetId, new List<SObject>());
                                }
                                valuationsByAsset.get(parentAssetId).add(deepRec);
                            }
                        }
                    }
                }

                // Query Valuations (direct on collateral)
                if (cfg.valuations != null && String.isNotBlank(cfg.valuations.objectApiName)) {
                    valuationsByCollateral = queryLevel4Children(cfg.valuations, allCollateralIds);
                }
            }

            // ==================================
            // LOAD CACHED BASELINE VALUES FOR SHARED COLLATERALS
            // ==================================
            Map<Id, Map<String, Object>> cachedBaselinesByCollateralId = new Map<Id, Map<String, Object>>();
            Map<Id, Map<String, Object>> cachedBaselinesByAssetCollateralId = new Map<Id, Map<String, Object>>();
            if (cfg.enableBaselineCapture == true && proposedLoanId != null) {
                // Identify shared collateral IDs (same ID on both existing and proposed)
                Set<Id> sharedCollateralIds = new Set<Id>();
                sharedCollateralIds.addAll(existingCollateralIds);
                sharedCollateralIds.retainAll(proposedCollateralIds);

                if (!sharedCollateralIds.isEmpty()) {
                    cachedBaselinesByCollateralId = LoanMomentumCacheService.loadBaselineValues(
                        proposedLoanId,
                        'COLLATERAL',
                        sharedCollateralIds
                    );
                }

                // Load cached baselines for Asset Collaterals
                if (!assetCollateralsById.isEmpty()) {
                    cachedBaselinesByAssetCollateralId = LoanMomentumCacheService.loadBaselineValues(
                        proposedLoanId,
                        'ASSET_COLLATERAL',
                        assetCollateralsById.keySet()
                    );
                }
            }

            // ==================================
            // PAIR PLEDGES BY COLLATERAL ID (since same collateral can be linked to both loans)
            // ==================================
            String pledgeKeyField = String.isNotBlank(cfg.pledgeComparisonKeyField)
                ? cfg.pledgeComparisonKeyField.trim()
                : cfg.pledgeLookupToCollateral; // Default: use collateral ID as key

            Map<String, SObject> existingPledgeByKey = new Map<String, SObject>();
            for (SObject p : existingPledges) {
                // Apply recordFilter against collateral - skip if doesn't pass
                Id collId = (Id)p.get(cfg.pledgeLookupToCollateral);
                SObject coll = collId != null ? collateralById.get(collId) : null;
                if (coll != null && !evaluateConditionalRules(cfg.recordFilter, coll)) {
                    continue;
                }
                String k = childKey(p, pledgeKeyField);
                if (k != null) existingPledgeByKey.put(k, p);
            }

            Map<String, SObject> proposedPledgeByKey = new Map<String, SObject>();
            for (SObject p : proposedPledges) {
                // Apply recordFilter against collateral - skip if doesn't pass
                Id collId = (Id)p.get(cfg.pledgeLookupToCollateral);
                SObject coll = collId != null ? collateralById.get(collId) : null;
                if (coll != null && !evaluateConditionalRules(cfg.recordFilter, coll)) {
                    continue;
                }
                String k = childKey(p, pledgeKeyField);
                if (k != null) proposedPledgeByKey.put(k, p);
            }

            Set<String> allPledgeKeys = new Set<String>();
            allPledgeKeys.addAll(existingPledgeByKey.keySet());
            allPledgeKeys.addAll(proposedPledgeByKey.keySet());

            // ==================================
            // BUILD PLEDGE RECORDS
            // ==================================
            for (String pk : allPledgeKeys) {
                SObject ePledge = existingPledgeByKey.get(pk);
                SObject pPledge = proposedPledgeByKey.get(pk);

                Boolean pledgeChanged = (ePledge == null || pPledge == null);

                // Get collateral records
                Id eCollId = ePledge != null ? (Id)ePledge.get(cfg.pledgeLookupToCollateral) : null;
                Id pCollId = pPledge != null ? (Id)pPledge.get(cfg.pledgeLookupToCollateral) : null;

                SObject eCollateral = eCollId != null ? collateralById.get(eCollId) : null;
                SObject pCollateral = pCollId != null ? collateralById.get(pCollId) : null;

                // For shared collateral (same record linked to both), use baseline comparison
                Boolean isSharedCollateral = (eCollId != null && pCollId != null && eCollId == pCollId);

                // Build existing pledge record
                Level4PledgeRecordDto existingPledgeDto = null;
                if (ePledge != null) {
                    // For shared collateral, pass baseline values so existing side shows original values
                    Map<String, Object> existingBaseline = isSharedCollateral && eCollId != null
                        ? cachedBaselinesByCollateralId.get(eCollId)
                        : null;

                    existingPledgeDto = buildLevel4PledgeDto(
                        ePledge,
                        eCollateral,
                        pledgeFieldList,
                        collateralFieldList,
                        cfg,
                        ownersByCollateral.get(eCollId),
                        groupsByCollateral.get(eCollId),
                        valuationsByCollateral.get(eCollId),
                        assetsByGroup,
                        valuationsByAsset,
                        assetCollateralsById,
                        false,           // isProposed
                        existingBaseline, // cached baseline values to show original values
                        cachedBaselinesByAssetCollateralId // asset collateral baselines
                    );
                }

                // Build proposed pledge record
                Level4PledgeRecordDto proposedPledgeDto = null;
                if (pPledge != null) {
                    // For shared collateral, use cached baseline values for comparison
                    Map<String, Object> cachedBaseline = isSharedCollateral && pCollId != null
                        ? cachedBaselinesByCollateralId.get(pCollId)
                        : null;

                    proposedPledgeDto = buildLevel4PledgeDto(
                        pPledge,
                        pCollateral,
                        pledgeFieldList,
                        collateralFieldList,
                        cfg,
                        ownersByCollateral.get(pCollId),
                        groupsByCollateral.get(pCollId),
                        valuationsByCollateral.get(pCollId),
                        assetsByGroup,
                        valuationsByAsset,
                        assetCollateralsById,
                        true,          // isProposed
                        cachedBaseline, // cached baseline values for change detection
                        cachedBaselinesByAssetCollateralId // asset collateral baselines
                    );
                }

                // Determine if pledge has changes - includes collateral field changes
                Boolean hasCollateralChanges = (proposedPledgeDto != null && proposedPledgeDto.collateral != null && proposedPledgeDto.collateral.isChanged == true);
                Boolean finalPledgeChanged = pledgeChanged || hasCollateralChanges;

                // Set isChanged on both pledge DTOs
                if (existingPledgeDto != null) {
                    existingPledgeDto.isChanged = finalPledgeChanged;
                    section.existingRecords.add(existingPledgeDto);
                }
                if (proposedPledgeDto != null) {
                    proposedPledgeDto.isChanged = finalPledgeChanged;
                    section.proposedRecords.add(proposedPledgeDto);
                }

                if (finalPledgeChanged) section.hasDifferences = true;
            }

            sections.add(section);
        }

        return sections;
    }

    // Helper to query Level 4 child records
    private static Map<Id, List<SObject>> queryLevel4Children(
        Level4ChildConfig childCfg,
        Set<Id> parentCollateralIds
    ) {
        Map<Id, List<SObject>> result = new Map<Id, List<SObject>>();
        if (childCfg == null || String.isBlank(childCfg.objectApiName) ||
            String.isBlank(childCfg.lookupToCollateral) || parentCollateralIds.isEmpty()) {
            return result;
        }

        Set<String> fieldSet = new Set<String>{ 'Id', childCfg.lookupToCollateral };
        if (String.isNotBlank(childCfg.fields)) {
            for (String f : splitCsv(childCfg.fields)) {
                if (String.isNotBlank(f)) fieldSet.add(f.trim());
            }
        }
        if (String.isNotBlank(childCfg.comparisonKeyField)) {
            fieldSet.add(childCfg.comparisonKeyField.trim());
        }

        String soql =
            'SELECT ' + String.join(new List<String>(fieldSet), ',') +
            ' FROM ' + childCfg.objectApiName +
            ' WHERE ' + childCfg.lookupToCollateral + ' IN :parentCollateralIds';

        for (SObject rec : Database.query(soql)) {
            Id parentId = (Id)rec.get(childCfg.lookupToCollateral);
            if (!result.containsKey(parentId)) {
                result.put(parentId, new List<SObject>());
            }
            result.get(parentId).add(rec);
        }

        return result;
    }

    // Helper to query Level 4 child records with asset collateral lookup field included
    // This variant is specifically for Groups that link directly to Asset Collaterals
    private static Map<Id, List<SObject>> queryLevel4ChildrenWithAssetLookup(
        Level4ChildConfig childCfg,
        Set<Id> parentCollateralIds
    ) {
        Map<Id, List<SObject>> result = new Map<Id, List<SObject>>();
        if (childCfg == null || String.isBlank(childCfg.objectApiName) ||
            String.isBlank(childCfg.lookupToCollateral) || parentCollateralIds.isEmpty()) {
            return result;
        }

        Set<String> fieldSet = new Set<String>{ 'Id', childCfg.lookupToCollateral };
        if (String.isNotBlank(childCfg.fields)) {
            for (String f : splitCsv(childCfg.fields)) {
                if (String.isNotBlank(f)) fieldSet.add(f.trim());
            }
        }
        if (String.isNotBlank(childCfg.comparisonKeyField)) {
            fieldSet.add(childCfg.comparisonKeyField.trim());
        }

        // IMPORTANT: Include the asset collateral lookup field so we can extract asset IDs
        if (String.isNotBlank(childCfg.nestedChildCollateralLookup)) {
            fieldSet.add(childCfg.nestedChildCollateralLookup.trim());
        }

        String soql =
            'SELECT ' + String.join(new List<String>(fieldSet), ',') +
            ' FROM ' + childCfg.objectApiName +
            ' WHERE ' + childCfg.lookupToCollateral + ' IN :parentCollateralIds';

        for (SObject rec : Database.query(soql)) {
            Id parentId = (Id)rec.get(childCfg.lookupToCollateral);
            if (!result.containsKey(parentId)) {
                result.put(parentId, new List<SObject>());
            }
            result.get(parentId).add(rec);
        }

        return result;
    }

    // Helper to build Level4PledgeRecordDto
    private static Level4PledgeRecordDto buildLevel4PledgeDto(
        SObject pledge,
        SObject collateral,
        List<String> pledgeFieldList,
        List<String> collateralFieldList,
        Level4Config cfg,
        List<SObject> owners,
        List<SObject> groups,
        List<SObject> valuations,
        Map<Id, List<SObject>> assetsByGroup,
        Map<Id, List<SObject>> valuationsByAsset,
        Map<Id, SObject> assetCollateralsById,
        Boolean isProposed,
        Map<String, Object> cachedBaselineValues,
        Map<Id, Map<String, Object>> assetCollateralBaselines
    ) {
        Level4PledgeRecordDto dto = new Level4PledgeRecordDto();
        dto.id = stringValue(pledge.get('Id'));
        dto.isChanged = false;
        dto.fields = new List<Level4FieldValueDto>();

        // Build pledge fields
        for (String f : pledgeFieldList) {
            if (String.isBlank(f)) continue;
            String api = f.trim();
            Level4FieldValueDto fv = new Level4FieldValueDto();
            fv.apiName = api;
            applyLevel4FieldLabel(fv, cfg.pledgeFieldOverrides, cfg.pledgeObjectApiName);
            fv.value = getFieldValueFromPath(pledge, api);
            fv.isChanged = false;
            dto.fields.add(fv);
        }

        // Build collateral record with children
        if (collateral != null) {
            dto.collateral = buildLevel4CollateralDto(
                collateral,
                collateralFieldList,
                cfg,
                owners,
                groups,
                valuations,
                assetsByGroup,
                valuationsByAsset,
                assetCollateralsById,
                isProposed,
                cachedBaselineValues,
                assetCollateralBaselines
            );
        }

        return dto;
    }

    // Helper to build Level4CollateralRecordDto
    private static Level4CollateralRecordDto buildLevel4CollateralDto(
        SObject collateral,
        List<String> fieldList,
        Level4Config cfg,
        List<SObject> owners,
        List<SObject> groups,
        List<SObject> valuations,
        Map<Id, List<SObject>> assetsByGroup,
        Map<Id, List<SObject>> valuationsByAsset,
        Map<Id, SObject> assetCollateralsById,
        Boolean isProposed,
        Map<String, Object> cachedBaselineValues,
        Map<Id, Map<String, Object>> assetCollateralBaselines
    ) {
        Level4CollateralRecordDto dto = new Level4CollateralRecordDto();
        dto.id = stringValue(collateral.get('Id'));
        dto.isChanged = false;
        dto.fields = new List<Level4FieldValueDto>();

        // Build collateral fields with baseline comparison
        for (String f : fieldList) {
            if (String.isBlank(f)) continue;
            String api = f.trim();
            Level4FieldValueDto fv = new Level4FieldValueDto();
            fv.apiName = api;
            applyLevel4FieldLabel(fv, cfg.collateralFieldOverrides, cfg.collateralObjectApiName);

            // Note: cached keys are lowercase due to JSON serialization, so use lowercase lookup
            String apiLower = api.toLowerCase();

            if (isProposed) {
                // Proposed side: show current DB value, compare against baseline
                fv.value = getFieldValueFromPath(collateral, api);
                if (cachedBaselineValues != null && cachedBaselineValues.containsKey(apiLower)) {
                    Object baselineObj = cachedBaselineValues.get(apiLower);
                    fv.baselineValue = baselineObj != null ? String.valueOf(baselineObj) : null;
                    fv.isChanged = (fv.value != fv.baselineValue);
                    if (fv.isChanged) dto.isChanged = true;
                } else {
                    fv.isChanged = false;
                }
            } else {
                // Existing side: for shared collateral, show baseline value (original) instead of current DB value
                // Also mark as changed if baseline differs from current value (so both sides highlight)
                if (cachedBaselineValues != null && cachedBaselineValues.containsKey(apiLower)) {
                    Object baselineObj = cachedBaselineValues.get(apiLower);
                    fv.value = baselineObj != null ? String.valueOf(baselineObj) : null;
                    // Compare baseline to current DB value to determine if changed
                    String currentValue = getFieldValueFromPath(collateral, api);
                    fv.isChanged = (fv.value != currentValue);
                    if (fv.isChanged) dto.isChanged = true;
                } else {
                    fv.value = getFieldValueFromPath(collateral, api);
                    fv.isChanged = false;
                }
            }

            dto.fields.add(fv);
        }

        // Set labels from config
        dto.ownersLabel = cfg.owners != null ? cfg.owners.label : 'Owners';
        dto.groupsLabel = cfg.groups != null ? cfg.groups.label : 'Groups';
        dto.valuationsLabel = cfg.valuations != null ? cfg.valuations.label : 'Valuations';

        // Build owners
        dto.owners = buildLevel4ChildRecords(owners, cfg.owners, 'owner', null, null, null);

        // Build Asset Collaterals (flattened from Groups)
        // The Group (LLC_BI__Collateral_Group__c) is just a junction record linking Security Right to Asset Collateral
        // We display the Asset Collaterals directly (skipping the Group as an intermediate display level)
        // Hierarchy: Security Right → Asset Collaterals (via Groups) → Valuations
        dto.groups = new List<Level4ChildRecordDto>();
        if (groups != null && cfg.groups != null) {
            // Track which asset collaterals we've already added (to avoid duplicates if multiple groups link to same asset)
            Set<Id> addedAssetIds = new Set<Id>();

            for (SObject grp : groups) {
                // Get the asset collateral directly from the Group's lookup field
                Id assetCollateralId = null;
                if (String.isNotBlank(cfg.groups.nestedChildCollateralLookup)) {
                    assetCollateralId = (Id)grp.get(cfg.groups.nestedChildCollateralLookup);
                }

                // Build the Asset Collateral directly at the "groups" level (flattened hierarchy)
                if (assetCollateralId != null && !addedAssetIds.contains(assetCollateralId)) {
                    addedAssetIds.add(assetCollateralId);
                    SObject assetCollateral = assetCollateralsById.get(assetCollateralId);

                    // Get baseline for this asset collateral (if available)
                    Map<String, Object> assetBaseline = assetCollateralBaselines != null
                        ? assetCollateralBaselines.get(assetCollateralId)
                        : null;

                    Level4ChildRecordDto assetDto = new Level4ChildRecordDto();
                    assetDto.id = stringValue(assetCollateralId);
                    assetDto.recordType = 'asset';
                    assetDto.isChanged = false;
                    assetDto.childrenLabel = cfg.groups.deepNestedLabel != null ? cfg.groups.deepNestedLabel : 'Valuations';

                    // Build fields from the actual Asset Collateral record with baseline comparison
                    assetDto.fields = buildLevel4AssetCollateralFields(assetCollateral, cfg.groups, isProposed, assetBaseline);

                    // Check if any asset field changed and propagate to parent
                    for (Level4FieldValueDto afv : assetDto.fields) {
                        if (afv.isChanged == true) {
                            assetDto.isChanged = true;
                            dto.isChanged = true;
                            break;
                        }
                    }

                    // Build valuations on this Asset Collateral as children
                    List<SObject> assetValuations = valuationsByAsset.get(assetCollateralId);
                    assetDto.children = buildLevel4DeepNestedRecords(assetValuations, cfg.groups);

                    dto.groups.add(assetDto);
                }
            }
        }

        // Build direct valuations on collateral
        dto.valuations = buildLevel4ChildRecords(valuations, cfg.valuations, 'valuation', null, null, null);

        return dto;
    }

    // Helper to build Level 4 child record list
    private static List<Level4ChildRecordDto> buildLevel4ChildRecords(
        List<SObject> records,
        Level4ChildConfig childCfg,
        String recordType,
        Map<Id, List<SObject>> nestedByParent,
        Map<Id, List<SObject>> deepNestedByParent,
        Map<Id, SObject> nestedRecordsById
    ) {
        List<Level4ChildRecordDto> result = new List<Level4ChildRecordDto>();
        if (records == null || childCfg == null) return result;

        for (SObject rec : records) {
            Level4ChildRecordDto dto = new Level4ChildRecordDto();
            dto.id = stringValue(rec.get('Id'));
            dto.recordType = recordType;
            dto.isChanged = false;
            dto.fields = buildLevel4ChildFields(rec, childCfg);
            dto.children = new List<Level4ChildRecordDto>();
            result.add(dto);
        }

        return result;
    }

    // Helper to build field values for Level 4 child
    private static List<Level4FieldValueDto> buildLevel4ChildFields(SObject rec, Level4ChildConfig childCfg) {
        List<Level4FieldValueDto> fields = new List<Level4FieldValueDto>();
        if (rec == null || childCfg == null) return fields;

        List<String> fieldList = splitCsv(childCfg.fields);
        for (String f : fieldList) {
            if (String.isBlank(f)) continue;
            String api = f.trim();
            Level4FieldValueDto fv = new Level4FieldValueDto();
            fv.apiName = api;
            applyLevel4FieldLabel(fv, childCfg.fieldOverrides, childCfg.objectApiName);
            fv.value = getFieldValueFromPath(rec, api);
            fv.isChanged = false;
            fields.add(fv);
        }

        return fields;
    }

    // Helper to build nested child fields (e.g., assets under groups)
    private static List<Level4FieldValueDto> buildLevel4NestedChildFields(SObject rec, Level4ChildConfig parentCfg) {
        List<Level4FieldValueDto> fields = new List<Level4FieldValueDto>();
        if (rec == null || parentCfg == null) return fields;

        List<String> fieldList = splitCsv(parentCfg.nestedChildFields);
        for (String f : fieldList) {
            if (String.isBlank(f)) continue;
            String api = f.trim();
            Level4FieldValueDto fv = new Level4FieldValueDto();
            fv.apiName = api;
            applyLevel4FieldLabel(fv, parentCfg.nestedFieldOverrides, parentCfg.nestedChildObjectApiName);
            fv.value = getFieldValueFromPath(rec, api);
            fv.isChanged = false;
            fields.add(fv);
        }

        return fields;
    }

    // Helper to build asset fields from junction + actual asset collateral
    // This combines fields from the junction record (LLC_BI__Collateral_Group__c) and
    // the actual asset collateral record (LLC_BI__Collateral__c)
    private static List<Level4FieldValueDto> buildLevel4AssetFields(
        SObject junction,
        SObject assetCollateral,
        Level4ChildConfig parentCfg
    ) {
        List<Level4FieldValueDto> fields = new List<Level4FieldValueDto>();
        if (parentCfg == null) return fields;

        // First, add fields from the junction record (nestedChildFields)
        if (junction != null && String.isNotBlank(parentCfg.nestedChildFields)) {
            List<String> junctionFieldList = splitCsv(parentCfg.nestedChildFields);
            for (String f : junctionFieldList) {
                if (String.isBlank(f)) continue;
                String api = f.trim();
                Level4FieldValueDto fv = new Level4FieldValueDto();
                fv.apiName = api;
                applyLevel4FieldLabel(fv, parentCfg.nestedFieldOverrides, parentCfg.nestedChildObjectApiName);
                fv.value = getFieldValueFromPath(junction, api);
                fv.isChanged = false;
                fields.add(fv);
            }
        }

        // Then, add fields from the actual asset collateral record (nestedChildCollateralFields)
        if (assetCollateral != null && String.isNotBlank(parentCfg.nestedChildCollateralFields)) {
            List<String> assetCollFieldList = splitCsv(parentCfg.nestedChildCollateralFields);
            for (String f : assetCollFieldList) {
                if (String.isBlank(f)) continue;
                String api = f.trim();
                Level4FieldValueDto fv = new Level4FieldValueDto();
                fv.apiName = api;
                applyLevel4FieldLabel(fv, parentCfg.nestedChildCollateralFieldOverrides, 'LLC_BI__Collateral__c');
                fv.value = getFieldValueFromPath(assetCollateral, api);
                fv.isChanged = false;
                fields.add(fv);
            }
        }

        return fields;
    }

    // Helper to build asset collateral fields (simplified model - no separate junction)
    // In this model, the Group links directly to Asset Collateral via nestedChildCollateralLookup
    // Supports baseline comparison for shared asset collaterals
    private static List<Level4FieldValueDto> buildLevel4AssetCollateralFields(
        SObject assetCollateral,
        Level4ChildConfig parentCfg,
        Boolean isProposed,
        Map<String, Object> cachedBaselineValues
    ) {
        List<Level4FieldValueDto> fields = new List<Level4FieldValueDto>();
        if (parentCfg == null) return fields;

        // Build fields from the asset collateral record (nestedChildCollateralFields)
        if (assetCollateral != null && String.isNotBlank(parentCfg.nestedChildCollateralFields)) {
            List<String> assetCollFieldList = splitCsv(parentCfg.nestedChildCollateralFields);
            for (String f : assetCollFieldList) {
                if (String.isBlank(f)) continue;
                String api = f.trim();
                Level4FieldValueDto fv = new Level4FieldValueDto();
                fv.apiName = api;
                applyLevel4FieldLabel(fv, parentCfg.nestedChildCollateralFieldOverrides, 'LLC_BI__Collateral__c');

                // Use lowercase for baseline lookup (JSON serialization lowercases keys)
                String apiLower = api.toLowerCase();

                if (isProposed) {
                    // Proposed side: show current DB value, compare against baseline
                    fv.value = getFieldValueFromPath(assetCollateral, api);
                    if (cachedBaselineValues != null && cachedBaselineValues.containsKey(apiLower)) {
                        Object baselineObj = cachedBaselineValues.get(apiLower);
                        fv.baselineValue = baselineObj != null ? String.valueOf(baselineObj) : null;
                        fv.isChanged = (fv.value != fv.baselineValue);
                    } else {
                        fv.isChanged = false;
                    }
                } else {
                    // Existing side: for shared asset collateral, show baseline value (original)
                    // Also mark as changed if baseline differs from current value (so both sides highlight)
                    if (cachedBaselineValues != null && cachedBaselineValues.containsKey(apiLower)) {
                        Object baselineObj = cachedBaselineValues.get(apiLower);
                        fv.value = baselineObj != null ? String.valueOf(baselineObj) : null;
                        // Compare baseline to current DB value to determine if changed
                        String currentValue = getFieldValueFromPath(assetCollateral, api);
                        fv.isChanged = (fv.value != currentValue);
                    } else {
                        fv.value = getFieldValueFromPath(assetCollateral, api);
                        fv.isChanged = false;
                    }
                }

                fields.add(fv);
            }
        }

        return fields;
    }

    // Helper to build deep nested records (e.g., valuations under assets)
    private static List<Level4ChildRecordDto> buildLevel4DeepNestedRecords(List<SObject> records, Level4ChildConfig parentCfg) {
        List<Level4ChildRecordDto> result = new List<Level4ChildRecordDto>();
        if (records == null || records.isEmpty() || parentCfg == null) return result;

        List<String> fieldList = splitCsv(parentCfg.deepNestedFields);
        // If no fields configured, at least show Name field
        if (fieldList.isEmpty()) {
            fieldList.add('Name');
        }
        for (SObject rec : records) {
            Level4ChildRecordDto dto = new Level4ChildRecordDto();
            dto.id = stringValue(rec.get('Id'));
            dto.recordType = 'valuation';
            dto.isChanged = false;
            dto.fields = new List<Level4FieldValueDto>();
            dto.children = new List<Level4ChildRecordDto>();

            for (String f : fieldList) {
                if (String.isBlank(f)) continue;
                String api = f.trim();
                Level4FieldValueDto fv = new Level4FieldValueDto();
                fv.apiName = api;
                applyLevel4FieldLabel(fv, parentCfg.deepNestedFieldOverrides, parentCfg.deepNestedObjectApiName);
                fv.value = getFieldValueFromPath(rec, api);
                fv.isChanged = false;
                dto.fields.add(fv);
            }

            result.add(dto);
        }

        return result;
    }

    // Helper to apply field labels for Level 4 fields
    private static void applyLevel4FieldLabel(Level4FieldValueDto fv, Map<String, FieldOverrideConfig> overrides, String objectApiName) {
        if (fv == null) return;

        // Check overrides first
        if (overrides != null && overrides.containsKey(fv.apiName)) {
            FieldOverrideConfig ov = overrides.get(fv.apiName);
            if (ov != null) {
                fv.label = ov.label;
                fv.displayLabel = ov.label;
                fv.helpText = ov.helpText;
                return;
            }
        }

        // Fall back to cached schema describe
        if (String.isNotBlank(objectApiName) && String.isNotBlank(fv.apiName)) {
            String resolvedLabel = getFieldLabel(objectApiName, fv.apiName);
            if (String.isNotBlank(resolvedLabel)) {
                fv.label = resolvedLabel;
                fv.displayLabel = resolvedLabel;
            }
        }

        if (String.isBlank(fv.label)) {
            fv.label = fv.apiName;
            fv.displayLabel = fv.apiName;
        }
    }

    // ===============================
    // CONFIG LOADER
    // ===============================

    public static RootConfig loadConfig() {
        Loan_Momentum_Config__c cfg = [
            SELECT Id, ConfigJson__c, ConfigJson2__c
            FROM Loan_Momentum_Config__c
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        if (cfg == null || String.isBlank(cfg.ConfigJson__c)) {
            return null;
        }
        RootConfig rootCfg = (RootConfig)JSON.deserialize(cfg.ConfigJson__c, RootConfig.class);

        // Merge ConfigJson2__c if present (overflow config fields)
        if (String.isNotBlank(cfg.ConfigJson2__c)) {
            RootConfig extCfg = (RootConfig)JSON.deserialize(cfg.ConfigJson2__c, RootConfig.class);
            if (extCfg.level3 != null && !extCfg.level3.isEmpty()) {
                rootCfg.level3 = extCfg.level3;
            }
            if (extCfg.level4 != null && !extCfg.level4.isEmpty()) {
                rootCfg.level4 = extCfg.level4;
            }
            if (extCfg.childLoans != null && !extCfg.childLoans.isEmpty()) {
                rootCfg.childLoans = extCfg.childLoans;
            }
            if (extCfg.productPackageSections != null && !extCfg.productPackageSections.isEmpty()) {
                rootCfg.productPackageSections = extCfg.productPackageSections;
            }
            if (extCfg.loanSections != null && !extCfg.loanSections.isEmpty()) {
                rootCfg.loanSections = extCfg.loanSections;
            }
        }
        return rootCfg;
    }

    // ===============================
    // HELPERS
    // ===============================

    private static List<String> splitCsv(String csv) {
        List<String> out = new List<String>();
        if (String.isBlank(csv)) return out;
        for (String part : csv.split(',', -1)) {
            if (part != null && part.trim() != '') {
                out.add(part.trim());
            }
        }
        return out;
    }

    private static String stringValue(Object o) {
        return (o == null) ? '' : String.valueOf(o);
    }

    private static String formatDate(Datetime dt) {
        return dt == null ? '' : dt.date().format();
    }

    // Robust boolean check - handles Boolean, String 'true'/'false', and null
    private static Boolean isTrue(Object val) {
        if (val == null) {
            return false;
        }
        if (val instanceof Boolean) {
            return (Boolean) val;
        }
        // Handle string representations
        String strVal = String.valueOf(val).toLowerCase().trim();
        return strVal == 'true' || strVal == '1';
    }

    private static String childKey(SObject sob, String keyField) {
        if (String.isBlank(keyField) || keyField == 'Id') {
            return stringValue(sob.get('Id'));
        }
        Object v = sob.get(keyField);
        return v == null ? null : String.valueOf(v);
    }

    // -- Level 2 key helper (target comparison or fallback, same semantics as Level 1) --
    private static String level2KeyByTarget(
        SObject junction,
        SObject target,
        String targetComparisonKeyField
    ) {
        if (target != null) {
            String keyField = String.isNotBlank(targetComparisonKeyField)
                ? targetComparisonKeyField.trim()
                : 'Id';

            String key = childKey(target, keyField);
            if (key != null) {
                return key;
            }

            return stringValue(target.get('Id'));
        }

        if (junction != null) {
            return stringValue(junction.get('Id'));
        }

        return null;
    }

    // --- field value helper that understands relationship paths ---
    private static String getFieldValueFromPath(SObject sob, String fieldPath) {
        if (sob == null || String.isBlank(fieldPath)) {
            return '';
        }

        // Relationship path like "LLC_BI__Account__r.Name"
        if (fieldPath.contains('.')) {
            List<String> parts = fieldPath.split('\\.');
            if (parts.size() == 2) {
                String relName = parts[0];
                String childField = parts[1];
                SObject parent = sob.getSObject(relName);
                return parent == null ? '' : stringValue(parent.get(childField));
            }
        }

        // Simple field
        return stringValue(sob.get(fieldPath));
    }

    // ===============================
    // FIELD LABEL RESOLUTION + OVERRIDES
    // ===============================

    // Cache for field labels per object - avoids repeated Schema.describe calls
    private static Map<String, Map<String, String>> fieldLabelCache =
        new Map<String, Map<String, String>>();

    // Cache for global describe - called once per transaction
    private static Map<String, Schema.SObjectType> cachedGlobalDescribe;

    private static Map<String, Schema.SObjectType> getGlobalDescribeCache() {
        if (cachedGlobalDescribe == null) {
            cachedGlobalDescribe = Schema.getGlobalDescribe();
        }
        return cachedGlobalDescribe;
    }

    private static String getFieldLabel(String objectApiName, String fieldApiName) {
        if (String.isBlank(objectApiName) || String.isBlank(fieldApiName)) {
            return fieldApiName;
        }

        // If it's a relationship path, just show the leaf part (e.g. "Name")
        if (fieldApiName.contains('.')) {
            List<String> parts = fieldApiName.split('\\.');
            return parts.isEmpty() ? fieldApiName : parts[parts.size() - 1];
        }

        String requestedObject = objectApiName.trim();
        String requestedField = fieldApiName.trim();

        Map<String, Schema.SObjectType> globalDescribe = getGlobalDescribeCache();
        Schema.SObjectType sobType = globalDescribe.get(requestedObject);

        // Case-insensitive fallback for object
        if (sobType == null) {
            for (String key : globalDescribe.keySet()) {
                if (key != null && key.toLowerCase() == requestedObject.toLowerCase()) {
                    sobType = globalDescribe.get(key);
                    break;
                }
            }
        }

        if (sobType == null) {
            return requestedField;
        }

        String canonicalObject = sobType.getDescribe().getName();

        if (!fieldLabelCache.containsKey(canonicalObject)) {
            Schema.DescribeSObjectResult d = sobType.getDescribe();
            Map<String, Schema.SObjectField> fMap = d.fields.getMap();
            Map<String, String> labelMap = new Map<String, String>();
            for (String api : fMap.keySet()) {
                Schema.SObjectField fld = fMap.get(api);
                if (fld != null) {
                    labelMap.put(api, fld.getDescribe().getLabel());
                }
            }
            fieldLabelCache.put(canonicalObject, labelMap);
        }

        Map<String, String> labels = fieldLabelCache.get(canonicalObject);

        if (labels.containsKey(requestedField)) {
            String lbl = labels.get(requestedField);
            return String.isBlank(lbl) ? requestedField : lbl;
        }

        // Case-insensitive fallback for field
        for (String key : labels.keySet()) {
            if (key != null && key.toLowerCase() == requestedField.toLowerCase()) {
                String lbl = labels.get(key);
                return String.isBlank(lbl) ? requestedField : lbl;
            }
        }

        return requestedField;
    }

    /**
     * Applies override label/helpText if present; otherwise uses describe label.
     * This does NOT touch comparison logic – only labels/helpText.
     */
    private static void applyFieldLabelAndHelp(
        FieldValueDto dto,
        Map<String, FieldOverrideConfig> overrides,
        String objectApiName
    ) {
        if (dto == null) return;
        String apiName = dto.apiName;

        FieldOverrideConfig fo =
            (overrides != null && overrides.containsKey(apiName))
                ? overrides.get(apiName)
                : null;

        if (fo != null && !String.isBlank(fo.label)) {
            dto.label = fo.label;
        } else {
            dto.label = getFieldLabel(objectApiName, apiName);
        }

        dto.helpText = (fo != null) ? fo.helpText : null;
        dto.displayLabel = dto.label; // NEW: what LWC uses
    }

    private static void applyLoanFieldLabelAndHelp(
        LoanFieldDto dto,
        Map<String, FieldOverrideConfig> overrides,
        String loanObjectApiName
    ) {
        if (dto == null) return;
        String apiName = dto.apiName;

        FieldOverrideConfig fo =
            (overrides != null && overrides.containsKey(apiName))
                ? overrides.get(apiName)
                : null;

        if (fo != null && !String.isBlank(fo.label)) {
            dto.label = fo.label;
        } else {
            dto.label = getFieldLabel(loanObjectApiName, apiName);
        }

        dto.helpText = (fo != null) ? fo.helpText : null;
        dto.displayLabel = dto.label; // NEW: what LWC uses
    }

    // ===============================
    // BUILD LOAN FIELDS (USED ABOVE)
    // ===============================

    private static List<LoanFieldDto> buildLoanFields(
        String loanObjectApiName,
        List<String> fieldList,
        SObject existingLoan,
        SObject proposedLoan,
        Map<String, FieldOverrideConfig> overrides
    ) {
        List<LoanFieldDto> result = new List<LoanFieldDto>();
        for (String f : fieldList) {
            if (String.isBlank(f)) continue;
            String apiName = f.trim();

            LoanFieldDto dto = new LoanFieldDto();
            dto.apiName = apiName;

            // apply overrides / labels / helpText
            applyLoanFieldLabelAndHelp(dto, overrides, loanObjectApiName);

            dto.existingValue = existingLoan != null ? getFieldValueFromPath(existingLoan, apiName) : '';
            dto.proposedValue = proposedLoan != null ? getFieldValueFromPath(proposedLoan, apiName) : '';
            dto.isDifferent = (dto.existingValue != dto.proposedValue);
            result.add(dto);
        }
        return result;
    }

    // ===============================
    // BUILD LOAN SECTIONS (NEW - Step 3)
    // ===============================

    private static List<LoanSectionDto> buildLoanSections(
        List<LoanSectionConfig> loanSectionConfigs,
        String loanObjectApiName,
        SObject existingLoan,
        SObject proposedLoan
    ) {
        List<LoanSectionDto> sections = new List<LoanSectionDto>();
        if (loanSectionConfigs == null || loanSectionConfigs.isEmpty()) {
            return sections;
        }

        for (LoanSectionConfig secCfg : loanSectionConfigs) {
            if (secCfg == null) continue;

            LoanSectionDto secDto = new LoanSectionDto();
            secDto.id = secCfg.id;
            secDto.label = secCfg.label;
            secDto.instructionalText = secCfg.instructionalText;
            secDto.displayIndex = secCfg.displayIndex;
            secDto.fields = new List<LoanFieldDto>();
            secDto.hasDifferences = false;
            
            // Evaluate sectionVisibility against proposed loan (or existing if no proposed)
            SObject evalLoan = proposedLoan != null ? proposedLoan : existingLoan;
            secDto.isVisible = evaluateConditionalRules(secCfg.sectionVisibility, evalLoan);

            List<String> fieldList = splitCsv(secCfg.fields);
            Map<String, FieldOverrideConfig> overrides = secCfg.fieldOverrides;

            for (String f : fieldList) {
                if (String.isBlank(f)) continue;
                String apiName = f.trim();

                LoanFieldDto fieldDto = new LoanFieldDto();
                fieldDto.apiName = apiName;

                // Apply label/helpText overrides
                applyLoanFieldLabelAndHelp(fieldDto, overrides, loanObjectApiName);

                fieldDto.existingValue = existingLoan != null ? getFieldValueFromPath(existingLoan, apiName) : '';
                fieldDto.proposedValue = proposedLoan != null ? getFieldValueFromPath(proposedLoan, apiName) : '';
                fieldDto.isDifferent = (fieldDto.existingValue != fieldDto.proposedValue);

                if (fieldDto.isDifferent) {
                    secDto.hasDifferences = true;
                }

                secDto.fields.add(fieldDto);
            }

            sections.add(secDto);
        }

        return sections;
    }

    // ===============================
    // CONDITION EVALUATOR
    // ===============================
    
    /**
     * Evaluates a ConditionalRulesConfig against a record.
     * Returns true if the record passes the filter (should be visible).
     * Returns true if no filter is defined (show all by default).
     */
    private static Boolean evaluateConditionalRules(ConditionalRulesConfig rules, SObject record) {
        if (rules == null || rules.conditions == null || rules.conditions.isEmpty()) {
            return true; // No rules = show everything
        }

        System.debug('=== evaluateConditionalRules ===');
        System.debug('Record: ' + (record != null ? record.getSObjectType() + ' - ' + record.get('Id') : 'null'));
        System.debug('Rules logicType: ' + rules.logicType);
        System.debug('Number of conditions: ' + rules.conditions.size());

        Map<Integer, Boolean> conditionResults = new Map<Integer, Boolean>();

        for (ConditionConfig cond : rules.conditions) {
            if (cond == null || cond.id == null) continue;
            Boolean result = evaluateSingleCondition(cond, record);
            conditionResults.put(cond.id, result);
            System.debug('Condition #' + cond.id + ': fieldPath=' + cond.fieldPath + ', operator=' + cond.operator + ', value=' + cond.value + ' => RESULT: ' + result);
        }
        
        if (conditionResults.isEmpty()) {
            return true;
        }
        
        String logicType = rules.logicType;
        
        if (logicType == 'ALL' || String.isBlank(logicType)) {
            // ALL conditions must be true (AND)
            for (Boolean result : conditionResults.values()) {
                if (result == false) return false;
            }
            return true;
        } else if (logicType == 'ANY') {
            // ANY condition can be true (OR)
            for (Boolean result : conditionResults.values()) {
                if (result == true) return true;
            }
            return false;
        } else if (logicType == 'CUSTOM') {
            return evaluateCustomLogic(rules.logicExpression, conditionResults);
        }
        
        return true;
    }
    
    /**
     * Evaluates a single condition against a record.
     * Handles UPPERCASE operators from Admin UI.
     */
    private static Boolean evaluateSingleCondition(ConditionConfig cond, SObject record) {
        if (record == null) return false;

        String strValue = '';
        try {
            Object fieldValue = getConditionFieldValue(record, cond.fieldPath);
            strValue = fieldValue == null ? '' : String.valueOf(fieldValue);
        } catch (Exception e) {
            System.debug('ERROR getting field value for ' + cond.fieldPath + ': ' + e.getMessage());
            strValue = '';
        }

        String compareValue = cond.value == null ? '' : cond.value;
        String operator = cond.operator == null ? 'EQUAL' : cond.operator.toUpperCase();

        System.debug('evaluateSingleCondition: fieldPath=' + cond.fieldPath + ', actualValue="' + strValue + '", compareValue="' + compareValue + '", operator=' + operator);
        
        // Null checks first (don't need value comparison)
        if (operator == 'IS_NULL' || operator == 'ISNULL') {
            return String.isBlank(strValue);
        }
        if (operator == 'IS_NOT_NULL' || operator == 'ISNOTNULL') {
            return String.isNotBlank(strValue);
        }
        
        // Case-insensitive string comparisons
        String strLower = strValue.toLowerCase();
        String compareLower = compareValue.toLowerCase();
        
        if (operator == 'EQUAL' || operator == 'EQ') {
            return strLower == compareLower;
        }
        if (operator == 'NOT_EQUAL' || operator == 'NEQ') {
            return strLower != compareLower;
        }
        if (operator == 'CONTAINS') {
            return strLower.contains(compareLower);
        }
        if (operator == 'NOT_CONTAINS' || operator == 'NOTCONTAINS') {
            return !strLower.contains(compareLower);
        }
        if (operator == 'STARTS_WITH' || operator == 'STARTSWITH') {
            return strLower.startsWith(compareLower);
        }
        if (operator == 'ENDS_WITH' || operator == 'ENDSWITH') {
            return strLower.endsWith(compareLower);
        }
        
        // Numeric comparisons
        if (operator == 'GT' || operator == 'GTE' || operator == 'LT' || operator == 'LTE') {
            try {
                Decimal numValue = String.isBlank(strValue) ? 0 : Decimal.valueOf(strValue);
                Decimal numCompare = String.isBlank(compareValue) ? 0 : Decimal.valueOf(compareValue);
                if (operator == 'GT') return numValue > numCompare;
                if (operator == 'GTE') return numValue >= numCompare;
                if (operator == 'LT') return numValue < numCompare;
                if (operator == 'LTE') return numValue <= numCompare;
            } catch (Exception e) {
                return false;
            }
        }
        
        // Default to equality check
        return strLower == compareLower;
    }
    
    /**
     * Gets field value from a record, supporting relationship paths like "LLC_BI__Loan__r.LLC_BI__Stage__c"
     */
    private static Object getConditionFieldValue(SObject record, String fieldPath) {
        if (record == null || String.isBlank(fieldPath)) return null;
        
        // Handle relationship paths (e.g., "LLC_BI__Loan__r.LLC_BI__Stage__c")
        if (fieldPath.contains('.')) {
            List<String> parts = fieldPath.split('\\.');
            SObject current = record;
            for (Integer i = 0; i < parts.size() - 1; i++) {
                if (current == null) return null;
                try {
                    current = current.getSObject(parts[i]);
                } catch (Exception e) {
                    return null;
                }
            }
            if (current == null) return null;
            try {
                return current.get(parts[parts.size() - 1]);
            } catch (Exception e) {
                return null;
            }
        }
        
        // Simple field access
        try {
            return record.get(fieldPath);
        } catch (Exception e) {
            return null;
        }
    }
    
    /**
     * Evaluates custom logic expressions like "(1 OR 2) AND 3"
     */
    private static Boolean evaluateCustomLogic(String expression, Map<Integer, Boolean> results) {
        if (String.isBlank(expression) || results.isEmpty()) return true;
        
        String expr = expression.toUpperCase().trim();
        
        // Replace condition IDs with TRUE/FALSE
        for (Integer id : results.keySet()) {
            expr = expr.replace(String.valueOf(id), results.get(id) ? 'TRUE' : 'FALSE');
        }
        
        return evalBoolExpr(expr);
    }
    
    /**
     * Simple boolean expression evaluator supporting AND, OR, parentheses
     */
    private static Boolean evalBoolExpr(String expr) {
        expr = expr.trim();
        if (expr == 'TRUE') return true;
        if (expr == 'FALSE') return false;
        
        // Handle parentheses first (innermost to outermost)
        while (expr.contains('(')) {
            Integer start = expr.lastIndexOf('(');
            Integer endIdx = expr.indexOf(')', start);
            if (endIdx == -1) break;
            String subExpr = expr.substring(start + 1, endIdx);
            Boolean subResult = evalBoolExpr(subExpr);
            expr = expr.substring(0, start) + (subResult ? 'TRUE' : 'FALSE') + expr.substring(endIdx + 1);
        }
        
        // Handle OR (lower precedence)
        if (expr.contains(' OR ')) {
            for (String part : expr.split(' OR ')) {
                if (evalBoolExpr(part.trim())) return true;
            }
            return false;
        }
        
        // Handle AND (higher precedence)
        if (expr.contains(' AND ')) {
            for (String part : expr.split(' AND ')) {
                if (!evalBoolExpr(part.trim())) return false;
            }
            return true;
        }
        
        return expr == 'TRUE';
    }
    
    /**
     * Extracts all field paths from a ConditionalRulesConfig so they can be added to SOQL.
     */
    private static Set<String> extractConditionFields(ConditionalRulesConfig rules) {
        Set<String> fields = new Set<String>();
        if (rules == null || rules.conditions == null) return fields;
        
        for (ConditionConfig cond : rules.conditions) {
            if (cond != null && String.isNotBlank(cond.fieldPath)) {
                fields.add(cond.fieldPath);
            }
        }
        return fields;
    }
}