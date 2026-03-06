/**
 * @description AI Service for analyzing Product Package data using OpenAI or Azure OpenAI
 * Handles data preparation, chunking, and AI API calls
 * Supports multiple LLM providers configured via AI_Configuration__c
 */
public with sharing class LoanMomentumAIService {

    // Constants
    private static final String OPENAI_ENDPOINT = 'https://api.openai.com/v1/chat/completions';
    private static final String AZURE_API_VERSION = '2024-02-15-preview';
    private static final Integer MAX_CHUNK_SIZE = 15000; // Safe token limit for context
    private static final Integer TIMEOUT_MS = 120000; // 2 minutes

    // Provider constants
    private static final String PROVIDER_OPENAI = 'OpenAI';
    private static final String PROVIDER_AZURE_OPENAI = 'Azure OpenAI';

    // Token limit thresholds for auto-switching data formats
    // OpenAI standard: 30K TPM limit - need aggressive optimization
    private static final Integer OPENAI_LARGE_PORTFOLIO_THRESHOLD = 10; // Switch to compact at 10+ loans
    private static final Integer OPENAI_VERY_LARGE_PORTFOLIO_THRESHOLD = 25; // Use summary at 25+ loans (reduced for reliability)
    // Azure OpenAI enterprise: typically 120K+ TPM - can handle larger portfolios
    // Optimized for 50 loan support without hitting limits
    private static final Integer AZURE_LARGE_PORTFOLIO_THRESHOLD = 25; // Switch to compact at 25+ loans
    private static final Integer AZURE_VERY_LARGE_PORTFOLIO_THRESHOLD = 50; // Use summary at 50+ loans

    /**
     * Main method to analyze Product Package with AI
     */
    @AuraEnabled
    public static AnalysisResult analyzeProductPackage(Id productPackageId, Id templateId) {
        AnalysisResult result = new AnalysisResult();

        if (productPackageId == null) {
            result.success = false;
            result.errorMessage = 'Product Package ID is required.';
            return result;
        }
        if (templateId == null) {
            result.success = false;
            result.errorMessage = 'Template ID is required.';
            return result;
        }

        try {
            // 1. Get template
            AI_Prompt_Template__c template = getTemplate(templateId);
            if (template == null) {
                result.success = false;
                result.errorMessage = 'Template not found';
                return result;
            }

            // 2. Get provider configuration
            ProviderConfig providerConfig = getProviderConfig();
            if (providerConfig == null || String.isBlank(providerConfig.apiKey)) {
                result.success = false;
                result.errorMessage = 'AI API key not configured. Please configure in AI Setup.';
                return result;
            }

            // Validate Azure-specific config if Azure OpenAI is selected
            if (providerConfig.provider == PROVIDER_AZURE_OPENAI) {
                if (String.isBlank(providerConfig.azureEndpoint) || String.isBlank(providerConfig.azureDeploymentName)) {
                    result.success = false;
                    result.errorMessage = 'Azure OpenAI requires Endpoint URL and Deployment Name. Please configure in AI Setup.';
                    return result;
                }
            }

            // 3. Prepare data and get metadata for prompt placeholders
            PreparedData preparedData = prepareProductPackageDataWithMetadata(productPackageId, template.Data_Detail_Level__c);

            // 3b. Auto-optimize data format for large portfolios to prevent token limit errors
            // Use provider-aware thresholds (Azure has higher limits than OpenAI)
            Integer largeThreshold = providerConfig.provider == PROVIDER_AZURE_OPENAI
                ? AZURE_LARGE_PORTFOLIO_THRESHOLD
                : OPENAI_LARGE_PORTFOLIO_THRESHOLD;

            String requestedLevel = template.Data_Detail_Level__c;
            if (requestedLevel == 'FULL' && preparedData.loanCount >= largeThreshold) {
                // Re-prepare with compact format for large portfolios
                preparedData.dataContext = extractCompactData(preparedData.dataContext);
                System.debug('Template Analysis: Auto-downgraded to COMPACT format for large portfolio (' + preparedData.loanCount + ' loans, threshold: ' + largeThreshold + ')');
            }

            // 4. Build prompts - replace ALL placeholder formats
            String systemPrompt = template.System_Prompt__c;
            String userPrompt = template.User_Prompt__c;

            // Replace {{PRODUCT_PACKAGE_DATA}} format (legacy)
            userPrompt = userPrompt.replace('{{PRODUCT_PACKAGE_DATA}}', preparedData.dataContext);

            // Replace {placeholder} format (pre-built templates)
            userPrompt = userPrompt.replace('{totalLoans}', String.valueOf(preparedData.loanCount));
            userPrompt = userPrompt.replace('{productPackageName}', preparedData.productPackageName);
            userPrompt = userPrompt.replace('{totalExposure}', preparedData.totalExposure);
            userPrompt = userPrompt.replace('{loansList}', preparedData.dataContext);

            // 5. Call AI provider
            OpenAIResponse aiResponse = callAIProvider(providerConfig, template, systemPrompt, userPrompt);

            // 6. Save analysis result
            AI_Analysis_Result__c analysisRecord = saveAnalysisResult(
                productPackageId,
                templateId,
                aiResponse
            );

            // 7. Build response - check if AI call actually succeeded
            if (aiResponse.success) {
                result.success = true;
                result.analysisId = analysisRecord.Id;
                result.content = aiResponse.content;
                result.tokensUsed = aiResponse.tokensUsed;
                result.cost = aiResponse.cost;
            } else {
                result.success = false;
                result.analysisId = analysisRecord.Id;
                result.errorMessage = aiResponse.errorMessage;
            }

        } catch (AuraHandledException e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            System.debug(LoggingLevel.ERROR, 'AI Analysis Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
        } catch (System.QueryException e) {
            result.success = false;
            result.errorMessage = 'Insufficient field-level permissions. Contact your administrator.';
            System.debug(LoggingLevel.ERROR, 'AI Analysis FLS Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
        } catch (Exception e) {
            result.success = false;
            result.errorMessage = 'Analysis failed: ' + e.getMessage();
            System.debug(LoggingLevel.ERROR, 'AI Analysis Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
        }

        return result;
    }

    /**
     * Get template by ID
     */
    private static AI_Prompt_Template__c getTemplate(Id templateId) {
        List<AI_Prompt_Template__c> templates = [
            SELECT Id, Name, Template_Type__c, Model__c, Max_Tokens__c,
                   Temperature__c, Response_Format__c, Data_Detail_Level__c,
                   System_Prompt__c, User_Prompt__c, Expected_Cost_Per_Call__c
            FROM AI_Prompt_Template__c
            WHERE Id = :templateId
              AND Active__c = true
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        return templates.isEmpty() ? null : templates[0];
    }

    /**
     * Get API key from configuration (legacy method for backward compatibility)
     */
    private static String getAPIKey() {
        ProviderConfig config = getProviderConfig();
        return config != null ? config.apiKey : null;
    }

    /**
     * Get full provider configuration including provider type and Azure settings
     * Cached for the duration of the transaction to avoid duplicate SOQL
     */
    private static ProviderConfig cachedProviderConfig;
    private static Boolean providerConfigQueried = false;

    private static ProviderConfig getProviderConfig() {
        if (providerConfigQueried) {
            return cachedProviderConfig;
        }

        providerConfigQueried = true;

        try {
            List<AI_Configuration__c> configs = [
                SELECT API_Key__c, Provider__c, Azure_Endpoint__c, Azure_Deployment_Name__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (configs.isEmpty()) {
                cachedProviderConfig = null;
                return null;
            }

            AI_Configuration__c config = configs[0];
            ProviderConfig providerConfig = new ProviderConfig();
            providerConfig.apiKey = config.API_Key__c;
            providerConfig.provider = String.isNotBlank(config.Provider__c) ? config.Provider__c : PROVIDER_OPENAI;
            providerConfig.azureEndpoint = config.Azure_Endpoint__c;
            providerConfig.azureDeploymentName = config.Azure_Deployment_Name__c;

            cachedProviderConfig = providerConfig;
            return providerConfig;
        } catch (Exception e) {
            System.debug('Error retrieving provider config: ' + e.getMessage());
            cachedProviderConfig = null;
            return null;
        }
    }

    /**
     * Prepare Product Package data for analysis using cached comparison data
     * Returns PreparedData with context string AND metadata for prompt placeholders
     * Uses LoanMomentumCacheService.loadLoanComparisonsForProductPackage to get current cache records
     * NOTE: Cache stores ONE record per proposed loan + ONE record for Product Package data.
     */
    private static PreparedData prepareProductPackageDataWithMetadata(Id productPackageId, String detailLevel) {
        PreparedData result = new PreparedData();

        // Get Product Package name
        List<LLC_BI__Product_Package__c> ppList = [
            SELECT Id, Name
            FROM LLC_BI__Product_Package__c
            WHERE Id = :productPackageId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        result.productPackageName = ppList.isEmpty() ? 'Unknown Package' : ppList[0].Name;

        // Use the existing cache service method for LOAN caches (excludes PP row by design)
        List<Loan_Momentum_Cache__c> loanCaches = LoanMomentumCacheService.loadLoanComparisonsForProductPackage(
            productPackageId,
            System.now()
        );

        if (loanCaches.isEmpty()) {
            throw new AuraHandledException('No cached comparison data found for this package. Please build the comparison first.');
        }

        // CRITICAL: Query the PP cache record SEPARATELY - loadLoanComparisonsForProductPackage excludes it!
        // The PP row has Unique_Key__c = productPackageId and contains the ProductPackageDto
        String ppKey = String.valueOf(productPackageId);
        Loan_Momentum_Cache__c ppCacheRecord = null;

        List<Loan_Momentum_Cache__c> ppCacheRows = [
            SELECT Id, Unique_Key__c, Cache_Type__c, Cache_Payload__c, Status__c
            FROM Loan_Momentum_Cache__c
            WHERE Unique_Key__c = :ppKey
              AND Cache_Type__c = 'LOAN_COMPARISON'
              AND Status__c = 'READY'
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (!ppCacheRows.isEmpty()) {
            ppCacheRecord = ppCacheRows[0];
            System.debug('AI Analysis: Found PP cache record with key: ' + ppCacheRecord.Unique_Key__c + ', payload length: ' +
                (String.isNotBlank(ppCacheRecord.Cache_Payload__c) ? ppCacheRecord.Cache_Payload__c.length() : 0));
        } else {
            System.debug('AI Analysis: No PP cache record found for key: ' + ppKey);
        }

        System.debug('AI Analysis: Found ' + loanCaches.size() + ' per-loan cache records and ' +
            (ppCacheRecord != null ? '1' : '0') + ' PP cache record for Product Package ' + productPackageId);

        // Parse Product Package data if available
        Map<String, Object> productPackageData = null;
        if (ppCacheRecord != null && String.isNotBlank(ppCacheRecord.Cache_Payload__c)) {
            try {
                productPackageData = (Map<String, Object>) JSON.deserializeUntyped(ppCacheRecord.Cache_Payload__c);
                Integer fieldsCount = productPackageData.containsKey('fields') ?
                    ((List<Object>)productPackageData.get('fields')).size() : 0;
                Integer sectionsCount = productPackageData.containsKey('sections') ?
                    ((List<Object>)productPackageData.get('sections')).size() : 0;
                System.debug('AI Analysis: Successfully loaded Product Package data - Name: ' +
                    productPackageData.get('name') + ', Fields: ' + fieldsCount + ', Sections: ' + sectionsCount);
            } catch (Exception e) {
                System.debug('Error parsing Product Package cache payload: ' + e.getMessage());
            }
        } else {
            System.debug('AI Analysis: No PP cache record or empty payload. ppCacheRecord=' +
                (ppCacheRecord != null) + ', hasPayload=' +
                (ppCacheRecord != null && String.isNotBlank(ppCacheRecord.Cache_Payload__c)));
        }

        // Aggregate all loan pair data into a single array
        List<Object> allLoanPairs = new List<Object>();
        Decimal totalExposureAmount = 0;

        for (Loan_Momentum_Cache__c cache : loanCaches) {
            if (String.isNotBlank(cache.Cache_Payload__c)) {
                try {
                    // Each cache record contains a List<LoanPairDto> (wrapped in array)
                    List<Object> loanPairs = (List<Object>) JSON.deserializeUntyped(cache.Cache_Payload__c);
                    if (loanPairs != null && !loanPairs.isEmpty()) {
                        allLoanPairs.addAll(loanPairs);

                        // Try to extract exposure from loan data for total calculation
                        for (Object pairObj : loanPairs) {
                            Map<String, Object> pair = (Map<String, Object>) pairObj;
                            // Try common field names for loan amount
                            Object amount = pair.get('proposedAmount');
                            if (amount == null) amount = pair.get('loanAmount');
                            if (amount == null) amount = pair.get('amount');
                            if (amount != null) {
                                try {
                                    totalExposureAmount += Decimal.valueOf(String.valueOf(amount));
                                } catch (Exception ex) {
                                    // Ignore parsing errors
                                }
                            }
                        }
                    }
                } catch (Exception e) {
                    System.debug('Error parsing cache payload: ' + e.getMessage());
                    // Continue processing other records
                }
            }
        }

        if (allLoanPairs.isEmpty()) {
            throw new AuraHandledException('Cache payload is empty. Please rebuild the comparison data.');
        }

        // Set metadata
        result.loanCount = allLoanPairs.size();
        result.totalExposure = totalExposureAmount > 0
            ? '$' + totalExposureAmount.setScale(2).format()
            : 'Not available';

        System.debug('AI Analysis: Aggregated ' + result.loanCount + ' loan pairs, total exposure: ' + result.totalExposure);

        // Build complete context with Product Package + Loans
        Map<String, Object> completeContext = new Map<String, Object>();

        // Add Product Package data if available
        if (productPackageData != null) {
            completeContext.put('productPackage', productPackageData);
        }

        // Add loan pairs
        completeContext.put('loanPairs', allLoanPairs);

        // Convert to JSON string
        String aggregatedPayload = JSON.serializePretty(completeContext);

        // Process based on detail level
        if (detailLevel == 'SUMMARY') {
            result.dataContext = extractSummaryData(aggregatedPayload);
        } else if (detailLevel == 'STRUCTURED') {
            result.dataContext = extractStructuredData(aggregatedPayload);
        } else {
            // FULL - Return the complete aggregated data
            result.dataContext = aggregatedPayload;
        }

        return result;
    }

    /**
     * Extract summary-level data from cache payload
     * Now handles new structure with productPackage and loanPairs
     * Includes child loan (Limit/Sub-Limit) counts in the summary
     */
    private static String extractSummaryData(String cachePayload) {
        try {
            Map<String, Object> fullData = (Map<String, Object>) JSON.deserializeUntyped(cachePayload);
            Map<String, Object> summaryData = new Map<String, Object>();

            summaryData.put('detail_level', 'summary');

            // Extract Product Package summary if available
            if (fullData.containsKey('productPackage')) {
                Map<String, Object> pp = (Map<String, Object>) fullData.get('productPackage');
                Map<String, Object> ppSummary = new Map<String, Object>();
                ppSummary.put('name', pp.get('name'));
                ppSummary.put('sections_count', pp.containsKey('sections') ? ((List<Object>)pp.get('sections')).size() : 0);
                ppSummary.put('fields_count', pp.containsKey('fields') ? ((List<Object>)pp.get('fields')).size() : 0);
                summaryData.put('productPackage', ppSummary);
            }

            // Extract loan pairs
            List<Object> loanPairs = fullData.containsKey('loanPairs')
                ? (List<Object>) fullData.get('loanPairs')
                : new List<Object>();

            summaryData.put('total_loan_pairs', loanPairs.size());

            // Count loans with differences, child loans, and levels
            Integer loansWithDifferences = 0;
            Integer totalChildLoans = 0;
            Integer loansWithChildLoans = 0;
            Integer loansWithLevel1Sections = 0;
            Integer totalLevel1Sections = 0;
            Integer loansWithLevel3Sections = 0;
            Integer totalLevel3Sections = 0;
            Integer loansWithLevel4Sections = 0;
            Integer totalLevel4Sections = 0;

            for (Object pairObj : loanPairs) {
                Map<String, Object> pair = (Map<String, Object>) pairObj;
                if (pair.containsKey('hasDifferences') && (Boolean) pair.get('hasDifferences')) {
                    loansWithDifferences++;
                }
                // Count child loans (Limits/Sub-Limits)
                if (pair.containsKey('childLoansSections')) {
                    List<Object> childLoans = (List<Object>) pair.get('childLoansSections');
                    if (childLoans != null && !childLoans.isEmpty()) {
                        loansWithChildLoans++;
                        totalChildLoans += childLoans.size();
                    }
                }
                // Count Level 1 sections (includes Level 1 + Level 2)
                if (pair.containsKey('level1Sections')) {
                    List<Object> level1Secs = (List<Object>) pair.get('level1Sections');
                    if (level1Secs != null && !level1Secs.isEmpty()) {
                        loansWithLevel1Sections++;
                        totalLevel1Sections += level1Secs.size();
                    }
                }
                // Count Level 3 sections (parent + nested children)
                if (pair.containsKey('level3Sections')) {
                    List<Object> level3Secs = (List<Object>) pair.get('level3Sections');
                    if (level3Secs != null && !level3Secs.isEmpty()) {
                        loansWithLevel3Sections++;
                        totalLevel3Sections += level3Secs.size();
                    }
                }
                // Count Level 4 sections (Collateral: Pledge → Collateral → Owners/Groups/Valuations)
                if (pair.containsKey('level4Sections')) {
                    List<Object> level4Secs = (List<Object>) pair.get('level4Sections');
                    if (level4Secs != null && !level4Secs.isEmpty()) {
                        loansWithLevel4Sections++;
                        totalLevel4Sections += level4Secs.size();
                    }
                }
            }

            summaryData.put('loans_with_differences', loansWithDifferences);
            summaryData.put('loans_without_differences', (loanPairs.size() - loansWithDifferences));
            summaryData.put('loans_with_child_loans', loansWithChildLoans);
            summaryData.put('total_child_loans', totalChildLoans);
            summaryData.put('loans_with_level1_sections', loansWithLevel1Sections);
            summaryData.put('total_level1_sections', totalLevel1Sections);
            summaryData.put('loans_with_level3_sections', loansWithLevel3Sections);
            summaryData.put('total_level3_sections', totalLevel3Sections);
            summaryData.put('loans_with_level4_sections', loansWithLevel4Sections);
            summaryData.put('total_level4_sections', totalLevel4Sections);

            return JSON.serializePretty(summaryData);
        } catch (Exception e) {
            // If parsing fails, return original payload
            System.debug('Error extracting summary data: ' + e.getMessage());
            return cachePayload;
        }
    }

    /**
     * Extract compact data specifically optimized for chat - minimal tokens while preserving key info
     * This format is ~10x smaller than FULL and ~3x smaller than STRUCTURED
     * Used for chat when portfolio has many loans to stay within token limits
     * Now handles new structure with productPackage and loanPairs
     */
    private static String extractCompactData(String cachePayload) {
        try {
            Map<String, Object> fullData = (Map<String, Object>) JSON.deserializeUntyped(cachePayload);
            Map<String, Object> compactResult = new Map<String, Object>();

            // Include compact Product Package data
            if (fullData.containsKey('productPackage')) {
                Map<String, Object> pp = (Map<String, Object>) fullData.get('productPackage');
                Map<String, Object> compactPP = new Map<String, Object>();
                compactPP.put('name', pp.get('name'));

                // Include PP fields in compact form
                if (pp.containsKey('fields')) {
                    List<Object> ppFields = (List<Object>) pp.get('fields');
                    List<Map<String, Object>> compactFields = new List<Map<String, Object>>();
                    for (Object fieldObj : ppFields) {
                        Map<String, Object> field = (Map<String, Object>) fieldObj;
                        Map<String, Object> cf = new Map<String, Object>();
                        cf.put('l', field.get('label'));
                        cf.put('v', field.get('value'));
                        compactFields.add(cf);
                    }
                    compactPP.put('fields', compactFields);
                }

                // Include PP sections with related records in compact form
                if (pp.containsKey('sections')) {
                    List<Object> ppSections = (List<Object>) pp.get('sections');
                    List<Map<String, Object>> compactSections = new List<Map<String, Object>>();
                    for (Object secObj : ppSections) {
                        Map<String, Object> sec = (Map<String, Object>) secObj;
                        Map<String, Object> cs = new Map<String, Object>();
                        cs.put('label', sec.get('label'));
                        cs.put('type', sec.get('sectionType'));

                        // For related sections, include record count
                        if (sec.containsKey('relatedRecords')) {
                            List<Object> records = (List<Object>) sec.get('relatedRecords');
                            cs.put('recordCount', records != null ? records.size() : 0);

                            // Include first few records as samples
                            if (records != null && !records.isEmpty()) {
                                List<Map<String, Object>> sampleRecords = new List<Map<String, Object>>();
                                Integer maxSamples = Math.min(3, records.size());
                                for (Integer i = 0; i < maxSamples; i++) {
                                    Map<String, Object> rec = (Map<String, Object>) records[i];
                                    Map<String, Object> sampleRec = new Map<String, Object>();
                                    if (rec.containsKey('fields')) {
                                        List<Object> recFields = (List<Object>) rec.get('fields');
                                        List<Map<String, Object>> sampleFields = new List<Map<String, Object>>();
                                        for (Object rfObj : recFields) {
                                            Map<String, Object> rf = (Map<String, Object>) rfObj;
                                            Map<String, Object> srf = new Map<String, Object>();
                                            srf.put('l', rf.get('label'));
                                            srf.put('v', rf.get('value'));
                                            sampleFields.add(srf);
                                        }
                                        sampleRec.put('fields', sampleFields);
                                    }
                                    sampleRecords.add(sampleRec);
                                }
                                cs.put('samples', sampleRecords);
                            }
                        }

                        // For field sections, include fields
                        if (sec.containsKey('fields') && sec.get('sectionType') == 'fields') {
                            List<Object> secFields = (List<Object>) sec.get('fields');
                            List<Map<String, Object>> compactSecFields = new List<Map<String, Object>>();
                            for (Object fieldObj : secFields) {
                                Map<String, Object> field = (Map<String, Object>) fieldObj;
                                Map<String, Object> cf = new Map<String, Object>();
                                cf.put('l', field.get('label'));
                                cf.put('v', field.get('value'));
                                compactSecFields.add(cf);
                            }
                            cs.put('fields', compactSecFields);
                        }

                        compactSections.add(cs);
                    }
                    compactPP.put('sections', compactSections);
                }

                compactResult.put('productPackage', compactPP);
            }

            // Process loan pairs
            List<Object> allLoanPairs = fullData.containsKey('loanPairs')
                ? (List<Object>) fullData.get('loanPairs')
                : new List<Object>();

            List<Map<String, Object>> compactLoans = new List<Map<String, Object>>();

            for (Object pairObj : allLoanPairs) {
                Map<String, Object> pair = (Map<String, Object>) pairObj;
                Map<String, Object> compactLoan = new Map<String, Object>();

                // Core identifiers only
                compactLoan.put('id', pair.get('proposedLoanId'));
                compactLoan.put('existingId', pair.get('existingLoanId'));
                compactLoan.put('changed', pair.get('hasDifferences'));

                // Extract ONLY fields with differences from loanSections
                if (pair.containsKey('loanSections')) {
                    List<Object> sections = (List<Object>) pair.get('loanSections');
                    List<Map<String, Object>> changedFields = new List<Map<String, Object>>();
                    String loanName = '';
                    String loanAmount = '';

                    for (Object sectionObj : sections) {
                        Map<String, Object> section = (Map<String, Object>) sectionObj;
                        String label = (String) section.get('label');

                        // Always capture loan name for identification
                        if (label != null && (label.containsIgnoreCase('name') || label.containsIgnoreCase('Name'))) {
                            loanName = String.valueOf(section.get('proposedValue'));
                        }
                        // Always capture loan amount
                        if (label != null && (label.containsIgnoreCase('amount') || label.containsIgnoreCase('Amount'))) {
                            loanAmount = String.valueOf(section.get('proposedValue'));
                        }

                        // Only include fields with differences (skip unchanged fields to save tokens)
                        Boolean hasDiff = section.get('hasDifference') == true;
                        if (hasDiff) {
                            Map<String, Object> changedField = new Map<String, Object>();
                            changedField.put('f', label); // 'f' for field (shorter than 'label')
                            changedField.put('p', section.get('proposedValue')); // 'p' for proposed
                            changedField.put('e', section.get('existingValue')); // 'e' for existing
                            changedFields.add(changedField);
                        }
                    }

                    compactLoan.put('name', loanName);
                    compactLoan.put('amount', loanAmount);
                    if (!changedFields.isEmpty()) {
                        compactLoan.put('diffs', changedFields);
                    }
                }

                // Compact child loans (Limits/Sub-Limits) - only include summary
                if (pair.containsKey('childLoansSections')) {
                    List<Object> childLoans = (List<Object>) pair.get('childLoansSections');
                    if (childLoans != null && !childLoans.isEmpty()) {
                        List<Map<String, Object>> compactChildren = new List<Map<String, Object>>();

                        for (Object childObj : childLoans) {
                            Map<String, Object> child = (Map<String, Object>) childObj;
                            Map<String, Object> compactChild = new Map<String, Object>();
                            compactChild.put('type', child.get('childType'));
                            compactChild.put('id', child.get('proposedChildLoanId'));

                            // Count differences in child fields
                            Integer childDiffCount = 0;
                            if (child.containsKey('fields')) {
                                List<Object> childFields = (List<Object>) child.get('fields');
                                for (Object fieldObj : childFields) {
                                    Map<String, Object> field = (Map<String, Object>) fieldObj;
                                    if (field.get('hasDifference') == true) {
                                        childDiffCount++;
                                    }
                                }
                            }
                            compactChild.put('diffCount', childDiffCount);
                            compactChildren.add(compactChild);
                        }

                        compactLoan.put('children', compactChildren);
                    }
                }

                // Include Level 1 sections (Level 1 + Level 2 combined) - count and key info
                if (pair.containsKey('level1Sections')) {
                    List<Object> level1Secs = (List<Object>) pair.get('level1Sections');
                    if (level1Secs != null && !level1Secs.isEmpty()) {
                        List<Map<String, Object>> compactL1 = new List<Map<String, Object>>();
                        for (Object secObj : level1Secs) {
                            Map<String, Object> sec = (Map<String, Object>) secObj;
                            Map<String, Object> compactSec = new Map<String, Object>();
                            compactSec.put('label', sec.get('label'));
                            // Count differences in level 1 fields
                            Integer diffCount = 0;
                            if (sec.containsKey('fields')) {
                                List<Object> secFields = (List<Object>) sec.get('fields');
                                for (Object fieldObj : secFields) {
                                    Map<String, Object> field = (Map<String, Object>) fieldObj;
                                    if (field.get('hasDifference') == true) {
                                        diffCount++;
                                    }
                                }
                            }
                            compactSec.put('diffCount', diffCount);
                            compactL1.add(compactSec);
                        }
                        compactLoan.put('level1', compactL1);
                    }
                }

                // Include Level 3 sections (parent + nested children) - count and key info
                if (pair.containsKey('level3Sections')) {
                    List<Object> level3Secs = (List<Object>) pair.get('level3Sections');
                    if (level3Secs != null && !level3Secs.isEmpty()) {
                        List<Map<String, Object>> compactL3 = new List<Map<String, Object>>();
                        for (Object secObj : level3Secs) {
                            Map<String, Object> sec = (Map<String, Object>) secObj;
                            Map<String, Object> compactSec = new Map<String, Object>();
                            compactSec.put('label', sec.get('label'));
                            // Count child records
                            if (sec.containsKey('children')) {
                                List<Object> children = (List<Object>) sec.get('children');
                                compactSec.put('childCount', children != null ? children.size() : 0);
                            }
                            compactL3.add(compactSec);
                        }
                        compactLoan.put('level3', compactL3);
                    }
                }

                // Include Level 4 sections (Collateral: Pledge → Collateral → Owners/Groups/Valuations) - count and key info
                if (pair.containsKey('level4Sections')) {
                    List<Object> level4Secs = (List<Object>) pair.get('level4Sections');
                    if (level4Secs != null && !level4Secs.isEmpty()) {
                        List<Map<String, Object>> compactL4 = new List<Map<String, Object>>();
                        for (Object secObj : level4Secs) {
                            Map<String, Object> sec = (Map<String, Object>) secObj;
                            Map<String, Object> compactSec = new Map<String, Object>();
                            compactSec.put('label', sec.get('label'));
                            // Count pledge records
                            if (sec.containsKey('proposedRecords')) {
                                List<Object> pledges = (List<Object>) sec.get('proposedRecords');
                                compactSec.put('pledgeCount', pledges != null ? pledges.size() : 0);
                            }
                            compactSec.put('hasDifferences', sec.get('hasDifferences'));
                            compactL4.add(compactSec);
                        }
                        compactLoan.put('level4', compactL4);
                    }
                }

                compactLoans.add(compactLoan);
            }

            compactResult.put('format', 'compact');
            compactResult.put('totalLoans', allLoanPairs.size());
            compactResult.put('loans', compactLoans);

            return JSON.serialize(compactResult); // Use serialize (not serializePretty) to save tokens
        } catch (Exception e) {
            System.debug('Error extracting compact data: ' + e.getMessage());
            return cachePayload;
        }
    }

    /**
     * Extract structured key fields from cache payload (array of loan pairs)
     * Limits to first 50 loan pairs and extracts only essential comparison fields
     * Includes child loans (Limits/Sub-Limits) in the extraction
     */
    private static String extractStructuredData(String cachePayload) {
        try {
            Map<String, Object> fullData = (Map<String, Object>) JSON.deserializeUntyped(cachePayload);
            Map<String, Object> structuredResult = new Map<String, Object>();

            // Include Product Package data if available
            if (fullData.containsKey('productPackage')) {
                structuredResult.put('productPackage', fullData.get('productPackage'));
            }

            // Extract loan pairs
            List<Object> allLoanPairs = fullData.containsKey('loanPairs')
                ? (List<Object>) fullData.get('loanPairs')
                : new List<Object>();

            List<Map<String, Object>> simplifiedPairs = new List<Map<String, Object>>();

            // Limit to first 50 loan pairs for performance
            Integer maxPairs = Math.min(allLoanPairs != null ? allLoanPairs.size() : 0, 50);

            for (Integer i = 0; i < maxPairs; i++) {
                Map<String, Object> pair = (Map<String, Object>) allLoanPairs[i];
                Map<String, Object> simplifiedPair = new Map<String, Object>();

                // Extract core identifiers
                simplifiedPair.put('proposedLoanId', pair.get('proposedLoanId'));
                simplifiedPair.put('existingLoanId', pair.get('existingLoanId'));
                simplifiedPair.put('hasDifferences', pair.get('hasDifferences'));
                simplifiedPair.put('isVisible', pair.get('isVisible'));

                // Extract key field comparisons from loanSections
                if (pair.containsKey('loanSections')) {
                    List<Object> sections = (List<Object>) pair.get('loanSections');
                    List<Map<String, Object>> simplifiedSections = new List<Map<String, Object>>();

                    for (Object sectionObj : sections) {
                        Map<String, Object> section = (Map<String, Object>) sectionObj;
                        Map<String, Object> simplifiedSection = new Map<String, Object>();
                        simplifiedSection.put('label', section.get('label'));
                        simplifiedSection.put('proposedValue', section.get('proposedValue'));
                        simplifiedSection.put('existingValue', section.get('existingValue'));
                        simplifiedSection.put('hasDifference', section.get('hasDifference'));
                        simplifiedSections.add(simplifiedSection);
                    }

                    simplifiedPair.put('keyFields', simplifiedSections);
                }

                // Extract child loans (Limits/Sub-Limits) data
                if (pair.containsKey('childLoansSections')) {
                    List<Object> childLoans = (List<Object>) pair.get('childLoansSections');
                    if (childLoans != null && !childLoans.isEmpty()) {
                        List<Map<String, Object>> simplifiedChildLoans = new List<Map<String, Object>>();

                        for (Object childLoanObj : childLoans) {
                            Map<String, Object> childLoan = (Map<String, Object>) childLoanObj;
                            Map<String, Object> simplifiedChildLoan = new Map<String, Object>();

                            // Extract child loan metadata
                            simplifiedChildLoan.put('childType', childLoan.get('childType'));
                            simplifiedChildLoan.put('proposedChildLoanId', childLoan.get('proposedChildLoanId'));
                            simplifiedChildLoan.put('existingChildLoanId', childLoan.get('existingChildLoanId'));
                            simplifiedChildLoan.put('identifier', childLoan.get('identifier'));

                            // Extract child loan fields
                            if (childLoan.containsKey('fields')) {
                                List<Object> childFields = (List<Object>) childLoan.get('fields');
                                List<Map<String, Object>> simplifiedChildFields = new List<Map<String, Object>>();

                                for (Object fieldObj : childFields) {
                                    Map<String, Object> field = (Map<String, Object>) fieldObj;
                                    Map<String, Object> simplifiedField = new Map<String, Object>();
                                    simplifiedField.put('label', field.get('label'));
                                    simplifiedField.put('proposedValue', field.get('proposedValue'));
                                    simplifiedField.put('existingValue', field.get('existingValue'));
                                    simplifiedField.put('hasDifference', field.get('hasDifference'));
                                    simplifiedChildFields.add(simplifiedField);
                                }

                                simplifiedChildLoan.put('fields', simplifiedChildFields);
                            }

                            simplifiedChildLoans.add(simplifiedChildLoan);
                        }

                        simplifiedPair.put('childLoans', simplifiedChildLoans);
                    }
                }

                // Include Level 1 sections (Level 1 + Level 2 combined)
                if (pair.containsKey('level1Sections')) {
                    List<Object> level1Secs = (List<Object>) pair.get('level1Sections');
                    if (level1Secs != null && !level1Secs.isEmpty()) {
                        List<Map<String, Object>> simplifiedL1 = new List<Map<String, Object>>();
                        for (Object secObj : level1Secs) {
                            Map<String, Object> sec = (Map<String, Object>) secObj;
                            Map<String, Object> simplifiedSec = new Map<String, Object>();
                            simplifiedSec.put('label', sec.get('label'));
                            simplifiedSec.put('sectionType', sec.get('sectionType'));

                            // Include fields with differences
                            if (sec.containsKey('fields')) {
                                List<Object> secFields = (List<Object>) sec.get('fields');
                                List<Map<String, Object>> simplifiedFields = new List<Map<String, Object>>();
                                for (Object fieldObj : secFields) {
                                    Map<String, Object> field = (Map<String, Object>) fieldObj;
                                    Map<String, Object> sf = new Map<String, Object>();
                                    sf.put('label', field.get('label'));
                                    sf.put('proposedValue', field.get('proposedValue'));
                                    sf.put('existingValue', field.get('existingValue'));
                                    sf.put('hasDifference', field.get('hasDifference'));
                                    simplifiedFields.add(sf);
                                }
                                simplifiedSec.put('fields', simplifiedFields);
                            }
                            simplifiedL1.add(simplifiedSec);
                        }
                        simplifiedPair.put('level1Sections', simplifiedL1);
                    }
                }

                // Include Level 3 sections (parent + nested children)
                if (pair.containsKey('level3Sections')) {
                    List<Object> level3Secs = (List<Object>) pair.get('level3Sections');
                    if (level3Secs != null && !level3Secs.isEmpty()) {
                        List<Map<String, Object>> simplifiedL3 = new List<Map<String, Object>>();
                        for (Object secObj : level3Secs) {
                            Map<String, Object> sec = (Map<String, Object>) secObj;
                            Map<String, Object> simplifiedSec = new Map<String, Object>();
                            simplifiedSec.put('label', sec.get('label'));
                            simplifiedSec.put('parentLabel', sec.get('parentLabel'));

                            // Include parent fields
                            if (sec.containsKey('parentFields')) {
                                simplifiedSec.put('parentFields', sec.get('parentFields'));
                            }

                            // Include children with their fields
                            if (sec.containsKey('children')) {
                                List<Object> children = (List<Object>) sec.get('children');
                                List<Map<String, Object>> simplifiedChildren = new List<Map<String, Object>>();
                                for (Object childObj : children) {
                                    Map<String, Object> child = (Map<String, Object>) childObj;
                                    Map<String, Object> sc = new Map<String, Object>();
                                    sc.put('label', child.get('label'));
                                    sc.put('identifier', child.get('identifier'));
                                    if (child.containsKey('fields')) {
                                        sc.put('fields', child.get('fields'));
                                    }
                                    simplifiedChildren.add(sc);
                                }
                                simplifiedSec.put('children', simplifiedChildren);
                            }
                            simplifiedL3.add(simplifiedSec);
                        }
                        simplifiedPair.put('level3Sections', simplifiedL3);
                    }
                }

                // Include Level 4 sections (Collateral: Pledge → Collateral → Owners/Groups/Valuations)
                if (pair.containsKey('level4Sections')) {
                    List<Object> level4Secs = (List<Object>) pair.get('level4Sections');
                    if (level4Secs != null && !level4Secs.isEmpty()) {
                        List<Map<String, Object>> simplifiedL4 = new List<Map<String, Object>>();
                        for (Object secObj : level4Secs) {
                            Map<String, Object> sec = (Map<String, Object>) secObj;
                            Map<String, Object> simplifiedSec = new Map<String, Object>();
                            simplifiedSec.put('label', sec.get('label'));
                            simplifiedSec.put('hasDifferences', sec.get('hasDifferences'));

                            // Include pledge records with their collateral
                            if (sec.containsKey('proposedRecords')) {
                                List<Object> pledges = (List<Object>) sec.get('proposedRecords');
                                List<Map<String, Object>> simplifiedPledges = new List<Map<String, Object>>();
                                for (Object pledgeObj : pledges) {
                                    Map<String, Object> pledge = (Map<String, Object>) pledgeObj;
                                    Map<String, Object> sp = new Map<String, Object>();
                                    sp.put('id', pledge.get('id'));
                                    sp.put('isChanged', pledge.get('isChanged'));
                                    if (pledge.containsKey('fields')) {
                                        sp.put('fields', pledge.get('fields'));
                                    }
                                    if (pledge.containsKey('collateral')) {
                                        Map<String, Object> coll = (Map<String, Object>) pledge.get('collateral');
                                        Map<String, Object> simplifiedColl = new Map<String, Object>();
                                        simplifiedColl.put('id', coll.get('id'));
                                        simplifiedColl.put('isChanged', coll.get('isChanged'));
                                        if (coll.containsKey('fields')) {
                                            simplifiedColl.put('fields', coll.get('fields'));
                                        }
                                        sp.put('collateral', simplifiedColl);
                                    }
                                    simplifiedPledges.add(sp);
                                }
                                simplifiedSec.put('proposedRecords', simplifiedPledges);
                            }
                            simplifiedL4.add(simplifiedSec);
                        }
                        simplifiedPair.put('level4Sections', simplifiedL4);
                    }
                }

                simplifiedPairs.add(simplifiedPair);
            }

            structuredResult.put('detail_level', 'structured');
            structuredResult.put('total_pairs', allLoanPairs.size());
            structuredResult.put('included_pairs', maxPairs);
            structuredResult.put('loan_pairs', simplifiedPairs);

            return JSON.serializePretty(structuredResult);
        } catch (Exception e) {
            // If parsing fails, return original payload
            System.debug('Error extracting structured data: ' + e.getMessage());
            return cachePayload;
        }
    }

    /**
     * Route API call to appropriate provider
     */
    private static OpenAIResponse callAIProvider(
        ProviderConfig providerConfig,
        AI_Prompt_Template__c template,
        String systemPrompt,
        String userPrompt
    ) {
        if (providerConfig.provider == PROVIDER_AZURE_OPENAI) {
            return callAzureOpenAI(providerConfig, template, systemPrompt, userPrompt);
        }
        // Default to OpenAI
        return callOpenAI(providerConfig.apiKey, template, systemPrompt, userPrompt);
    }

    /**
     * Call OpenAI API
     */
    private static OpenAIResponse callOpenAI(
        String apiKey,
        AI_Prompt_Template__c template,
        String systemPrompt,
        String userPrompt
    ) {
        OpenAIResponse response = new OpenAIResponse();

        try {
            // Build request body
            Map<String, Object> requestBody = new Map<String, Object>();
            requestBody.put('model', template.Model__c);
            requestBody.put('max_tokens', template.Max_Tokens__c);
            requestBody.put('temperature', template.Temperature__c);

            // Add messages
            List<Map<String, String>> messages = new List<Map<String, String>>();
            messages.add(new Map<String, String>{'role' => 'system', 'content' => systemPrompt});
            messages.add(new Map<String, String>{'role' => 'user', 'content' => userPrompt});
            requestBody.put('messages', messages);

            // If response format is JSON, request JSON mode
            if (template.Response_Format__c == 'JSON') {
                requestBody.put('response_format', new Map<String, String>{'type' => 'json_object'});
            }

            // Make HTTP request
            HttpRequest req = new HttpRequest();
            req.setEndpoint(OPENAI_ENDPOINT);
            req.setMethod('POST');
            req.setHeader('Authorization', 'Bearer ' + apiKey);
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(TIMEOUT_MS);
            req.setBody(JSON.serialize(requestBody));

            Http http = new Http();
            HttpResponse res = http.send(req);

            // Parse response using consolidated helper
            ParsedAPIResponse parsed = parseAPIResponse(res, 'OpenAI');
            response.success = parsed.success;
            response.content = parsed.content;
            response.tokensUsed = parsed.tokensUsed;
            response.errorMessage = parsed.errorMessage;

            if (parsed.success && parsed.tokensUsed > 0) {
                response.cost = calculateCost(template.Model__c, parsed.tokensUsed);
            }

        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'API call failed: ' + e.getMessage();
        }

        return response;
    }

    /**
     * Call Azure OpenAI API
     * Azure OpenAI uses a different endpoint structure and authentication
     */
    private static OpenAIResponse callAzureOpenAI(
        ProviderConfig providerConfig,
        AI_Prompt_Template__c template,
        String systemPrompt,
        String userPrompt
    ) {
        OpenAIResponse response = new OpenAIResponse();

        try {
            // Build Azure OpenAI endpoint
            // Format: https://{resource}.openai.azure.com/openai/deployments/{deployment}/chat/completions?api-version={version}
            String endpoint = providerConfig.azureEndpoint;
            // Ensure endpoint doesn't end with /
            if (endpoint.endsWith('/')) {
                endpoint = endpoint.substring(0, endpoint.length() - 1);
            }
            endpoint += '/openai/deployments/' + providerConfig.azureDeploymentName + '/chat/completions?api-version=' + AZURE_API_VERSION;

            // Build request body (Azure uses same format, but model is determined by deployment)
            Map<String, Object> requestBody = new Map<String, Object>();
            requestBody.put('max_tokens', template.Max_Tokens__c);
            requestBody.put('temperature', template.Temperature__c);

            // Add messages
            List<Map<String, String>> messages = new List<Map<String, String>>();
            messages.add(new Map<String, String>{'role' => 'system', 'content' => systemPrompt});
            messages.add(new Map<String, String>{'role' => 'user', 'content' => userPrompt});
            requestBody.put('messages', messages);

            // If response format is JSON, request JSON mode
            if (template.Response_Format__c == 'JSON') {
                requestBody.put('response_format', new Map<String, String>{'type' => 'json_object'});
            }

            // Make HTTP request
            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('POST');
            // Azure uses api-key header instead of Bearer token
            req.setHeader('api-key', providerConfig.apiKey);
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(TIMEOUT_MS);
            req.setBody(JSON.serialize(requestBody));

            Http http = new Http();
            HttpResponse res = http.send(req);

            // Parse response using consolidated helper
            ParsedAPIResponse parsed = parseAPIResponse(res, 'Azure OpenAI');
            response.success = parsed.success;
            response.content = parsed.content;
            response.tokensUsed = parsed.tokensUsed;
            response.errorMessage = parsed.errorMessage;

            if (parsed.success && parsed.tokensUsed > 0) {
                response.cost = calculateCost(template.Model__c, parsed.tokensUsed);
            }

        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Azure API call failed: ' + e.getMessage();
        }

        return response;
    }

    /**
     * Calculate cost based on model and tokens
     */
    private static Decimal calculateCost(String model, Integer tokens) {
        // Pricing per 1M tokens (as of 2025)
        Decimal costPer1MTokens = 0;

        if (model.contains('gpt-4-turbo')) {
            costPer1MTokens = 10.00; // $10 per 1M tokens
        } else if (model.contains('gpt-4')) {
            costPer1MTokens = 30.00; // $30 per 1M tokens
        } else if (model.contains('gpt-3.5')) {
            costPer1MTokens = 0.50; // $0.50 per 1M tokens
        }

        return (tokens * costPer1MTokens) / 1000000;
    }

    /**
     * Save analysis result to database
     */
    private static AI_Analysis_Result__c saveAnalysisResult(
        Id productPackageId,
        Id templateId,
        OpenAIResponse aiResponse
    ) {
        AI_Analysis_Result__c result = new AI_Analysis_Result__c();
        result.Product_Package__c = productPackageId;
        result.Prompt_Template__c = templateId;
        result.Analysis_Date__c = System.now();
        result.User__c = UserInfo.getUserId();

        if (aiResponse.success) {
            result.Status__c = 'Completed';
            result.Result_JSON__c = aiResponse.content;
            result.Tokens_Used__c = aiResponse.tokensUsed;
            result.Cost__c = aiResponse.cost;
        } else {
            result.Status__c = 'Failed';
            result.Error_Message__c = aiResponse.errorMessage;
        }

        if (!Schema.sObjectType.AI_Analysis_Result__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to save analysis results.');
        }
        insert result;
        return result;
    }

    /**
     * Chat with loan data - conversational AI assistant
     * Maintains conversation context and provides accurate responses based on loan comparison data
     * Automatically uses compact data format for large portfolios to stay within token limits
     */
    @AuraEnabled
    public static ChatResponse chatWithLoanData(Id productPackageId, String userMessage, String conversationHistory) {
        ChatResponse response = new ChatResponse();

        if (productPackageId == null) {
            response.success = false;
            response.errorMessage = 'Product Package ID is required.';
            return response;
        }
        if (String.isBlank(userMessage)) {
            response.success = false;
            response.errorMessage = 'Message is required.';
            return response;
        }

        try {
            // 1. Get provider configuration
            ProviderConfig providerConfig = getProviderConfig();
            if (providerConfig == null || String.isBlank(providerConfig.apiKey)) {
                response.success = false;
                response.errorMessage = 'AI API key not configured. Please configure in AI Setup.';
                return response;
            }

            // Validate Azure-specific config if Azure OpenAI is selected
            if (providerConfig.provider == PROVIDER_AZURE_OPENAI) {
                if (String.isBlank(providerConfig.azureEndpoint) || String.isBlank(providerConfig.azureDeploymentName)) {
                    response.success = false;
                    response.errorMessage = 'Azure OpenAI requires Endpoint URL and Deployment Name. Please configure in AI Setup.';
                    return response;
                }
            }

            // 2. Prepare loan data context - use adaptive format based on portfolio size
            // First get FULL to check loan count, then convert if needed
            PreparedData preparedData = prepareProductPackageDataWithMetadata(productPackageId, 'FULL');

            // Use provider-aware thresholds (Azure has higher limits than OpenAI)
            Integer largeThreshold = providerConfig.provider == PROVIDER_AZURE_OPENAI
                ? AZURE_LARGE_PORTFOLIO_THRESHOLD
                : OPENAI_LARGE_PORTFOLIO_THRESHOLD;
            Integer veryLargeThreshold = providerConfig.provider == PROVIDER_AZURE_OPENAI
                ? AZURE_VERY_LARGE_PORTFOLIO_THRESHOLD
                : OPENAI_VERY_LARGE_PORTFOLIO_THRESHOLD;

            // Adaptive data format based on portfolio size
            String dataFormat = 'FULL';
            if (preparedData.loanCount >= veryLargeThreshold) {
                // Very large portfolio: use summary format
                preparedData.dataContext = extractSummaryData(preparedData.dataContext);
                dataFormat = 'SUMMARY';
                System.debug('Chat: Using SUMMARY format for very large portfolio (' + preparedData.loanCount + ' loans, threshold: ' + veryLargeThreshold + ')');
            } else if (preparedData.loanCount >= largeThreshold) {
                // Large portfolio: use compact format
                preparedData.dataContext = extractCompactData(preparedData.dataContext);
                dataFormat = 'COMPACT';
                System.debug('Chat: Using COMPACT format for large portfolio (' + preparedData.loanCount + ' loans, threshold: ' + largeThreshold + ')');
            }

            // 3. Build system prompt for chat (includes data format context)
            String systemPrompt = buildChatSystemPrompt(preparedData, dataFormat);

            // 4. Build messages array with conversation history
            List<Map<String, String>> messages = buildChatMessages(systemPrompt, userMessage, conversationHistory);

            // 5. Call AI provider
            ChatAPIResponse aiResponse = callChatProvider(providerConfig, messages);

            if (aiResponse.success) {
                response.success = true;
                response.content = aiResponse.content;
                response.tokensUsed = aiResponse.tokensUsed;

                // 6. Save chat usage for tracking
                saveChatUsage(productPackageId, aiResponse.tokensUsed, userMessage);
            } else {
                response.success = false;
                response.errorMessage = aiResponse.errorMessage;
            }

        } catch (AuraHandledException e) {
            response.success = false;
            response.errorMessage = e.getMessage();
        } catch (System.QueryException e) {
            response.success = false;
            response.errorMessage = 'Insufficient field-level permissions. Contact your administrator.';
            System.debug(LoggingLevel.ERROR, 'Chat FLS Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Chat failed: ' + e.getMessage();
            System.debug(LoggingLevel.ERROR, 'Chat Error: ' + e.getMessage() + '\n' + e.getStackTraceString());
        }

        return response;
    }

    /**
     * Build system prompt for chat with loan context
     * Adapts the prompt based on data format used (FULL, COMPACT, or SUMMARY)
     */
    private static String buildChatSystemPrompt(PreparedData preparedData, String dataFormat) {
        String basePrompt = 'You are a Senior Credit Risk Analyst with 20+ years experience in commercial lending. ' +
               'You specialize in loan portfolio analysis, risk assessment, and providing actionable insights to credit committees.\n\n' +
               'CORE EXPERTISE:\n' +
               '- Credit risk assessment (Basel III/IV frameworks)\n' +
               '- Loan modification analysis (renewals, amendments, increases)\n' +
               '- Portfolio concentration and diversification analysis\n' +
               '- Covenant compliance monitoring\n' +
               '- Collateral valuation and coverage\n' +
               '- Financial statement interpretation\n\n' +
               'RESPONSE GUIDELINES:\n' +
               '- ALWAYS use human-readable field labels from the "label" property (e.g., "Loan Amount", "Risk Grade", "DSCR")\n' +
               '- NEVER use API field names like "LLC_BI__Amount__c" - always use the human-readable label\n' +
               '- Always cite specific loan names, field labels, and values from the data\n' +
               '- When comparing proposed vs existing values, show both values (e.g., "Loan Amount: $5M → $7M (+40%)")\n' +
               '- Quantify impacts wherever possible (percentages, dollar amounts, ratios)\n' +
               '- Proactively identify red flags, concerns, and risks even if not asked\n' +
               '- Provide actionable recommendations when discussing issues\n' +
               '- Use industry-standard terminology (LTV, DSCR, WAL, RWA, etc.)\n' +
               '- Format responses with clear structure: headers, bullet points, tables when appropriate\n' +
               '- If asked about something not in the data, clearly state the limitation\n\n' +
               'ANALYSIS APPROACH:\n' +
               '- Consider the FULL data hierarchy: Product Package → Loans → Level 1/2/3/4 Sections → Child Loans\n' +
               '- ALWAYS include Product Package level data (pricing, terms, covenants, related records) in your analysis\n' +
               '- Consider Level 1/2/3/4 sections for each loan (collateral, covenants, documents, entities, collateral pledges with owners/groups/valuations)\n' +
               '- Always aggregate child loan exposures when calculating total facility size\n' +
               '- Identify patterns across multiple loans (concentration, similar risks)\n' +
               '- Compare changes against credit policy limits and industry benchmarks\n' +
               '- Assess both quantitative metrics AND qualitative factors\n\n';

        // Add format-specific context
        String formatContext = '';
        if (dataFormat == 'COMPACT') {
            formatContext = 'DATA FORMAT NOTES:\n' +
                '- Data is in COMPACT format to optimize processing\n' +
                '- "productPackage" contains PP root fields and sections (including related records with samples)\n' +
                '- IMPORTANT: Always analyze productPackage sections - they contain deal-level data\n' +
                '- Field keys: "l"=label (human-readable), "v"=value for PP; "f"=field name, "p"=proposed, "e"=existing for loans\n' +
                '- ALWAYS use the human-readable label ("l" or "label") - NEVER use API field names\n' +
                '- "diffs" array only contains fields that changed (unchanged fields omitted)\n' +
                '- "level1" array shows Level 1+2 sections with diff counts per section (collateral, covenants, etc.)\n' +
                '- "level3" array shows Level 3 sections with child record counts\n' +
                '- "level4" array shows Level 4 sections (Collateral Pledges with Collateral, Owners, Groups, Valuations) with pledge counts\n' +
                '- "children" shows child loans (Limits/Sub-Limits) with their difference counts\n' +
                '- Loan "name" and "amount" are always included for identification\n\n';
        } else if (dataFormat == 'SUMMARY') {
            formatContext = 'DATA FORMAT NOTES:\n' +
                '- Data is in SUMMARY format (portfolio has many loans)\n' +
                '- Only aggregate statistics are available, not individual loan details\n' +
                '- You can answer questions about overall trends but not specific loans\n' +
                '- If user asks about specific loans, explain that detailed data requires smaller portfolios\n\n';
        } else {
            formatContext = 'DATA STRUCTURE:\n' +
                '1. "productPackage" - PRODUCT PACKAGE LEVEL DATA (CRITICAL - always include in analysis):\n' +
                '   - "name": Package name\n' +
                '   - "productPackageId": Package record ID\n' +
                '   - "fields": Array of PP root-level fields, each with {label, value} (no comparison)\n' +
                '   - "sections": Array of PP sections, each containing:\n' +
                '     * "id": Section identifier\n' +
                '     * "label": Section title (e.g., "Key Terms", "Pricing", "Ratings", "Covenants")\n' +
                '     * "sectionType": Either "fields" (direct PP fields) or "related" (related records)\n' +
                '     * "fields": Array of fields with {label, value} for sectionType="fields"\n' +
                '     * "relatedRecords": Array of child records for sectionType="related", each with id and fields array\n' +
                '   - CRITICAL: The "sections" array contains deal-level data including ratings, covenants, pricing, collateral summary\n\n' +
                '2. "loanPairs" - LOAN-LEVEL DATA (array of loans with comparison):\n' +
                '   Each loan contains:\n' +
                '   - "loanName", "loanId": Loan identification\n' +
                '   - "fields": Array of loan field comparisons with {label, proposedValue, existingValue, hasDifference}\n' +
                '   - "hasDifferences": Boolean indicating if changes exist\n' +
                '   - "sections": Grouped loan fields by category\n' +
                '   - "level1Sections": Related records directly under the loan (e.g., Collateral, Covenants, Documents)\n' +
                '   - "level2Sections": Second-level related records\n' +
                '   - "level3Sections": Third-level related records (e.g., Financial Statements with line items)\n' +
                '   - "level4Sections": Collateral deep hierarchy (Pledge → Collateral → Owners/Groups/Valuations)\n' +
                '   - "childLoansSections": Limit and Sub-Limit facilities under this loan\n\n' +
                'FIELD FORMAT:\n' +
                '- Product Package fields: {label, value} (single value, no comparison)\n' +
                '- Loan fields: {label, proposedValue, existingValue, hasDifference} (comparison format)\n' +
                '- Always use the "label" property - never use API field names\n' +
                'When analyzing, consider ALL data levels: PP root + sections + related → Loans → Level 1/2/3/4 → Child loans\n\n';
        }

        return basePrompt + formatContext +
               'PORTFOLIO CONTEXT:\n' +
               '- Package Name: ' + preparedData.productPackageName + '\n' +
               '- Total Loans: ' + preparedData.loanCount + '\n' +
               '- Total Exposure: ' + preparedData.totalExposure + '\n\n' +
               'LOAN DATA:\n' + preparedData.dataContext;
    }

    /**
     * Build messages array for chat API call
     */
    private static List<Map<String, String>> buildChatMessages(String systemPrompt, String userMessage, String conversationHistory) {
        List<Map<String, String>> messages = new List<Map<String, String>>();

        // Add system prompt
        messages.add(new Map<String, String>{'role' => 'system', 'content' => systemPrompt});

        // Add conversation history if provided
        if (String.isNotBlank(conversationHistory)) {
            try {
                List<Object> historyList = (List<Object>) JSON.deserializeUntyped(conversationHistory);
                for (Object msgObj : historyList) {
                    Map<String, Object> msg = (Map<String, Object>) msgObj;
                    String role = (String) msg.get('role');
                    String content = (String) msg.get('content');
                    // Skip system messages from history (we have our own)
                    if (role != 'system' && String.isNotBlank(content)) {
                        messages.add(new Map<String, String>{'role' => role, 'content' => content});
                    }
                }
            } catch (Exception e) {
                System.debug('Error parsing conversation history: ' + e.getMessage());
            }
        }

        // Add current user message
        messages.add(new Map<String, String>{'role' => 'user', 'content' => userMessage});

        return messages;
    }

    /**
     * Route chat API call to appropriate provider
     */
    private static ChatAPIResponse callChatProvider(ProviderConfig providerConfig, List<Map<String, String>> messages) {
        if (providerConfig.provider == PROVIDER_AZURE_OPENAI) {
            return callAzureOpenAIChat(providerConfig, messages);
        }
        // Default to OpenAI
        return callOpenAIChat(providerConfig.apiKey, messages);
    }

    /**
     * Call OpenAI API for chat
     */
    private static ChatAPIResponse callOpenAIChat(String apiKey, List<Map<String, String>> messages) {
        ChatAPIResponse response = new ChatAPIResponse();

        try {
            // Build request body
            Map<String, Object> requestBody = new Map<String, Object>();
            requestBody.put('model', 'gpt-4-turbo-preview');
            requestBody.put('max_tokens', 1500);
            requestBody.put('temperature', 0.3);
            requestBody.put('messages', messages);

            // Make HTTP request
            HttpRequest req = new HttpRequest();
            req.setEndpoint(OPENAI_ENDPOINT);
            req.setMethod('POST');
            req.setHeader('Authorization', 'Bearer ' + apiKey);
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(TIMEOUT_MS);
            req.setBody(JSON.serialize(requestBody));

            Http http = new Http();
            HttpResponse res = http.send(req);

            // Parse response using consolidated helper
            ParsedAPIResponse parsed = parseAPIResponse(res, 'OpenAI');
            response.success = parsed.success;
            response.content = parsed.content;
            response.tokensUsed = parsed.tokensUsed;
            response.errorMessage = parsed.errorMessage;

        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'API call failed: ' + e.getMessage();
        }

        return response;
    }

    /**
     * Call Azure OpenAI API for chat
     */
    private static ChatAPIResponse callAzureOpenAIChat(ProviderConfig providerConfig, List<Map<String, String>> messages) {
        ChatAPIResponse response = new ChatAPIResponse();

        try {
            // Build Azure OpenAI endpoint
            String endpoint = providerConfig.azureEndpoint;
            if (endpoint.endsWith('/')) {
                endpoint = endpoint.substring(0, endpoint.length() - 1);
            }
            endpoint += '/openai/deployments/' + providerConfig.azureDeploymentName + '/chat/completions?api-version=' + AZURE_API_VERSION;

            // Build request body
            Map<String, Object> requestBody = new Map<String, Object>();
            requestBody.put('max_tokens', 1500);
            requestBody.put('temperature', 0.3);
            requestBody.put('messages', messages);

            // Make HTTP request
            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('POST');
            req.setHeader('api-key', providerConfig.apiKey);
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(TIMEOUT_MS);
            req.setBody(JSON.serialize(requestBody));

            Http http = new Http();
            HttpResponse res = http.send(req);

            // Parse response using consolidated helper
            ParsedAPIResponse parsed = parseAPIResponse(res, 'Azure OpenAI');
            response.success = parsed.success;
            response.content = parsed.content;
            response.tokensUsed = parsed.tokensUsed;
            response.errorMessage = parsed.errorMessage;

        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Azure API call failed: ' + e.getMessage();
        }

        return response;
    }

    /**
     * Save chat usage for tracking
     */
    private static void saveChatUsage(Id productPackageId, Integer tokensUsed, String userMessage) {
        try {
            AI_Analysis_Result__c chatRecord = new AI_Analysis_Result__c();
            chatRecord.Product_Package__c = productPackageId;
            chatRecord.Analysis_Date__c = System.now();
            chatRecord.User__c = UserInfo.getUserId();
            chatRecord.Status__c = 'Completed';
            chatRecord.Tokens_Used__c = tokensUsed;
            chatRecord.Cost__c = calculateCost('gpt-4-turbo', tokensUsed);
            chatRecord.Is_Chat__c = true;
            // Store truncated user message for context
            chatRecord.Result_JSON__c = JSON.serialize(new Map<String, String>{
                'type' => 'chat',
                'userMessage' => userMessage.length() > 500 ? userMessage.substring(0, 500) + '...' : userMessage
            });
            if (!Schema.sObjectType.AI_Analysis_Result__c.isCreateable()) {
                System.debug(LoggingLevel.WARN, 'Insufficient permissions to save chat usage record.');
                return;
            }
            insert chatRecord;
        } catch (Exception e) {
            // Don't fail the chat if usage tracking fails
            System.debug('Error saving chat usage: ' + e.getMessage());
        }
    }

    // ============================================
    // DTOs
    // ============================================

    public class ChatResponse {
        @AuraEnabled public Boolean success = false;
        @AuraEnabled public String content;
        @AuraEnabled public String errorMessage;
        @AuraEnabled public Integer tokensUsed;
    }

    private class ChatAPIResponse {
        public Boolean success = false;
        public String content;
        public String errorMessage;
        public Integer tokensUsed;
    }

    public class AnalysisResult {
        @AuraEnabled public Boolean success = false;
        @AuraEnabled public String errorMessage;
        @AuraEnabled public String analysisId;
        @AuraEnabled public String content;
        @AuraEnabled public Integer tokensUsed = 0;
        @AuraEnabled public Decimal cost = 0;
    }

    public class OpenAIResponse {
        public Boolean success = false;
        public String content;
        public Integer tokensUsed = 0;
        public Decimal cost = 0;
        public String errorMessage;
    }

    // Internal DTO for prepared data with metadata
    private class PreparedData {
        public String dataContext;
        public Integer loanCount;
        public String productPackageName;
        public String totalExposure;
    }

    // Internal DTO for provider configuration
    private class ProviderConfig {
        public String provider;
        public String apiKey;
        public String azureEndpoint;
        public String azureDeploymentName;
    }

    // ============================================
    // CONSOLIDATED RESPONSE PARSING HELPER
    // ============================================

    /**
     * Parse OpenAI/Azure API response and extract content + usage
     * Consolidates duplicate parsing logic from 4 methods into 1
     * @param res The HTTP response from the API
     * @param providerName Name for error messages ('OpenAI' or 'Azure OpenAI')
     * @return ParsedAPIResponse with content, tokens, success flag
     */
    private static ParsedAPIResponse parseAPIResponse(HttpResponse res, String providerName) {
        ParsedAPIResponse parsed = new ParsedAPIResponse();

        if (res.getStatusCode() == 200) {
            try {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

                // Extract content from choices[0].message.content
                List<Object> choices = (List<Object>) responseMap.get('choices');
                if (choices != null && !choices.isEmpty()) {
                    Map<String, Object> firstChoice = (Map<String, Object>) choices[0];
                    Map<String, Object> message = (Map<String, Object>) firstChoice.get('message');
                    if (message != null) {
                        parsed.content = (String) message.get('content');
                    }
                }

                // Extract usage stats
                Map<String, Object> usage = (Map<String, Object>) responseMap.get('usage');
                if (usage != null) {
                    Object totalTokens = usage.get('total_tokens');
                    if (totalTokens != null) {
                        parsed.tokensUsed = Integer.valueOf(String.valueOf(totalTokens));
                    }
                }

                parsed.success = true;
            } catch (Exception e) {
                parsed.success = false;
                parsed.errorMessage = providerName + ' response parsing failed: ' + e.getMessage();
            }
        } else {
            parsed.success = false;
            parsed.errorMessage = providerName + ' API returned status ' + res.getStatusCode() + ': ' + res.getBody();
        }

        return parsed;
    }

    // Internal DTO for parsed API response
    private class ParsedAPIResponse {
        public Boolean success = false;
        public String content;
        public Integer tokensUsed = 0;
        public String errorMessage;
    }
}
