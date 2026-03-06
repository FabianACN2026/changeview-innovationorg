// Uses 'inherited sharing' because this service is called from both:
// - User context (LWC controllers) where sharing should be enforced
// - System context (Queueable jobs) where system access is needed
public inherited sharing class LoanMomentumCacheService {

    public static final String CACHE_TYPE_LOAN_COMPARISON = 'LOAN_COMPARISON';
    public static final String CACHE_TYPE_BASELINE_VALUES = 'BASELINE_VALUES';
    public static final String CACHE_TYPE_CHILD_LOANS = 'CHILD_LOANS';

    public static final String STATUS_READY    = 'READY';
    public static final String STATUS_BUILDING = 'BUILDING';
    public static final String STATUS_FAILED   = 'FAILED';

    // DTO for LWC status polling
    public class CacheStatusDto {
        @AuraEnabled public String   status;
        @AuraEnabled public String   errorMessage;
        @AuraEnabled public Datetime lastBuiltOn;
    }

    // ------------------------------------------------
    // KEY HELPERS
    // ------------------------------------------------

    // Product Package–level key (one row per PP)
    public static String buildLoanComparisonKey(Id productPackageId) {
        return productPackageId == null ? null : String.valueOf(productPackageId);
    }

    // Per-loan key (one row per proposed loan)
    public static String buildLoanComparisonKeyForLoan(Id proposedLoanId) {
        return proposedLoanId == null ? null : String.valueOf(proposedLoanId);
    }

    // Child loans key (one row per proposed loan with child loans)
    public static String buildChildLoansKeyForLoan(Id proposedLoanId) {
        return proposedLoanId == null ? null : String.valueOf(proposedLoanId) + '_CHILD_LOANS';
    }

    // ------------------------------------------------
    // LEGACY / PRODUCT-PACKAGE LEVEL LOAD
    // (used only by legacy code; runtime now uses per-loan list loader)
    // ------------------------------------------------
    public static Loan_Momentum_Cache__c loadLoanComparison(Id productPackageId, Datetime nowDt) {
        if (productPackageId == null) {
            return null;
        }
        if (nowDt == null) {
            nowDt = System.now();
        }

        String key = buildLoanComparisonKey(productPackageId);
        if (String.isBlank(key)) {
            return null;
        }

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Id,
                   Unique_Key__c,
                   Cache_Type__c,
                   Cache_Payload__c,
                   Expires_At__c,
                   Product_Package__c,
                   Status__c,
                   Error_Message__c,
                   Built_By_Engine_Version__c,
                   Last_Built_On__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
            LIMIT 1
        ];

        if (rows.isEmpty()) {
            return null;
        }

        Loan_Momentum_Cache__c row = rows[0];

        if (row.Expires_At__c != null && row.Expires_At__c < nowDt) {
            return null;
        }

        if (row.Status__c != null && row.Status__c != STATUS_READY) {
            return null;
        }

        return row;
    }

    // ------------------------------------------------
    // PRODUCT-PACKAGE LEVEL SAVE (status/meta row)
    // ------------------------------------------------
    public static Loan_Momentum_Cache__c saveLoanComparison(
        Id productPackageId,
        String jsonPayload,
        Datetime expiresAt,
        String engineVersion,
        String errorMessage
    ) {
        if (productPackageId == null) {
            return null;
        }

        String key = buildLoanComparisonKey(productPackageId);
        if (String.isBlank(key)) {
            return null;
        }

        Loan_Momentum_Cache__c existingRow = null;

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Id,
                   Unique_Key__c,
                   Cache_Type__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
            LIMIT 1
        ];

        if (!rows.isEmpty()) {
            existingRow = rows[0];
        }

        Loan_Momentum_Cache__c cacheRow;
        if (existingRow != null) {
            cacheRow = existingRow;
        } else {
            cacheRow = new Loan_Momentum_Cache__c();
            cacheRow.Unique_Key__c = key;
            cacheRow.Cache_Type__c = CACHE_TYPE_LOAN_COMPARISON;
        }

        cacheRow.Product_Package__c = productPackageId;
        cacheRow.Expires_At__c = expiresAt;
        cacheRow.Last_Built_On__c = System.now();
        cacheRow.Built_By_Engine_Version__c = engineVersion;

        if (String.isNotBlank(errorMessage)) {
            cacheRow.Status__c = STATUS_FAILED;
            cacheRow.Error_Message__c = errorMessage;
            cacheRow.Cache_Payload__c = null;
        } else {
            cacheRow.Status__c = STATUS_READY;
            cacheRow.Error_Message__c = null;
            cacheRow.Cache_Payload__c = jsonPayload;
        }

        upsert cacheRow;

        return cacheRow;
    }

    // ------------------------------------------------
    // PRODUCT-PACKAGE LEVEL "BUILDING" MARKER
    // (used by precompute job to drive status label)
    // ------------------------------------------------
    public static void markBuilding(Id productPackageId, String engineVersion) {
        if (productPackageId == null) {
            return;
        }
        String key = buildLoanComparisonKey(productPackageId);
        if (String.isBlank(key)) {
            return;
        }

        // CRITICAL: Delete ALL existing per-loan cache records for this PP
        // This ensures fresh data is computed, not stale cache served
        deleteAllLoanCacheForProductPackage(productPackageId);

        Loan_Momentum_Cache__c row;

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Id, Unique_Key__c, Cache_Type__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
            LIMIT 1
        ];

        if (!rows.isEmpty()) {
            row = rows[0];
        } else {
            row = new Loan_Momentum_Cache__c();
            row.Unique_Key__c = key;
            row.Cache_Type__c = CACHE_TYPE_LOAN_COMPARISON;
            row.Product_Package__c = productPackageId;
        }

        row.Status__c = STATUS_BUILDING;
        row.Built_By_Engine_Version__c = engineVersion;
        row.Last_Built_On__c = System.now();
        row.Error_Message__c = null;
        row.Cache_Payload__c = null;

        upsert row;
    }

    // ------------------------------------------------
    // DELETE ALL PER-LOAN CACHE RECORDS FOR A PP
    // Called before rebuilding to ensure fresh data
    // ------------------------------------------------
    public static void deleteAllLoanCacheForProductPackage(Id productPackageId) {
        if (productPackageId == null) {
            return;
        }

        // Get the PP-level key to exclude it from deletion
        String ppKey = buildLoanComparisonKey(productPackageId);

        List<Loan_Momentum_Cache__c> toDelete = [
            SELECT Id
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :productPackageId
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
              AND Unique_Key__c != :ppKey
        ];

        if (!toDelete.isEmpty()) {
            delete toDelete;
        }
    }

    // ------------------------------------------------
    // NEW: PER-LOAN SAVE
    // One row per proposed loan, payload = [LoanPairDto]
    // ------------------------------------------------
    public static Loan_Momentum_Cache__c saveLoanComparisonForLoan(
        Id proposedLoanId,
        Id productPackageId,
        String jsonPayload,
        Datetime expiresAt,
        String engineVersion,
        String errorMessage
    ) {
        if (proposedLoanId == null) {
            return null;
        }

        String key = buildLoanComparisonKeyForLoan(proposedLoanId);
        if (String.isBlank(key)) {
            return null;
        }

        Loan_Momentum_Cache__c existingRow = null;

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Id,
                   Unique_Key__c,
                   Cache_Type__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
            LIMIT 1
        ];

        if (!rows.isEmpty()) {
            existingRow = rows[0];
        }

        Loan_Momentum_Cache__c cacheRow;
        if (existingRow != null) {
            cacheRow = existingRow;
        } else {
            cacheRow = new Loan_Momentum_Cache__c();
            cacheRow.Unique_Key__c = key;
            cacheRow.Cache_Type__c = CACHE_TYPE_LOAN_COMPARISON;
        }

        cacheRow.Product_Package__c = productPackageId;
        cacheRow.Expires_At__c = expiresAt;
        cacheRow.Last_Built_On__c = System.now();
        cacheRow.Built_By_Engine_Version__c = engineVersion;

        if (String.isNotBlank(errorMessage)) {
            cacheRow.Status__c = STATUS_FAILED;
            cacheRow.Error_Message__c = errorMessage;
            cacheRow.Cache_Payload__c = null;
        } else {
            cacheRow.Status__c = STATUS_READY;
            cacheRow.Error_Message__c = null;
            cacheRow.Cache_Payload__c = jsonPayload;
        }

        upsert cacheRow;

        return cacheRow;
    }

    // ------------------------------------------------
    // NEW: LIST LOAN COMPARISONS FOR A PRODUCT PACKAGE
    // Used by LoanMomentumRuntimeController.getLoanPairsForProductPackage
    // Returns ONLY per-loan cache rows (excludes PP-level metadata row)
    // ------------------------------------------------
    public static List<Loan_Momentum_Cache__c> loadLoanComparisonsForProductPackage(
        Id productPackageId,
        Datetime nowDt
    ) {
        List<Loan_Momentum_Cache__c> results = new List<Loan_Momentum_Cache__c>();

        if (productPackageId == null) {
            return results;
        }
        if (nowDt == null) {
            nowDt = System.now();
        }

        // CRITICAL: Exclude the PP-level row (Unique_Key__c = PP ID)
        // The PP row contains ProductPackageDto, NOT LoanPairDto
        // Including it causes deserialization failure and cache miss
        String ppKey = buildLoanComparisonKey(productPackageId);

        results = [
            SELECT Id,
                   Unique_Key__c,
                   Cache_Type__c,
                   Cache_Payload__c,
                   Expires_At__c,
                   Product_Package__c,
                   Status__c,
                   Error_Message__c,
                   Built_By_Engine_Version__c,
                   Last_Built_On__c
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :productPackageId
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
              AND Status__c = :STATUS_READY
              AND (Expires_At__c = NULL OR Expires_At__c >= :nowDt)
              AND Unique_Key__c != :ppKey
        ];

        return results;
    }

    // ------------------------------------------------
    // NEW: status endpoint for LWC (PP-level meta row)
    // ------------------------------------------------
    @AuraEnabled(cacheable=true)
    public static CacheStatusDto getCacheStatus(Id productPackageId) {
        CacheStatusDto dto = new CacheStatusDto();
        dto.status = null;
        dto.errorMessage = null;
        dto.lastBuiltOn = null;

        if (productPackageId == null) {
            return dto;
        }

        String key = buildLoanComparisonKey(productPackageId);
        if (String.isBlank(key)) {
            return dto;
        }

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Status__c, Error_Message__c, Last_Built_On__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_LOAN_COMPARISON
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (!rows.isEmpty()) {
            Loan_Momentum_Cache__c row = rows[0];
            dto.status = row.Status__c;
            dto.errorMessage = row.Error_Message__c;
            dto.lastBuiltOn = row.Last_Built_On__c;
        }

        return dto;
    }

    // ------------------------------------------------
    // CHILD LOANS CACHE METHODS
    // Used when main loan payload is too large
    // ------------------------------------------------

    // Save child loans sections separately
    public static void saveChildLoansForLoan(
        Id proposedLoanId,
        Id productPackageId,
        String childLoansJson,
        Datetime expiresAt,
        String engineVersion
    ) {
        if (proposedLoanId == null || String.isBlank(childLoansJson)) {
            return;
        }

        String key = buildChildLoansKeyForLoan(proposedLoanId);
        if (String.isBlank(key)) {
            return;
        }

        Loan_Momentum_Cache__c cacheRow = new Loan_Momentum_Cache__c();
        cacheRow.Unique_Key__c = key;
        cacheRow.Cache_Type__c = CACHE_TYPE_CHILD_LOANS;
        cacheRow.Product_Package__c = productPackageId;
        cacheRow.Cache_Payload__c = childLoansJson;
        cacheRow.Expires_At__c = expiresAt;
        cacheRow.Last_Built_On__c = System.now();
        cacheRow.Built_By_Engine_Version__c = engineVersion;
        cacheRow.Status__c = STATUS_READY;

        upsert cacheRow Unique_Key__c;
    }

    // Load child loans sections for a specific loan
    public static String loadChildLoansForLoan(Id proposedLoanId, Datetime nowDt) {
        if (proposedLoanId == null) {
            return null;
        }
        if (nowDt == null) {
            nowDt = System.now();
        }

        String key = buildChildLoansKeyForLoan(proposedLoanId);
        if (String.isBlank(key)) {
            return null;
        }

        List<Loan_Momentum_Cache__c> rows = [
            SELECT Cache_Payload__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_CHILD_LOANS
              AND Status__c = :STATUS_READY
              AND (Expires_At__c = NULL OR Expires_At__c >= :nowDt)
            LIMIT 1
        ];

        return rows.isEmpty() ? null : rows[0].Cache_Payload__c;
    }

    // Bulk load child loans sections for multiple loans (fixes N+1 query problem)
    public static Map<Id, String> bulkLoadChildLoansForLoans(Set<Id> proposedLoanIds, Datetime nowDt) {
        Map<Id, String> result = new Map<Id, String>();

        if (proposedLoanIds == null || proposedLoanIds.isEmpty()) {
            return result;
        }
        if (nowDt == null) {
            nowDt = System.now();
        }

        // Build all keys at once
        Set<String> keys = new Set<String>();
        Map<String, Id> keyToLoanId = new Map<String, Id>();
        for (Id loanId : proposedLoanIds) {
            String key = buildChildLoansKeyForLoan(loanId);
            if (String.isNotBlank(key)) {
                keys.add(key);
                keyToLoanId.put(key, loanId);
            }
        }

        if (keys.isEmpty()) {
            return result;
        }

        // Single bulk query for all child loans
        List<Loan_Momentum_Cache__c> rows = [
            SELECT Unique_Key__c, Cache_Payload__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c IN :keys
              AND Cache_Type__c = :CACHE_TYPE_CHILD_LOANS
              AND Status__c = :STATUS_READY
              AND (Expires_At__c = NULL OR Expires_At__c >= :nowDt)
        ];

        // Map back to loan IDs
        for (Loan_Momentum_Cache__c row : rows) {
            Id loanId = keyToLoanId.get(row.Unique_Key__c);
            if (loanId != null && String.isNotBlank(row.Cache_Payload__c)) {
                result.put(loanId, row.Cache_Payload__c);
            }
        }

        return result;
    }

    // ------------------------------------------------
    // BASELINE VALUE CAPTURE METHODS
    // Used to store field values at renewal creation time
    // for shared records (same ID on existing & proposed)
    // ------------------------------------------------

    // Build key for baseline record: {ProposedLoanId}_{RecordType}_{RecordId}
    public static String buildBaselineKey(Id proposedLoanId, String recordType, Id recordId) {
        if (proposedLoanId == null || String.isBlank(recordType) || recordId == null) {
            return null;
        }
        return String.valueOf(proposedLoanId) + '_' + recordType + '_' + String.valueOf(recordId);
    }

    // Save baseline values for a single record
    // IMPORTANT: This method does NOT overwrite existing baselines.
    // Baselines should only be captured once at renewal creation time.
    public static Loan_Momentum_Cache__c saveBaselineValues(
        Id proposedLoanId,
        Id productPackageId,
        String recordType,
        Id recordId,
        Map<String, Object> fieldValues
    ) {
        String key = buildBaselineKey(proposedLoanId, recordType, recordId);
        if (String.isBlank(key)) {
            return null;
        }

        // Check for existing row - if exists, preserve original baseline
        List<Loan_Momentum_Cache__c> existing = [
            SELECT Id
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :key
              AND Cache_Type__c = :CACHE_TYPE_BASELINE_VALUES
            LIMIT 1
        ];

        // If baseline already exists, return null (don't overwrite)
        if (!existing.isEmpty()) {
            return null;
        }

        // Build JSON payload
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('fields', fieldValues);
        payload.put('capturedAt', System.now().format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));

        String jsonPayload = JSON.serialize(payload);

        Loan_Momentum_Cache__c cacheRow = new Loan_Momentum_Cache__c();
        cacheRow.Unique_Key__c = key;
        cacheRow.Cache_Type__c = CACHE_TYPE_BASELINE_VALUES;
        cacheRow.Product_Package__c = productPackageId;
        cacheRow.Cache_Payload__c = jsonPayload;
        cacheRow.Status__c = STATUS_READY;
        cacheRow.Last_Built_On__c = System.now();

        insert cacheRow;
        return cacheRow;
    }

    // Bulk save baseline values for multiple records (bulkified)
    // IMPORTANT: This method does NOT overwrite existing baselines.
    // Baselines should only be captured once at renewal creation time.
    public static void saveBaselineValuesBulk(
        Id proposedLoanId,
        Id productPackageId,
        String recordType,
        Map<Id, Map<String, Object>> fieldValuesByRecordId
    ) {
        if (proposedLoanId == null || String.isBlank(recordType) || fieldValuesByRecordId == null || fieldValuesByRecordId.isEmpty()) {
            return;
        }

        // Build keys
        Set<String> keys = new Set<String>();
        Map<String, Id> keyToRecordId = new Map<String, Id>();
        for (Id recId : fieldValuesByRecordId.keySet()) {
            String key = buildBaselineKey(proposedLoanId, recordType, recId);
            if (String.isNotBlank(key)) {
                keys.add(key);
                keyToRecordId.put(key, recId);
            }
        }

        // Find existing rows - these will be SKIPPED to preserve original baselines
        Set<String> existingKeys = new Set<String>();
        for (Loan_Momentum_Cache__c row : [
            SELECT Unique_Key__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c IN :keys
              AND Cache_Type__c = :CACHE_TYPE_BASELINE_VALUES
        ]) {
            existingKeys.add(row.Unique_Key__c);
        }

        // Build insert list - only for NEW baselines (skip existing ones)
        List<Loan_Momentum_Cache__c> toInsert = new List<Loan_Momentum_Cache__c>();
        String capturedAt = System.now().format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');

        for (String key : keys) {
            // Skip if baseline already exists - preserve original values
            if (existingKeys.contains(key)) {
                continue;
            }

            Id recId = keyToRecordId.get(key);
            Map<String, Object> fieldValues = fieldValuesByRecordId.get(recId);

            Map<String, Object> payload = new Map<String, Object>();
            payload.put('fields', fieldValues);
            payload.put('capturedAt', capturedAt);

            Loan_Momentum_Cache__c cacheRow = new Loan_Momentum_Cache__c();
            cacheRow.Unique_Key__c = key;
            cacheRow.Cache_Type__c = CACHE_TYPE_BASELINE_VALUES;
            cacheRow.Product_Package__c = productPackageId;
            cacheRow.Cache_Payload__c = JSON.serialize(payload);
            cacheRow.Status__c = STATUS_READY;
            cacheRow.Last_Built_On__c = System.now();

            toInsert.add(cacheRow);
        }

        if (!toInsert.isEmpty()) {
            insert toInsert;
        }
    }

    /**
     * FULLY BULKIFIED: Save all baselines for ALL loan pairs in a SINGLE query + SINGLE DML.
     * This method accepts a list of BaselineRecord objects containing all baselines to save.
     * Use this from PrecomputeJob to minimize SOQL queries.
     */
    public class BaselineRecord {
        public Id proposedLoanId;
        public String recordType;
        public Id recordId;
        public Map<String, Object> fieldValues;
    }

    public static void saveAllBaselinesBulk(
        Id productPackageId,
        List<BaselineRecord> baselineRecords
    ) {
        if (productPackageId == null || baselineRecords == null || baselineRecords.isEmpty()) {
            return;
        }

        // Build all keys upfront
        Set<String> allKeys = new Set<String>();
        Map<String, BaselineRecord> keyToBaseline = new Map<String, BaselineRecord>();

        for (BaselineRecord br : baselineRecords) {
            if (br.proposedLoanId != null && String.isNotBlank(br.recordType) && br.recordId != null) {
                String key = buildBaselineKey(br.proposedLoanId, br.recordType, br.recordId);
                if (String.isNotBlank(key)) {
                    allKeys.add(key);
                    keyToBaseline.put(key, br);
                }
            }
        }

        if (allKeys.isEmpty()) {
            return;
        }

        // SINGLE QUERY: Find ALL existing baselines
        Set<String> existingKeys = new Set<String>();
        for (Loan_Momentum_Cache__c row : [
            SELECT Unique_Key__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c IN :allKeys
              AND Cache_Type__c = :CACHE_TYPE_BASELINE_VALUES
        ]) {
            existingKeys.add(row.Unique_Key__c);
        }

        // Build insert list - only for NEW baselines
        List<Loan_Momentum_Cache__c> toInsert = new List<Loan_Momentum_Cache__c>();
        String capturedAt = System.now().format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');

        for (String key : allKeys) {
            if (existingKeys.contains(key)) {
                continue; // Preserve original baselines
            }

            BaselineRecord br = keyToBaseline.get(key);

            Map<String, Object> payload = new Map<String, Object>();
            payload.put('fields', br.fieldValues);
            payload.put('capturedAt', capturedAt);

            Loan_Momentum_Cache__c cacheRow = new Loan_Momentum_Cache__c();
            cacheRow.Unique_Key__c = key;
            cacheRow.Cache_Type__c = CACHE_TYPE_BASELINE_VALUES;
            cacheRow.Product_Package__c = productPackageId;
            cacheRow.Cache_Payload__c = JSON.serialize(payload);
            cacheRow.Status__c = STATUS_READY;
            cacheRow.Last_Built_On__c = System.now();

            toInsert.add(cacheRow);
        }

        // SINGLE DML: Insert all new baselines
        if (!toInsert.isEmpty()) {
            insert toInsert;
        }
    }

    // Load baseline values for multiple records (bulkified)
    // Returns Map<RecordId, Map<FieldApiName, FieldValue>>
    public static Map<Id, Map<String, Object>> loadBaselineValues(
        Id proposedLoanId,
        String recordType,
        Set<Id> recordIds
    ) {
        Map<Id, Map<String, Object>> result = new Map<Id, Map<String, Object>>();

        if (proposedLoanId == null || String.isBlank(recordType) || recordIds == null || recordIds.isEmpty()) {
            return result;
        }

        // Build keys
        Set<String> keys = new Set<String>();
        Map<String, Id> keyToRecordId = new Map<String, Id>();
        for (Id recId : recordIds) {
            String key = buildBaselineKey(proposedLoanId, recordType, recId);
            if (String.isNotBlank(key)) {
                keys.add(key);
                keyToRecordId.put(key, recId);
            }
        }

        // Query cache rows
        for (Loan_Momentum_Cache__c row : [
            SELECT Unique_Key__c, Cache_Payload__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c IN :keys
              AND Cache_Type__c = :CACHE_TYPE_BASELINE_VALUES
              AND Status__c = :STATUS_READY
        ]) {
            Id recId = keyToRecordId.get(row.Unique_Key__c);
            if (recId != null && String.isNotBlank(row.Cache_Payload__c)) {
                try {
                    Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(row.Cache_Payload__c);
                    Object fieldsObj = payload.get('fields');
                    if (fieldsObj instanceof Map<String, Object>) {
                        result.put(recId, (Map<String, Object>) fieldsObj);
                    }
                } catch (Exception e) {
                    // Skip malformed cache entries
                }
            }
        }

        return result;
    }

    // Delete baseline values for a product package (cleanup)
    public static void deleteBaselineValuesForProductPackage(Id productPackageId) {
        if (productPackageId == null) {
            return;
        }

        List<Loan_Momentum_Cache__c> toDelete = [
            SELECT Id
            FROM Loan_Momentum_Cache__c
            WHERE Product_Package__c = :productPackageId
              AND Cache_Type__c = :CACHE_TYPE_BASELINE_VALUES
        ];

        if (!toDelete.isEmpty()) {
            delete toDelete;
        }
    }
}