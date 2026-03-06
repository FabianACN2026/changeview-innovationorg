/**
 * Invocable action to capture baseline field values for shared records at renewal creation.
 * Called from Flow when LLC_BI__LoanRenewal__c is created.
 *
 * For shared records (same ID on existing and proposed loans), captures current field values
 * so that changes made after renewal creation can be detected.
 */
// Uses 'inherited sharing' because this class is called from both:
// - User context (Flow via @InvocableMethod) where sharing should be enforced
// - System context (LoanMomentumBaselineCaptureQueueable) where system access is needed
public inherited sharing class LoanMomentumBaselineCaptureAction {

    public class CaptureRequest {
        @InvocableVariable(required=true label='Proposed Loan ID')
        public Id proposedLoanId;

        @InvocableVariable(required=true label='Existing Loan ID')
        public Id existingLoanId;

        @InvocableVariable(required=true label='Product Package ID')
        public Id productPackageId;
    }

    public class CaptureResult {
        @InvocableVariable
        public Boolean success;

        @InvocableVariable
        public String message;

        @InvocableVariable
        public Integer collateralsCaptured;

        @InvocableVariable
        public Integer assetCollateralsCaptured;

        @InvocableVariable
        public Integer covenantsCaptured;
    }

    @InvocableMethod(
        label='Capture Loan Momentum Baselines'
        description='Captures baseline field values for shared records at renewal creation'
        category='Loan Momentum'
    )
    public static List<CaptureResult> captureBaselines(List<CaptureRequest> requests) {
        List<CaptureResult> results = new List<CaptureResult>();

        for (CaptureRequest req : requests) {
            CaptureResult res = new CaptureResult();
            res.success = true;
            res.collateralsCaptured = 0;
            res.assetCollateralsCaptured = 0;
            res.covenantsCaptured = 0;

            try {
                // Load configuration
                LoanMomentumRuntimeController.RootConfig cfg = LoanMomentumRuntimeController.loadConfig();
                if (cfg == null) {
                    res.success = false;
                    res.message = 'Configuration not found';
                    results.add(res);
                    continue;
                }

                // Process Level 4 (Collateral) baselines - collect ALL fields from ALL enabled sections
                if (cfg.level4 != null) {
                    Map<String, Integer> collateralResults = captureAllCollateralBaselines(req, cfg.level4);
                    res.collateralsCaptured = collateralResults.get('collaterals');
                    res.assetCollateralsCaptured = collateralResults.get('assetCollaterals');
                }

                // Process Level 2 (Covenant) baselines - collect ALL fields from ALL enabled sections
                if (cfg.level2 != null) {
                    res.covenantsCaptured = captureAllCovenantBaselines(req, cfg.level2);
                }

                res.message = 'Captured ' + res.collateralsCaptured + ' collateral(s), ' +
                              res.assetCollateralsCaptured + ' asset collateral(s), and ' +
                              res.covenantsCaptured + ' covenant(s)';

            } catch (Exception e) {
                res.success = false;
                res.message = 'Error: ' + e.getMessage();
            }

            results.add(res);
        }

        return results;
    }

    /**
     * Capture baseline values for ALL Level 4 (Collateral) sections with enableBaselineCapture=true.
     * Collects fields from ALL sections and saves them together to ensure all fields are captured.
     * Returns map with 'collaterals' and 'assetCollaterals' counts.
     */
    private static Map<String, Integer> captureAllCollateralBaselines(
        CaptureRequest req,
        List<LoanMomentumRuntimeController.Level4Config> level4Configs
    ) {
        Map<String, Integer> result = new Map<String, Integer>();
        result.put('collaterals', 0);
        result.put('assetCollaterals', 0);

        if (level4Configs == null || level4Configs.isEmpty()) {
            return result;
        }

        // Collect ALL enabled configs with same collateral object
        // Group by collateral object API name
        Map<String, List<LoanMomentumRuntimeController.Level4Config>> configsByCollateralObject =
            new Map<String, List<LoanMomentumRuntimeController.Level4Config>>();

        for (LoanMomentumRuntimeController.Level4Config cfg : level4Configs) {
            if (cfg == null || cfg.enableBaselineCapture != true) continue;
            if (String.isBlank(cfg.pledgeObjectApiName) ||
                String.isBlank(cfg.pledgeLookupToLoan) ||
                String.isBlank(cfg.pledgeLookupToCollateral) ||
                String.isBlank(cfg.collateralObjectApiName)) {
                continue;
            }

            String collObj = cfg.collateralObjectApiName;
            if (!configsByCollateralObject.containsKey(collObj)) {
                configsByCollateralObject.put(collObj, new List<LoanMomentumRuntimeController.Level4Config>());
            }
            configsByCollateralObject.get(collObj).add(cfg);
        }

        Integer totalCollateralsCaptured = 0;
        Integer totalAssetCollateralsCaptured = 0;

        // Process each collateral object type
        for (String collateralObjectApiName : configsByCollateralObject.keySet()) {
            List<LoanMomentumRuntimeController.Level4Config> configs = configsByCollateralObject.get(collateralObjectApiName);

            // Use first config for pledge queries (all should have same pledge config for same collateral)
            LoanMomentumRuntimeController.Level4Config firstCfg = configs[0];

            // Collect ALL collateral fields from ALL sections
            Set<String> allCollateralFieldSet = new Set<String>{ 'Id' };
            for (LoanMomentumRuntimeController.Level4Config cfg : configs) {
                if (String.isNotBlank(cfg.collateralFields)) {
                    for (String f : cfg.collateralFields.split(',')) {
                        if (String.isNotBlank(f)) allCollateralFieldSet.add(f.trim());
                    }
                }
            }

            // Collect ALL asset collateral fields from ALL sections
            Set<String> allAssetCollateralFieldSet = new Set<String>{ 'Id' };
            for (LoanMomentumRuntimeController.Level4Config cfg : configs) {
                if (cfg.groups != null && String.isNotBlank(cfg.groups.nestedChildCollateralFields)) {
                    for (String f : cfg.groups.nestedChildCollateralFields.split(',')) {
                        if (String.isNotBlank(f)) allAssetCollateralFieldSet.add(f.trim());
                    }
                }
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // WITH SECURITY_ENFORCED cannot be used with dynamic SOQL.
            // Query pledges for existing loan
            Set<Id> existingCollateralIds = new Set<Id>();
            String soqlExisting =
                'SELECT ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToCollateral) +
                ' FROM ' + String.escapeSingleQuotes(firstCfg.pledgeObjectApiName) +
                ' WHERE ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToLoan) + ' = :existingLoanId';
            Id existingLoanId = req.existingLoanId;

            for (SObject p : Database.query(soqlExisting)) {
                Id collId = (Id)p.get(firstCfg.pledgeLookupToCollateral);
                if (collId != null) existingCollateralIds.add(collId);
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // Query pledges for proposed loan
            Set<Id> proposedCollateralIds = new Set<Id>();
            String soqlProposed =
                'SELECT ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToCollateral) +
                ' FROM ' + String.escapeSingleQuotes(firstCfg.pledgeObjectApiName) +
                ' WHERE ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToLoan) + ' = :proposedLoanId';
            Id proposedLoanId = req.proposedLoanId;

            for (SObject p : Database.query(soqlProposed)) {
                Id collId = (Id)p.get(firstCfg.pledgeLookupToCollateral);
                if (collId != null) proposedCollateralIds.add(collId);
            }

            // Find shared collateral IDs (intersection)
            Set<Id> sharedCollateralIds = new Set<Id>();
            sharedCollateralIds.addAll(existingCollateralIds);
            sharedCollateralIds.retainAll(proposedCollateralIds);

            // Capture COLLATERAL baselines
            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            if (!sharedCollateralIds.isEmpty()) {
                String soqlCollateral =
                    'SELECT ' + String.join(new List<String>(allCollateralFieldSet), ',') +
                    ' FROM ' + String.escapeSingleQuotes(collateralObjectApiName) +
                    ' WHERE Id IN :sharedCollateralIds';

                Map<Id, Map<String, Object>> fieldValuesByCollateralId = new Map<Id, Map<String, Object>>();

                for (SObject coll : Database.query(soqlCollateral)) {
                    Id collId = (Id)coll.get('Id');
                    Map<String, Object> fieldValues = new Map<String, Object>();

                    for (String api : allCollateralFieldSet) {
                        if (api == 'Id') continue;
                        Object val = getFieldValueFromPath(coll, api);
                        fieldValues.put(api, val);
                    }

                    fieldValuesByCollateralId.put(collId, fieldValues);
                }

                if (!fieldValuesByCollateralId.isEmpty()) {
                    LoanMomentumCacheService.saveBaselineValuesBulk(
                        req.proposedLoanId,
                        req.productPackageId,
                        'COLLATERAL',
                        fieldValuesByCollateralId
                    );
                    totalCollateralsCaptured += fieldValuesByCollateralId.size();
                }
            }

            // Capture ASSET COLLATERAL baselines (if groups config exists)
            if (!sharedCollateralIds.isEmpty() && allAssetCollateralFieldSet.size() > 1) {
                // Find first config with groups defined
                LoanMomentumRuntimeController.Level4Config groupsCfg = null;
                for (LoanMomentumRuntimeController.Level4Config cfg : configs) {
                    if (cfg.groups != null &&
                        String.isNotBlank(cfg.groups.objectApiName) &&
                        String.isNotBlank(cfg.groups.lookupToCollateral) &&
                        String.isNotBlank(cfg.groups.nestedChildCollateralLookup)) {
                        groupsCfg = cfg;
                        break;
                    }
                }

                if (groupsCfg != null) {
                    // Query Groups for shared Security Rights to get Asset Collateral IDs
                    String groupLookupToParent = groupsCfg.groups.lookupToCollateral;
                    String assetCollateralLookup = groupsCfg.groups.nestedChildCollateralLookup;

                    // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
                    String soqlGroups =
                        'SELECT ' + String.escapeSingleQuotes(assetCollateralLookup) +
                        ' FROM ' + String.escapeSingleQuotes(groupsCfg.groups.objectApiName) +
                        ' WHERE ' + String.escapeSingleQuotes(groupLookupToParent) + ' IN :sharedCollateralIds';

                    Set<Id> assetCollateralIds = new Set<Id>();
                    for (SObject grp : Database.query(soqlGroups)) {
                        Id assetCollId = (Id)grp.get(assetCollateralLookup);
                        if (assetCollId != null) assetCollateralIds.add(assetCollId);
                    }

                    if (!assetCollateralIds.isEmpty()) {
                        String soqlAssetColl =
                            'SELECT ' + String.join(new List<String>(allAssetCollateralFieldSet), ',') +
                            ' FROM LLC_BI__Collateral__c' +
                            ' WHERE Id IN :assetCollateralIds';

                        Map<Id, Map<String, Object>> fieldValuesByAssetId = new Map<Id, Map<String, Object>>();

                        for (SObject assetColl : Database.query(soqlAssetColl)) {
                            Id assetId = (Id)assetColl.get('Id');
                            Map<String, Object> fieldValues = new Map<String, Object>();

                            for (String api : allAssetCollateralFieldSet) {
                                if (api == 'Id') continue;
                                Object val = getFieldValueFromPath(assetColl, api);
                                fieldValues.put(api, val);
                            }

                            fieldValuesByAssetId.put(assetId, fieldValues);
                        }

                        if (!fieldValuesByAssetId.isEmpty()) {
                            LoanMomentumCacheService.saveBaselineValuesBulk(
                                req.proposedLoanId,
                                req.productPackageId,
                                'ASSET_COLLATERAL',
                                fieldValuesByAssetId
                            );
                            totalAssetCollateralsCaptured += fieldValuesByAssetId.size();
                        }
                    }
                }
            }
        }

        result.put('collaterals', totalCollateralsCaptured);
        result.put('assetCollaterals', totalAssetCollateralsCaptured);
        return result;
    }

    /**
     * Capture baseline values for ALL Level 2 (Covenant) sections with enableBaselineCapture=true.
     * Collects fields from ALL sections and saves them together to ensure all fields are captured.
     */
    private static Integer captureAllCovenantBaselines(
        CaptureRequest req,
        List<LoanMomentumRuntimeController.Level2Config> level2Configs
    ) {
        if (level2Configs == null || level2Configs.isEmpty()) {
            return 0;
        }

        // Collect ALL enabled configs with same target object
        // Group by target object API name since different sections might target different objects
        Map<String, List<LoanMomentumRuntimeController.Level2Config>> configsByTargetObject =
            new Map<String, List<LoanMomentumRuntimeController.Level2Config>>();

        for (LoanMomentumRuntimeController.Level2Config cfg : level2Configs) {
            if (cfg == null || cfg.enableBaselineCapture != true) continue;
            if (String.isBlank(cfg.junctionObjectApiName) ||
                String.isBlank(cfg.junctionLookupToLoan) ||
                String.isBlank(cfg.junctionLookupToTarget) ||
                String.isBlank(cfg.targetObjectApiName)) {
                continue;
            }

            String targetObj = cfg.targetObjectApiName;
            if (!configsByTargetObject.containsKey(targetObj)) {
                configsByTargetObject.put(targetObj, new List<LoanMomentumRuntimeController.Level2Config>());
            }
            configsByTargetObject.get(targetObj).add(cfg);
        }

        Integer totalCaptured = 0;

        // Process each target object type
        for (String targetObjectApiName : configsByTargetObject.keySet()) {
            List<LoanMomentumRuntimeController.Level2Config> configs = configsByTargetObject.get(targetObjectApiName);

            // Use first config for junction queries (all should have same junction for same target)
            LoanMomentumRuntimeController.Level2Config firstCfg = configs[0];

            // Collect ALL fields from ALL sections targeting this object
            Set<String> allFieldSet = new Set<String>{ 'Id' };
            for (LoanMomentumRuntimeController.Level2Config cfg : configs) {
                if (String.isNotBlank(cfg.targetFields)) {
                    for (String f : cfg.targetFields.split(',')) {
                        if (String.isNotBlank(f)) allFieldSet.add(f.trim());
                    }
                }
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // Query junctions for existing loan
            Set<Id> existingTargetIds = new Set<Id>();
            String soqlExisting =
                'SELECT ' + String.escapeSingleQuotes(firstCfg.junctionLookupToTarget) +
                ' FROM ' + String.escapeSingleQuotes(firstCfg.junctionObjectApiName) +
                ' WHERE ' + String.escapeSingleQuotes(firstCfg.junctionLookupToLoan) + ' = :existingLoanId';
            Id existingLoanId = req.existingLoanId;

            for (SObject j : Database.query(soqlExisting)) {
                Id targetId = (Id)j.get(firstCfg.junctionLookupToTarget);
                if (targetId != null) existingTargetIds.add(targetId);
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // Query junctions for proposed loan
            Set<Id> proposedTargetIds = new Set<Id>();
            String soqlProposed =
                'SELECT ' + String.escapeSingleQuotes(firstCfg.junctionLookupToTarget) +
                ' FROM ' + String.escapeSingleQuotes(firstCfg.junctionObjectApiName) +
                ' WHERE ' + String.escapeSingleQuotes(firstCfg.junctionLookupToLoan) + ' = :proposedLoanId';
            Id proposedLoanId = req.proposedLoanId;

            for (SObject j : Database.query(soqlProposed)) {
                Id targetId = (Id)j.get(firstCfg.junctionLookupToTarget);
                if (targetId != null) proposedTargetIds.add(targetId);
            }

            // Find shared target IDs (intersection)
            Set<Id> sharedTargetIds = new Set<Id>();
            sharedTargetIds.addAll(existingTargetIds);
            sharedTargetIds.retainAll(proposedTargetIds);

            if (sharedTargetIds.isEmpty()) {
                continue;
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // Query current target values with ALL fields from ALL sections
            String soqlTarget =
                'SELECT ' + String.join(new List<String>(allFieldSet), ',') +
                ' FROM ' + String.escapeSingleQuotes(targetObjectApiName) +
                ' WHERE Id IN :sharedTargetIds';

            Map<Id, Map<String, Object>> fieldValuesByTargetId = new Map<Id, Map<String, Object>>();

            for (SObject target : Database.query(soqlTarget)) {
                Id targetId = (Id)target.get('Id');
                Map<String, Object> fieldValues = new Map<String, Object>();

                for (String api : allFieldSet) {
                    if (api == 'Id') continue;
                    Object val = getFieldValueFromPath(target, api);
                    fieldValues.put(api, val);
                }

                fieldValuesByTargetId.put(targetId, fieldValues);
            }

            // Save to cache
            if (!fieldValuesByTargetId.isEmpty()) {
                LoanMomentumCacheService.saveBaselineValuesBulk(
                    req.proposedLoanId,
                    req.productPackageId,
                    'COVENANT',
                    fieldValuesByTargetId
                );
                totalCaptured += fieldValuesByTargetId.size();
            }
        }

        return totalCaptured;
    }

    /**
     * Helper to get field value supporting relationship paths (e.g., LLC_BI__Account__r.Name)
     */
    private static Object getFieldValueFromPath(SObject record, String fieldPath) {
        if (record == null || String.isBlank(fieldPath)) {
            return null;
        }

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
}
