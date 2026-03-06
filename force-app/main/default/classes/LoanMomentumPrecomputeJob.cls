// Uses 'without sharing' because this Queueable job runs in system context
// to precompute cache data for all loans regardless of user sharing rules.
public without sharing class LoanMomentumPrecomputeJob implements Queueable {

    // Bump this when you change the engine behaviour in future
    public static final String ENGINE_VERSION = '1.0.0';

    // BATCH SIZE: Number of loans to process per Queueable execution
    // Keeps SOQL well under 100 limit (each loan uses ~10-15 queries)
    private static final Integer BATCH_SIZE = 5;

    private Id productPackageId;
    private Integer batchOffset;  // Which batch we're on (0, 5, 10, ...)
    private List<Id> allProposedLoanIds;  // Full list of loan IDs to process

    // Constructor for initial call (starts at batch 0)
    public LoanMomentumPrecomputeJob(Id productPackageId) {
        this.productPackageId = productPackageId;
        this.batchOffset = 0;
        this.allProposedLoanIds = null;  // Will be populated in execute()
    }

    // Constructor for chained calls (continues from specified batch)
    public LoanMomentumPrecomputeJob(Id productPackageId, Integer batchOffset, List<Id> allProposedLoanIds) {
        this.productPackageId = productPackageId;
        this.batchOffset = batchOffset;
        this.allProposedLoanIds = allProposedLoanIds;
    }

    public void execute(QueueableContext context) {
        if (productPackageId == null) {
            return;
        }

        try {
            // 1) Load config JSON (only needed once, but fast enough to repeat)
            // FLS not enforced here because this runs in system context for async cache building
            Loan_Momentum_Config__c cfgRec = [
                SELECT Id, ConfigJson__c, ConfigJson2__c
                FROM Loan_Momentum_Config__c
                LIMIT 1
            ];

            if (cfgRec == null || String.isBlank(cfgRec.ConfigJson__c)) {
                LoanMomentumCacheService.saveLoanComparison(
                    productPackageId,
                    null,
                    System.now().addHours(1),
                    ENGINE_VERSION,
                    'Loan Momentum config is missing or ConfigJson__c is blank.'
                );
                return;
            }

            LoanMomentumRuntimeController.RootConfig rootCfg =
                (LoanMomentumRuntimeController.RootConfig)JSON.deserialize(
                    cfgRec.ConfigJson__c,
                    LoanMomentumRuntimeController.RootConfig.class
                );

            // Merge ConfigJson2__c if present (contains level3, level4, childLoans)
            if (String.isNotBlank(cfgRec.ConfigJson2__c)) {
                LoanMomentumRuntimeController.RootConfig extCfg =
                    (LoanMomentumRuntimeController.RootConfig)JSON.deserialize(
                        cfgRec.ConfigJson2__c,
                        LoanMomentumRuntimeController.RootConfig.class
                    );
                if (extCfg.level3 != null && !extCfg.level3.isEmpty()) {
                    rootCfg.level3 = extCfg.level3;
                }
                if (extCfg.level4 != null && !extCfg.level4.isEmpty()) {
                    rootCfg.level4 = extCfg.level4;
                }
                if (extCfg.childLoans != null && !extCfg.childLoans.isEmpty()) {
                    rootCfg.childLoans = extCfg.childLoans;
                }
            }

            // 2) FIRST BATCH ONLY: Mark as BUILDING, get all loan IDs, capture baselines, build PP data
            if (batchOffset == 0) {
                LoanMomentumCacheService.markBuilding(productPackageId, ENGINE_VERSION);

                // Get all proposed loan IDs for this Product Package
                allProposedLoanIds = getProposedLoanIds(rootCfg, productPackageId);

                if (allProposedLoanIds == null || allProposedLoanIds.isEmpty()) {
                    // No loans - just save PP data and finish
                    LoanMomentumRuntimeController.ProductPackageDto ppDto =
                        LoanMomentumRuntimeController.buildProductPackageDtoForCache(rootCfg, productPackageId);
                    String ppPayload = (ppDto != null) ? JSON.serialize(ppDto) : null;
                    LoanMomentumCacheService.saveLoanComparison(
                        productPackageId,
                        ppPayload,
                        System.now().addDays(1),
                        ENGINE_VERSION,
                        null
                    );
                    return;
                }

                // Capture baselines for ALL loans in one bulkified pass (uses ~10 queries total)
                captureBaselinesForAllLoans(rootCfg, productPackageId, allProposedLoanIds);

                // Build and save PP-level data (fields, sections, related records)
                LoanMomentumRuntimeController.ProductPackageDto ppDto =
                    LoanMomentumRuntimeController.buildProductPackageDtoForCache(rootCfg, productPackageId);
                String ppPayload = (ppDto != null) ? JSON.serialize(ppDto) : null;

                System.debug('PrecomputeJob: Starting batched processing for ' +
                    allProposedLoanIds.size() + ' loans in batches of ' + BATCH_SIZE);
            }

            // 3) Process current batch of loans
            Integer startIdx = batchOffset;
            Integer endIdx = Math.min(batchOffset + BATCH_SIZE, allProposedLoanIds.size());

            if (startIdx >= allProposedLoanIds.size()) {
                // All batches complete - finalize PP status
                finalizePpStatus(rootCfg, productPackageId);
                return;
            }

            List<Id> batchLoanIds = new List<Id>();
            for (Integer i = startIdx; i < endIdx; i++) {
                batchLoanIds.add(allProposedLoanIds[i]);
            }

            System.debug('PrecomputeJob: Processing batch ' + (batchOffset / BATCH_SIZE + 1) +
                ' - loans ' + (startIdx + 1) + ' to ' + endIdx + ' of ' + allProposedLoanIds.size());

            // Process this batch using computeLoanPairsForBatch (limited loan set)
            List<LoanMomentumRuntimeController.LoanPairDto> pairs =
                LoanMomentumRuntimeController.computeLoanPairsForBatch(
                    rootCfg,
                    productPackageId,
                    batchLoanIds
                );

            // Save each loan's cache
            Datetime expiresAt = System.now().addDays(1);
            for (LoanMomentumRuntimeController.LoanPairDto pair : pairs) {
                if (pair == null || pair.proposedLoanId == null) {
                    continue;
                }
                try {
                    List<LoanMomentumRuntimeController.LoanPairDto> wrapper =
                        new List<LoanMomentumRuntimeController.LoanPairDto>{ pair };
                    String payload = JSON.serialize(wrapper);

                    // Check payload size - if > 130KB, strip child loans and save separately
                    if (payload.length() > 130000) {
                        System.debug('Payload too large (' + payload.length() + ' chars) for loan ' + pair.proposedLoanId + ' - stripping child loans');

                        // Save child loans separately if they exist
                        if (pair.childLoansSections != null && !pair.childLoansSections.isEmpty()) {
                            String childLoansPayload = JSON.serialize(pair.childLoansSections);
                            System.debug('Child loans payload size: ' + childLoansPayload.length());

                            // Save in separate cache record
                            LoanMomentumCacheService.saveChildLoansForLoan(
                                pair.proposedLoanId,
                                productPackageId,
                                childLoansPayload,
                                expiresAt,
                                ENGINE_VERSION
                            );
                            System.debug('Child loans saved to separate cache record');
                        }

                        // Remove child loans from main payload
                        pair.childLoansSections = null;
                        payload = JSON.serialize(wrapper);
                        System.debug('Reduced payload size: ' + payload.length());
                    }

                    LoanMomentumCacheService.saveLoanComparisonForLoan(
                        pair.proposedLoanId,
                        productPackageId,
                        payload,
                        expiresAt,
                        ENGINE_VERSION,
                        null
                    );
                } catch (Exception perLoanEx) {
                    System.debug('Error saving loan cache: ' + perLoanEx.getMessage());
                    LoanMomentumCacheService.saveLoanComparisonForLoan(
                        pair.proposedLoanId,
                        productPackageId,
                        null,
                        System.now().addHours(1),
                        ENGINE_VERSION,
                        perLoanEx.getMessage()
                    );
                }
            }

            // 4) Chain to next batch if more loans remain
            Integer nextBatchOffset = batchOffset + BATCH_SIZE;
            if (nextBatchOffset < allProposedLoanIds.size()) {
                System.enqueueJob(new LoanMomentumPrecomputeJob(
                    productPackageId,
                    nextBatchOffset,
                    allProposedLoanIds
                ));
                System.debug('PrecomputeJob: Chained to next batch starting at index ' + nextBatchOffset);
            } else {
                // All batches complete - finalize
                finalizePpStatus(rootCfg, productPackageId);
                System.debug('PrecomputeJob: All batches complete. Total loans processed: ' + allProposedLoanIds.size());
            }

        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'PrecomputeJob: Error - ' + ex.getMessage() + '\n' + ex.getStackTraceString());
            LoanMomentumCacheService.saveLoanComparison(
                productPackageId,
                null,
                System.now().addHours(1),
                ENGINE_VERSION,
                ex.getMessage()
            );
        }
    }

    /**
     * Get all proposed loan IDs for a Product Package (lightweight query)
     */
    private List<Id> getProposedLoanIds(LoanMomentumRuntimeController.RootConfig cfg, Id ppId) {
        List<Id> loanIds = new List<Id>();

        // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
        // FLS not enforced here because this runs in system context for async cache building.
        String soql = 'SELECT Id FROM ' + String.escapeSingleQuotes(cfg.loan.objectApiName) +
            ' WHERE ' + String.escapeSingleQuotes(cfg.loan.lookupToProductPackage) + ' = :ppId';

        for (SObject sob : Database.query(soql)) {
            loanIds.add((Id)sob.get('Id'));
        }

        return loanIds;
    }

    /**
     * Finalize PP status after all batches complete
     */
    private void finalizePpStatus(LoanMomentumRuntimeController.RootConfig rootCfg, Id ppId) {
        LoanMomentumRuntimeController.ProductPackageDto ppDto =
            LoanMomentumRuntimeController.buildProductPackageDtoForCache(rootCfg, ppId);
        String ppPayload = (ppDto != null) ? JSON.serialize(ppDto) : null;

        LoanMomentumCacheService.saveLoanComparison(
            ppId,
            ppPayload,
            System.now().addDays(1),
            ENGINE_VERSION,
            null
        );
        System.debug('PrecomputeJob: PP cache finalized for ' + ppId);
    }

    /**
     * Capture baseline values for ALL loans in one bulkified pass.
     * This runs ONCE at the start, before batch processing begins.
     */
    private void captureBaselinesForAllLoans(
        LoanMomentumRuntimeController.RootConfig rootCfg,
        Id ppId,
        List<Id> proposedLoanIds
    ) {
        if (proposedLoanIds == null || proposedLoanIds.isEmpty() || rootCfg == null) {
            return;
        }

        try {
            // Get existing loan IDs via LoanRenewal junction
            Set<Id> proposedIdSet = new Set<Id>(proposedLoanIds);
            Map<Id, Id> proposedToExisting = new Map<Id, Id>();
            Set<Id> allExistingLoanIds = new Set<Id>();

            // FLS not enforced here because this runs in system context for async cache building
            for (LLC_BI__LoanRenewal__c lr : [
                SELECT LLC_BI__RenewalLoanId__c, LLC_BI__ParentLoanId__c
                FROM LLC_BI__LoanRenewal__c
                WHERE LLC_BI__RenewalLoanId__c IN :proposedIdSet
            ]) {
                if (lr.LLC_BI__ParentLoanId__c != null) {
                    proposedToExisting.put(lr.LLC_BI__RenewalLoanId__c, lr.LLC_BI__ParentLoanId__c);
                    allExistingLoanIds.add(lr.LLC_BI__ParentLoanId__c);
                }
            }

            if (proposedToExisting.isEmpty()) {
                System.debug('PrecomputeJob: No loan renewals found - skipping baseline capture');
                return;
            }

            // Collect ALL baselines across all record types into a single list
            List<LoanMomentumCacheService.BaselineRecord> allBaselines =
                new List<LoanMomentumCacheService.BaselineRecord>();

            // Process Level 4 (Collateral) baselines - BULKIFIED
            // Collect ALL fields from ALL enabled sections targeting same object
            if (rootCfg.level4 != null) {
                allBaselines.addAll(collectAllCollateralBaselines(rootCfg.level4, proposedIdSet, allExistingLoanIds, proposedToExisting));
                allBaselines.addAll(collectAllAssetCollateralBaselines(rootCfg.level4, proposedIdSet, allExistingLoanIds, proposedToExisting));
            }

            // Process Level 2 (Covenant) baselines - BULKIFIED
            // Collect ALL fields from ALL enabled sections targeting same object
            if (rootCfg.level2 != null) {
                allBaselines.addAll(collectAllCovenantBaselines(rootCfg.level2, proposedIdSet, allExistingLoanIds, proposedToExisting));
            }

            // SINGLE DML: Save all baselines at once
            if (!allBaselines.isEmpty()) {
                LoanMomentumCacheService.saveAllBaselinesBulk(ppId, allBaselines);
                System.debug('PrecomputeJob: Saved ' + allBaselines.size() + ' baselines for ' +
                    proposedToExisting.size() + ' loan pairs');
            } else {
                System.debug('PrecomputeJob: No shared records found requiring baseline capture');
            }

        } catch (Exception e) {
            // Don't fail the whole job if baseline capture fails
            System.debug(LoggingLevel.ERROR, 'PrecomputeJob: Baseline capture failed - ' + e.getMessage());
        }
    }

    /**
     * BULKIFIED: Collect collateral baselines for ALL loan pairs, merging fields from ALL enabled Level4 sections.
     * Groups sections by collateral object and collects ALL fields from ALL sections.
     */
    private List<LoanMomentumCacheService.BaselineRecord> collectAllCollateralBaselines(
        List<LoanMomentumRuntimeController.Level4Config> level4Configs,
        Set<Id> allProposedLoanIds,
        Set<Id> allExistingLoanIds,
        Map<Id, Id> proposedToExisting
    ) {
        List<LoanMomentumCacheService.BaselineRecord> results =
            new List<LoanMomentumCacheService.BaselineRecord>();

        if (level4Configs == null || level4Configs.isEmpty()) {
            return results;
        }

        // Group configs by collateral object, collecting ALL fields from ALL enabled sections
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

        // Process each collateral object type (collecting ALL fields from ALL sections)
        for (String collateralObjectApiName : configsByCollateralObject.keySet()) {
            List<LoanMomentumRuntimeController.Level4Config> configs = configsByCollateralObject.get(collateralObjectApiName);

            // Use first config for pledge queries (all should have same pledge for same collateral)
            LoanMomentumRuntimeController.Level4Config firstCfg = configs[0];

            // Collect ALL fields from ALL sections targeting this object
            Set<String> allFieldSet = new Set<String>{ 'Id' };
            for (LoanMomentumRuntimeController.Level4Config cfg : configs) {
                if (String.isNotBlank(cfg.collateralFields)) {
                    for (String f : cfg.collateralFields.split(',')) {
                        if (String.isNotBlank(f)) allFieldSet.add(f.trim());
                    }
                }
            }

            Set<Id> allLoanIds = new Set<Id>();
            allLoanIds.addAll(allProposedLoanIds);
            allLoanIds.addAll(allExistingLoanIds);

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // FLS not enforced here because this runs in system context for async cache building.
            String soqlPledges =
                'SELECT ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToLoan) + ', ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToCollateral) +
                ' FROM ' + String.escapeSingleQuotes(firstCfg.pledgeObjectApiName) +
                ' WHERE ' + String.escapeSingleQuotes(firstCfg.pledgeLookupToLoan) + ' IN :allLoanIds';

            Map<Id, Set<Id>> collateralsByLoan = new Map<Id, Set<Id>>();
            Set<Id> allCollateralIds = new Set<Id>();

            for (SObject p : Database.query(soqlPledges)) {
                Id loanId = (Id)p.get(firstCfg.pledgeLookupToLoan);
                Id collId = (Id)p.get(firstCfg.pledgeLookupToCollateral);
                if (loanId != null && collId != null) {
                    if (!collateralsByLoan.containsKey(loanId)) {
                        collateralsByLoan.put(loanId, new Set<Id>());
                    }
                    collateralsByLoan.get(loanId).add(collId);
                    allCollateralIds.add(collId);
                }
            }

            if (allCollateralIds.isEmpty()) {
                continue;
            }

            Map<Id, Set<Id>> sharedCollateralsByProposedLoan = new Map<Id, Set<Id>>();
            Set<Id> allSharedCollateralIds = new Set<Id>();

            for (Id proposedLoanId : proposedToExisting.keySet()) {
                Id existingLoanId = proposedToExisting.get(proposedLoanId);
                Set<Id> proposedColls = collateralsByLoan.get(proposedLoanId);
                Set<Id> existingColls = collateralsByLoan.get(existingLoanId);

                if (proposedColls != null && existingColls != null) {
                    Set<Id> shared = new Set<Id>(proposedColls);
                    shared.retainAll(existingColls);
                    if (!shared.isEmpty()) {
                        sharedCollateralsByProposedLoan.put(proposedLoanId, shared);
                        allSharedCollateralIds.addAll(shared);
                    }
                }
            }

            if (allSharedCollateralIds.isEmpty()) {
                continue;
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // Query with ALL fields from ALL sections
            String soqlCollateral =
                'SELECT ' + String.join(new List<String>(allFieldSet), ',') +
                ' FROM ' + String.escapeSingleQuotes(collateralObjectApiName) +
                ' WHERE Id IN :allSharedCollateralIds';

            Map<Id, Map<String, Object>> fieldValuesByCollateralId = new Map<Id, Map<String, Object>>();

            for (SObject coll : Database.query(soqlCollateral)) {
                Id collId = (Id)coll.get('Id');
                Map<String, Object> fieldValues = new Map<String, Object>();

                for (String api : allFieldSet) {
                    if (api == 'Id') continue;
                    Object val = getFieldValueFromPath(coll, api);
                    fieldValues.put(api, val);
                }
                fieldValuesByCollateralId.put(collId, fieldValues);
            }

            for (Id proposedLoanId : sharedCollateralsByProposedLoan.keySet()) {
                Set<Id> sharedColls = sharedCollateralsByProposedLoan.get(proposedLoanId);

                for (Id collId : sharedColls) {
                    if (fieldValuesByCollateralId.containsKey(collId)) {
                        LoanMomentumCacheService.BaselineRecord br =
                            new LoanMomentumCacheService.BaselineRecord();
                        br.proposedLoanId = proposedLoanId;
                        br.recordType = 'COLLATERAL';
                        br.recordId = collId;
                        br.fieldValues = fieldValuesByCollateralId.get(collId);
                        results.add(br);
                    }
                }
            }
        }

        return results;
    }

    /**
     * BULKIFIED: Collect asset collateral baselines for ALL loan pairs, merging fields from ALL enabled Level4 sections.
     * Groups sections by asset collateral config and collects ALL fields from ALL sections.
     */
    private List<LoanMomentumCacheService.BaselineRecord> collectAllAssetCollateralBaselines(
        List<LoanMomentumRuntimeController.Level4Config> level4Configs,
        Set<Id> allProposedLoanIds,
        Set<Id> allExistingLoanIds,
        Map<Id, Id> proposedToExisting
    ) {
        List<LoanMomentumCacheService.BaselineRecord> results =
            new List<LoanMomentumCacheService.BaselineRecord>();

        if (level4Configs == null || level4Configs.isEmpty()) {
            return results;
        }

        // Collect ALL asset collateral fields from ALL enabled sections
        Set<String> allAssetFieldSet = new Set<String>{ 'Id' };
        LoanMomentumRuntimeController.Level4Config firstValidCfg = null;

        for (LoanMomentumRuntimeController.Level4Config cfg : level4Configs) {
            if (cfg == null || cfg.enableBaselineCapture != true) continue;
            if (cfg.groups == null ||
                String.isBlank(cfg.groups.objectApiName) ||
                String.isBlank(cfg.groups.lookupToCollateral) ||
                String.isBlank(cfg.groups.nestedChildCollateralLookup) ||
                String.isBlank(cfg.groups.nestedChildCollateralFields) ||
                String.isBlank(cfg.pledgeObjectApiName) ||
                String.isBlank(cfg.pledgeLookupToLoan) ||
                String.isBlank(cfg.pledgeLookupToCollateral)) {
                continue;
            }

            if (firstValidCfg == null) {
                firstValidCfg = cfg;
            }

            // Collect fields from this config
            for (String f : cfg.groups.nestedChildCollateralFields.split(',')) {
                if (String.isNotBlank(f)) allAssetFieldSet.add(f.trim());
            }
        }

        if (firstValidCfg == null) {
            return results;
        }

        Set<Id> allLoanIds = new Set<Id>();
        allLoanIds.addAll(allProposedLoanIds);
        allLoanIds.addAll(allExistingLoanIds);

        // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
        // FLS not enforced here because this runs in system context for async cache building.
        String soqlPledges =
            'SELECT ' + String.escapeSingleQuotes(firstValidCfg.pledgeLookupToLoan) + ', ' + String.escapeSingleQuotes(firstValidCfg.pledgeLookupToCollateral) +
            ' FROM ' + String.escapeSingleQuotes(firstValidCfg.pledgeObjectApiName) +
            ' WHERE ' + String.escapeSingleQuotes(firstValidCfg.pledgeLookupToLoan) + ' IN :allLoanIds';

        Map<Id, Set<Id>> securityRightsByLoan = new Map<Id, Set<Id>>();
        Set<Id> allSecurityRightIds = new Set<Id>();

        for (SObject p : Database.query(soqlPledges)) {
            Id loanId = (Id)p.get(firstValidCfg.pledgeLookupToLoan);
            Id collId = (Id)p.get(firstValidCfg.pledgeLookupToCollateral);
            if (loanId != null && collId != null) {
                if (!securityRightsByLoan.containsKey(loanId)) {
                    securityRightsByLoan.put(loanId, new Set<Id>());
                }
                securityRightsByLoan.get(loanId).add(collId);
                allSecurityRightIds.add(collId);
            }
        }

        if (allSecurityRightIds.isEmpty()) {
            return results;
        }

        Map<Id, Set<Id>> sharedSecurityRightsByProposedLoan = new Map<Id, Set<Id>>();
        Set<Id> allSharedSecurityRightIds = new Set<Id>();

        for (Id proposedLoanId : proposedToExisting.keySet()) {
            Id existingLoanId = proposedToExisting.get(proposedLoanId);
            Set<Id> proposedSRs = securityRightsByLoan.get(proposedLoanId);
            Set<Id> existingSRs = securityRightsByLoan.get(existingLoanId);

            if (proposedSRs != null && existingSRs != null) {
                Set<Id> shared = new Set<Id>(proposedSRs);
                shared.retainAll(existingSRs);
                if (!shared.isEmpty()) {
                    sharedSecurityRightsByProposedLoan.put(proposedLoanId, shared);
                    allSharedSecurityRightIds.addAll(shared);
                }
            }
        }

        if (allSharedSecurityRightIds.isEmpty()) {
            return results;
        }

        String groupLookupToParent = firstValidCfg.groups.lookupToCollateral;
        String assetCollateralLookup = firstValidCfg.groups.nestedChildCollateralLookup;

        // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
        String soqlGroups =
            'SELECT ' + String.escapeSingleQuotes(groupLookupToParent) + ', ' + String.escapeSingleQuotes(assetCollateralLookup) +
            ' FROM ' + String.escapeSingleQuotes(firstValidCfg.groups.objectApiName) +
            ' WHERE ' + String.escapeSingleQuotes(groupLookupToParent) + ' IN :allSharedSecurityRightIds';

        Map<Id, Set<Id>> assetCollateralsBySecurityRight = new Map<Id, Set<Id>>();
        Set<Id> allAssetCollateralIds = new Set<Id>();

        for (SObject grp : Database.query(soqlGroups)) {
            Id srId = (Id)grp.get(groupLookupToParent);
            Id assetCollId = (Id)grp.get(assetCollateralLookup);
            if (srId != null && assetCollId != null) {
                if (!assetCollateralsBySecurityRight.containsKey(srId)) {
                    assetCollateralsBySecurityRight.put(srId, new Set<Id>());
                }
                assetCollateralsBySecurityRight.get(srId).add(assetCollId);
                allAssetCollateralIds.add(assetCollId);
            }
        }

        if (allAssetCollateralIds.isEmpty()) {
            return results;
        }

        // Query with ALL fields from ALL sections
        String soqlAssetColl =
            'SELECT ' + String.join(new List<String>(allAssetFieldSet), ',') +
            ' FROM LLC_BI__Collateral__c' +
            ' WHERE Id IN :allAssetCollateralIds';

        Map<Id, Map<String, Object>> fieldValuesByAssetId = new Map<Id, Map<String, Object>>();

        for (SObject assetColl : Database.query(soqlAssetColl)) {
            Id assetId = (Id)assetColl.get('Id');
            Map<String, Object> fieldValues = new Map<String, Object>();

            for (String api : allAssetFieldSet) {
                if (api == 'Id') continue;
                Object val = getFieldValueFromPath(assetColl, api);
                fieldValues.put(api, val);
            }
            fieldValuesByAssetId.put(assetId, fieldValues);
        }

        for (Id proposedLoanId : sharedSecurityRightsByProposedLoan.keySet()) {
            Set<Id> sharedSRs = sharedSecurityRightsByProposedLoan.get(proposedLoanId);

            for (Id srId : sharedSRs) {
                Set<Id> assetColls = assetCollateralsBySecurityRight.get(srId);
                if (assetColls != null) {
                    for (Id assetId : assetColls) {
                        if (fieldValuesByAssetId.containsKey(assetId)) {
                            LoanMomentumCacheService.BaselineRecord br =
                                new LoanMomentumCacheService.BaselineRecord();
                            br.proposedLoanId = proposedLoanId;
                            br.recordType = 'ASSET_COLLATERAL';
                            br.recordId = assetId;
                            br.fieldValues = fieldValuesByAssetId.get(assetId);
                            results.add(br);
                        }
                    }
                }
            }
        }

        return results;
    }

    /**
     * BULKIFIED: Collect covenant baselines for ALL loan pairs, merging fields from ALL enabled Level2 sections.
     * Groups sections by target object and collects ALL fields from ALL sections targeting the same object.
     */
    private List<LoanMomentumCacheService.BaselineRecord> collectAllCovenantBaselines(
        List<LoanMomentumRuntimeController.Level2Config> level2Configs,
        Set<Id> allProposedLoanIds,
        Set<Id> allExistingLoanIds,
        Map<Id, Id> proposedToExisting
    ) {
        List<LoanMomentumCacheService.BaselineRecord> results =
            new List<LoanMomentumCacheService.BaselineRecord>();

        if (level2Configs == null || level2Configs.isEmpty()) {
            return results;
        }

        // Group configs by target object, collecting ALL fields from ALL enabled sections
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

        // Process each target object type (collecting ALL fields from ALL sections)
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

            Set<Id> allLoanIds = new Set<Id>();
            allLoanIds.addAll(allProposedLoanIds);
            allLoanIds.addAll(allExistingLoanIds);

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // FLS not enforced here because this runs in system context for async cache building.
            String soqlJunctions =
                'SELECT ' + String.escapeSingleQuotes(firstCfg.junctionLookupToLoan) + ', ' + String.escapeSingleQuotes(firstCfg.junctionLookupToTarget) +
                ' FROM ' + String.escapeSingleQuotes(firstCfg.junctionObjectApiName) +
                ' WHERE ' + String.escapeSingleQuotes(firstCfg.junctionLookupToLoan) + ' IN :allLoanIds';

            Map<Id, Set<Id>> targetsByLoan = new Map<Id, Set<Id>>();
            Set<Id> allTargetIds = new Set<Id>();

            for (SObject j : Database.query(soqlJunctions)) {
                Id loanId = (Id)j.get(firstCfg.junctionLookupToLoan);
                Id targetId = (Id)j.get(firstCfg.junctionLookupToTarget);
                if (loanId != null && targetId != null) {
                    if (!targetsByLoan.containsKey(loanId)) {
                        targetsByLoan.put(loanId, new Set<Id>());
                    }
                    targetsByLoan.get(loanId).add(targetId);
                    allTargetIds.add(targetId);
                }
            }

            if (allTargetIds.isEmpty()) {
                continue;
            }

            Map<Id, Set<Id>> sharedTargetsByProposedLoan = new Map<Id, Set<Id>>();
            Set<Id> allSharedTargetIds = new Set<Id>();

            for (Id proposedLoanId : proposedToExisting.keySet()) {
                Id existingLoanId = proposedToExisting.get(proposedLoanId);
                Set<Id> proposedTargets = targetsByLoan.get(proposedLoanId);
                Set<Id> existingTargets = targetsByLoan.get(existingLoanId);

                if (proposedTargets != null && existingTargets != null) {
                    Set<Id> shared = new Set<Id>(proposedTargets);
                    shared.retainAll(existingTargets);
                    if (!shared.isEmpty()) {
                        sharedTargetsByProposedLoan.put(proposedLoanId, shared);
                        allSharedTargetIds.addAll(shared);
                    }
                }
            }

            if (allSharedTargetIds.isEmpty()) {
                continue;
            }

            // Dynamic SOQL: field/object names come from admin-controlled config, not user input.
            // Query with ALL fields from ALL sections
            String soqlTarget =
                'SELECT ' + String.join(new List<String>(allFieldSet), ',') +
                ' FROM ' + String.escapeSingleQuotes(targetObjectApiName) +
                ' WHERE Id IN :allSharedTargetIds';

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

            for (Id proposedLoanId : sharedTargetsByProposedLoan.keySet()) {
                Set<Id> sharedTargets = sharedTargetsByProposedLoan.get(proposedLoanId);

                for (Id targetId : sharedTargets) {
                    if (fieldValuesByTargetId.containsKey(targetId)) {
                        LoanMomentumCacheService.BaselineRecord br =
                            new LoanMomentumCacheService.BaselineRecord();
                        br.proposedLoanId = proposedLoanId;
                        br.recordType = 'COVENANT';
                        br.recordId = targetId;
                        br.fieldValues = fieldValuesByTargetId.get(targetId);
                        results.add(br);
                    }
                }
            }
        }

        return results;
    }

    /**
     * Helper to get field value supporting relationship paths
     */
    private Object getFieldValueFromPath(SObject record, String fieldPath) {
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

    // Convenience helper if you want to enqueue directly from Apex
    public static void enqueue(Id productPackageId) {
        if (productPackageId == null) return;
        System.enqueueJob(new LoanMomentumPrecomputeJob(productPackageId));
    }
}
