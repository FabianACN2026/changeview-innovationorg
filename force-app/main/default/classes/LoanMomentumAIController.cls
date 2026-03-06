/**
 * @description Controller for AI functionality in Loan Momentum LWC components
 * Handles prompt template CRUD and provides data for UI
 * IMPORTANT: This is a NEW class - does NOT modify existing Loan Momentum functionality
 */
public with sharing class LoanMomentumAIController {

    // ============================================
    // PROMPT TEMPLATE OPERATIONS
    // ============================================

    /**
     * Get all active AI prompt templates
     */
    @AuraEnabled(cacheable=true)
    public static List<AI_Prompt_Template__c> getPromptTemplates() {
        return [
            SELECT Id, Name, Template_Type__c, Model__c, Category__c,
                   Expected_Cost_Per_Call__c, Active__c, Data_Detail_Level__c,
                   System_Prompt__c, User_Prompt__c, Max_Tokens__c,
                   Temperature__c, Response_Format__c
            FROM AI_Prompt_Template__c
            WHERE Active__c = true
            WITH SECURITY_ENFORCED
            ORDER BY Category__c, Name
        ];
    }

    /**
     * Get quick-action templates for buttons
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, AI_Prompt_Template__c> getQuickActionTemplates() {
        Map<String, AI_Prompt_Template__c> templateMap = new Map<String, AI_Prompt_Template__c>();

        List<AI_Prompt_Template__c> templates = [
            SELECT Id, Name, Template_Type__c, Model__c
            FROM AI_Prompt_Template__c
            WHERE Active__c = true
              AND Template_Type__c IN ('Risk Analysis', 'Metrics Dashboard', 'Compliance Check', 'Executive Report')
            WITH SECURITY_ENFORCED
            ORDER BY Template_Type__c
        ];

        for (AI_Prompt_Template__c template : templates) {
            templateMap.put(template.Template_Type__c, template);
        }

        return templateMap;
    }

    /**
     * Get a single prompt template by ID
     */
    @AuraEnabled(cacheable=true)
    public static AI_Prompt_Template__c getPromptTemplate(Id templateId) {
        if (templateId == null) {
            return null;
        }
        List<AI_Prompt_Template__c> templates = [
            SELECT Id, Name, Template_Type__c, Model__c, Category__c,
                   Expected_Cost_Per_Call__c, Active__c, Data_Detail_Level__c,
                   System_Prompt__c, User_Prompt__c, Max_Tokens__c,
                   Temperature__c, Response_Format__c
            FROM AI_Prompt_Template__c
            WHERE Id = :templateId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        return templates.isEmpty() ? null : templates[0];
    }

    /**
     * Save or update a prompt template
     */
    @AuraEnabled
    public static Id savePromptTemplate(AI_Prompt_Template__c template) {
        if (template == null) {
            throw new AuraHandledException('Template record is required.');
        }
        try {
            if (template.Id != null) {
                if (!Schema.sObjectType.AI_Prompt_Template__c.isUpdateable()) {
                    throw new AuraHandledException('Insufficient permissions to update prompt templates.');
                }
            } else {
                if (!Schema.sObjectType.AI_Prompt_Template__c.isCreateable()) {
                    throw new AuraHandledException('Insufficient permissions to create prompt templates.');
                }
            }
            upsert template;
            return template.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in savePromptTemplate: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }
    }

    /**
     * Delete a prompt template
     */
    @AuraEnabled
    public static void deletePromptTemplate(Id templateId) {
        if (templateId == null) {
            throw new AuraHandledException('Template ID is required.');
        }
        try {
            if (!Schema.sObjectType.AI_Prompt_Template__c.isDeletable()) {
                throw new AuraHandledException('Insufficient permissions to delete prompt templates.');
            }
            delete [SELECT Id FROM AI_Prompt_Template__c WHERE Id = :templateId WITH SECURITY_ENFORCED];
        } catch (AuraHandledException e) {
            throw e;
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in deletePromptTemplate: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }
    }

    // ============================================
    // ANALYSIS HISTORY
    // ============================================

    /**
     * Get recent AI analyses for a Product Package
     */
    @AuraEnabled(cacheable=true)
    public static List<AI_Analysis_Result__c> getAnalysisHistory(Id productPackageId, Integer limitCount) {
        if (productPackageId == null) {
            return new List<AI_Analysis_Result__c>();
        }
        Integer actualLimit = limitCount != null && limitCount > 0 ? limitCount : 10;

        return [
            SELECT Id, Name, Analysis_Date__c, Prompt_Template__r.Name,
                   Prompt_Template__r.Template_Type__c,
                   Status__c, Tokens_Used__c, Cost__c, User__r.Name,
                   Result_JSON__c, Error_Message__c
            FROM AI_Analysis_Result__c
            WHERE Product_Package__c = :productPackageId
            WITH SECURITY_ENFORCED
            ORDER BY Analysis_Date__c DESC
            LIMIT :actualLimit
        ];
    }

    /**
     * Get total AI usage statistics (all Product Packages) - includes both analysis and chat
     */
    @AuraEnabled(cacheable=true)
    public static AIUsageStats getUsageStatistics() {
        AIUsageStats stats = new AIUsageStats();

        List<AggregateResult> results = [
            SELECT COUNT(Id) totalAnalyses,
                   SUM(Tokens_Used__c) totalTokens,
                   SUM(Cost__c) totalCost
            FROM AI_Analysis_Result__c
            WHERE Status__c = 'Completed'
              AND Analysis_Date__c = THIS_MONTH
            WITH SECURITY_ENFORCED
        ];

        if (!results.isEmpty()) {
            AggregateResult ar = results[0];
            stats.totalAnalyses = ar.get('totalAnalyses') != null ? (Integer)ar.get('totalAnalyses') : 0;
            Decimal tokensDecimal = (Decimal)ar.get('totalTokens');
            stats.totalTokens = tokensDecimal != null ? tokensDecimal.intValue() : 0;
            stats.totalCost = (Decimal)ar.get('totalCost');

            if (stats.totalAnalyses > 0 && stats.totalCost != null) {
                stats.avgCost = stats.totalCost / stats.totalAnalyses;
            }
        }

        return stats;
    }

    /**
     * Get chat-specific usage statistics
     */
    @AuraEnabled(cacheable=true)
    public static AIChatUsageStats getChatUsageStatistics() {
        AIChatUsageStats stats = new AIChatUsageStats();

        List<AggregateResult> results = [
            SELECT COUNT(Id) totalChats,
                   SUM(Tokens_Used__c) totalTokens,
                   SUM(Cost__c) totalCost
            FROM AI_Analysis_Result__c
            WHERE Status__c = 'Completed'
              AND Analysis_Date__c = THIS_MONTH
              AND Is_Chat__c = true
            WITH SECURITY_ENFORCED
        ];

        if (!results.isEmpty()) {
            AggregateResult ar = results[0];
            stats.totalChats = ar.get('totalChats') != null ? (Integer)ar.get('totalChats') : 0;
            Decimal tokensDecimal = (Decimal)ar.get('totalTokens');
            stats.totalTokens = tokensDecimal != null ? tokensDecimal.intValue() : 0;
            stats.totalCost = (Decimal)ar.get('totalCost');

            if (stats.totalChats > 0 && stats.totalCost != null) {
                stats.avgCost = stats.totalCost / stats.totalChats;
            }
        }

        return stats;
    }

    /**
     * Get combined usage statistics (analysis + chat)
     */
    @AuraEnabled(cacheable=true)
    public static CombinedUsageStats getCombinedUsageStatistics() {
        CombinedUsageStats stats = new CombinedUsageStats();

        // Get analysis stats
        stats.analysisStats = getUsageStatistics();

        // Get chat stats
        stats.chatStats = getChatUsageStatistics();

        // Calculate totals
        stats.totalTokens = stats.analysisStats.totalTokens + stats.chatStats.totalTokens;
        stats.totalCost = (stats.analysisStats.totalCost != null ? stats.analysisStats.totalCost : 0)
                        + (stats.chatStats.totalCost != null ? stats.chatStats.totalCost : 0);
        stats.totalInteractions = stats.analysisStats.totalAnalyses + stats.chatStats.totalChats;

        return stats;
    }

    /**
     * Get recent AI analyses (all Product Packages)
     */
    @AuraEnabled(cacheable=true)
    public static List<AI_Analysis_Result__c> getRecentAnalyses(Integer limitCount) {
        Integer actualLimit = limitCount != null && limitCount > 0 ? limitCount : 10;

        return [
            SELECT Id, Name, Analysis_Date__c, Prompt_Template__r.Name,
                   Status__c, Tokens_Used__c, Cost__c, User__r.Name,
                   Product_Package__c
            FROM AI_Analysis_Result__c
            WITH SECURITY_ENFORCED
            ORDER BY Analysis_Date__c DESC
            LIMIT :actualLimit
        ];
    }

    /**
     * Get total AI usage statistics for specific Product Package
     */
    @AuraEnabled(cacheable=true)
    public static AIUsageStats getUsageStats(Id productPackageId) {
        AIUsageStats stats = new AIUsageStats();

        List<AggregateResult> results = [
            SELECT COUNT(Id) totalAnalyses,
                   SUM(Tokens_Used__c) totalTokens,
                   SUM(Cost__c) totalCost
            FROM AI_Analysis_Result__c
            WHERE Product_Package__c = :productPackageId
              AND Status__c = 'Completed'
            WITH SECURITY_ENFORCED
        ];

        if (!results.isEmpty()) {
            AggregateResult ar = results[0];
            // COUNT returns Integer, but SUM returns Decimal - must handle properly
            stats.totalAnalyses = ar.get('totalAnalyses') != null ? (Integer)ar.get('totalAnalyses') : 0;

            // SUM returns Decimal - convert to Integer only if not null
            Decimal tokensDecimal = (Decimal)ar.get('totalTokens');
            stats.totalTokens = tokensDecimal != null ? tokensDecimal.intValue() : 0;

            stats.totalCost = (Decimal)ar.get('totalCost');
        }

        return stats;
    }

    // ============================================
    // PICKLIST OPTIONS
    // ============================================

    /**
     * Get picklist options for template type
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getTemplateTypeOptions() {
        return getPicklistValues('AI_Prompt_Template__c', 'Template_Type__c');
    }

    /**
     * Get picklist options for model
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getModelOptions() {
        return getPicklistValues('AI_Prompt_Template__c', 'Model__c');
    }

    /**
     * Get picklist options for response format
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getResponseFormatOptions() {
        return getPicklistValues('AI_Prompt_Template__c', 'Response_Format__c');
    }

    /**
     * Get picklist options for data detail level
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getDataDetailLevelOptions() {
        return getPicklistValues('AI_Prompt_Template__c', 'Data_Detail_Level__c');
    }

    /**
     * Get picklist options for category
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getCategoryOptions() {
        return getPicklistValues('AI_Prompt_Template__c', 'Category__c');
    }

    /**
     * Get all picklist options at once
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, List<String>> getPicklistOptions() {
        Map<String, List<String>> allOptions = new Map<String, List<String>>();

        allOptions.put('Category__c', getPicklistStringValues('AI_Prompt_Template__c', 'Category__c'));
        allOptions.put('Template_Type__c', getPicklistStringValues('AI_Prompt_Template__c', 'Template_Type__c'));
        allOptions.put('Model__c', getPicklistStringValues('AI_Prompt_Template__c', 'Model__c'));
        allOptions.put('Response_Format__c', getPicklistStringValues('AI_Prompt_Template__c', 'Response_Format__c'));
        allOptions.put('Data_Detail_Level__c', getPicklistStringValues('AI_Prompt_Template__c', 'Data_Detail_Level__c'));

        return allOptions;
    }

    // ============================================
    // AI PROVIDER CONFIGURATION & CONNECTION TESTING
    // ============================================

    /**
     * Get provider picklist options
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getProviderOptions() {
        return getPicklistValues('AI_Configuration__c', 'Provider__c');
    }

    /**
     * Get saved provider configuration (for UI display)
     */
    @AuraEnabled(cacheable=false)
    public static ProviderConfigResult getProviderConfiguration() {
        ProviderConfigResult result = new ProviderConfigResult();

        try {
            List<AI_Configuration__c> configs = [
                SELECT API_Key__c, Provider__c, Azure_Endpoint__c, Azure_Deployment_Name__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!configs.isEmpty()) {
                AI_Configuration__c config = configs[0];
                result.provider = String.isNotBlank(config.Provider__c) ? config.Provider__c : 'OpenAI';
                result.maskedApiKey = String.isNotBlank(config.API_Key__c) ? maskAPIKey(config.API_Key__c) : null;
                result.azureEndpoint = config.Azure_Endpoint__c;
                result.azureDeploymentName = config.Azure_Deployment_Name__c;
                result.hasConfig = true;
            } else {
                result.provider = 'OpenAI';
                result.hasConfig = false;
            }
        } catch (Exception e) {
            System.debug('Error retrieving provider config: ' + e.getMessage());
            result.provider = 'OpenAI';
            result.hasConfig = false;
        }

        return result;
    }

    /**
     * Save provider configuration
     */
    @AuraEnabled
    public static SaveProviderConfigResult saveProviderConfiguration(
        String provider,
        String apiKey,
        String azureEndpoint,
        String azureDeploymentName
    ) {
        SaveProviderConfigResult result = new SaveProviderConfigResult();

        try {
            // Validate API key
            if (String.isBlank(apiKey) || apiKey.length() < 20) {
                result.success = false;
                result.message = 'Invalid API key format. API keys should be at least 20 characters.';
                return result;
            }

            // Validate Azure-specific fields
            if (provider == 'Azure OpenAI') {
                if (String.isBlank(azureEndpoint)) {
                    result.success = false;
                    result.message = 'Azure Endpoint URL is required for Azure OpenAI.';
                    return result;
                }
                if (String.isBlank(azureDeploymentName)) {
                    result.success = false;
                    result.message = 'Azure Deployment Name is required for Azure OpenAI.';
                    return result;
                }
            }

            // Get or create config record
            List<AI_Configuration__c> existingConfigs = [
                SELECT Id, API_Key__c, Provider__c, Azure_Endpoint__c, Azure_Deployment_Name__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            AI_Configuration__c config;
            if (!existingConfigs.isEmpty()) {
                config = existingConfigs[0];
            } else {
                config = new AI_Configuration__c(Name = 'OpenAI');
            }

            // Update all fields
            config.Provider__c = provider;
            config.API_Key__c = apiKey;
            config.Azure_Endpoint__c = azureEndpoint;
            config.Azure_Deployment_Name__c = azureDeploymentName;

            // CRUD check before DML
            if (config.Id != null) {
                if (!Schema.sObjectType.AI_Configuration__c.isUpdateable()) {
                    result.success = false;
                    result.message = 'Insufficient permissions to update AI configuration.';
                    return result;
                }
            } else {
                if (!Schema.sObjectType.AI_Configuration__c.isCreateable()) {
                    result.success = false;
                    result.message = 'Insufficient permissions to create AI configuration.';
                    return result;
                }
            }

            upsert config;

            result.success = true;
            result.message = 'Provider configuration saved successfully';
            result.maskedKey = maskAPIKey(apiKey);

        } catch (Exception e) {
            result.success = false;
            result.message = 'Error saving configuration: ' + e.getMessage();
        }

        return result;
    }

    /**
     * Test connection with provided configuration
     */
    @AuraEnabled
    public static ConnectionTestResult testConnection(
        String provider,
        String apiKey,
        String azureEndpoint,
        String azureDeploymentName
    ) {
        if (provider == 'Azure OpenAI') {
            return testAzureOpenAIConnection(apiKey, azureEndpoint, azureDeploymentName);
        }
        return testOpenAIConnection(apiKey);
    }

    /**
     * Test OpenAI connection with provided API key
     */
    @AuraEnabled
    public static ConnectionTestResult testOpenAIConnection(String apiKey) {
        ConnectionTestResult result = new ConnectionTestResult();

        try {
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://api.openai.com/v1/models');
            req.setMethod('GET');
            req.setHeader('Authorization', 'Bearer ' + apiKey);
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(10000);

            Http http = new Http();
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
                result.success = true;
                result.message = 'Successfully connected to OpenAI API. API key is valid.';
            } else if (res.getStatusCode() == 401) {
                result.success = false;
                result.message = 'Invalid API key. Please check your OpenAI API key and try again.';
            } else {
                result.success = false;
                result.message = 'Connection failed with status code: ' + res.getStatusCode();
            }
        } catch (Exception e) {
            result.success = false;
            result.message = 'Connection error: ' + e.getMessage() + '. Please ensure Remote Site Settings for api.openai.com is configured.';
        }

        return result;
    }

    /**
     * Test Azure OpenAI connection
     */
    @AuraEnabled
    public static ConnectionTestResult testAzureOpenAIConnection(String apiKey, String endpoint, String deploymentName) {
        ConnectionTestResult result = new ConnectionTestResult();

        try {
            // Validate inputs
            if (String.isBlank(endpoint) || String.isBlank(deploymentName)) {
                result.success = false;
                result.message = 'Azure Endpoint and Deployment Name are required.';
                return result;
            }

            // Build Azure endpoint for a simple test call
            String testEndpoint = endpoint;
            if (testEndpoint.endsWith('/')) {
                testEndpoint = testEndpoint.substring(0, testEndpoint.length() - 1);
            }
            // Use deployments endpoint to test connection
            testEndpoint += '/openai/deployments?api-version=2024-02-15-preview';

            HttpRequest req = new HttpRequest();
            req.setEndpoint(testEndpoint);
            req.setMethod('GET');
            req.setHeader('api-key', apiKey);
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(10000);

            Http http = new Http();
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
                result.success = true;
                result.message = 'Successfully connected to Azure OpenAI. Configuration is valid.';
            } else if (res.getStatusCode() == 401 || res.getStatusCode() == 403) {
                result.success = false;
                result.message = 'Authentication failed. Please check your Azure API key.';
            } else if (res.getStatusCode() == 404) {
                result.success = false;
                result.message = 'Endpoint not found. Please verify your Azure resource endpoint URL.';
            } else {
                result.success = false;
                result.message = 'Connection failed with status code: ' + res.getStatusCode() + '. Response: ' + res.getBody();
            }
        } catch (Exception e) {
            result.success = false;
            result.message = 'Connection error: ' + e.getMessage() + '. Please ensure Remote Site Settings for your Azure endpoint is configured.';
        }

        return result;
    }

    /**
     * Test connection using saved configuration
     */
    @AuraEnabled
    public static ConnectionTestResult testSavedConnection() {
        ConnectionTestResult result = new ConnectionTestResult();

        try {
            List<AI_Configuration__c> configs = [
                SELECT API_Key__c, Provider__c, Azure_Endpoint__c, Azure_Deployment_Name__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (configs.isEmpty() || String.isBlank(configs[0].API_Key__c)) {
                result.success = false;
                result.message = 'No API key found. Please save your configuration first.';
                return result;
            }

            AI_Configuration__c config = configs[0];
            String provider = String.isNotBlank(config.Provider__c) ? config.Provider__c : 'OpenAI';

            return testConnection(provider, config.API_Key__c, config.Azure_Endpoint__c, config.Azure_Deployment_Name__c);

        } catch (Exception e) {
            result.success = false;
            result.message = 'Error testing connection: ' + e.getMessage();
        }

        return result;
    }

    /**
     * Save OpenAI API key (legacy method - backward compatible)
     * SECURITY NOTE: In production, this should be stored in Protected Custom Settings or Named Credentials
     */
    @AuraEnabled
    public static SaveAPIKeyResult saveAPIKey(String apiKey) {
        SaveAPIKeyResult result = new SaveAPIKeyResult();

        try {
            // Validate API key format
            if (String.isBlank(apiKey) || apiKey.length() < 20) {
                result.success = false;
                result.message = 'Invalid API key format. OpenAI keys should be at least 20 characters.';
                return result;
            }

            // For MVP: Store in a custom object (in production, use Protected Custom Settings)
            // We'll use AI_Configuration__c custom object
            List<AI_Configuration__c> existingConfigs = [
                SELECT Id, API_Key__c, Provider__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            AI_Configuration__c config;
            if (!existingConfigs.isEmpty()) {
                config = existingConfigs[0];
            } else {
                config = new AI_Configuration__c(Name = 'OpenAI');
            }

            // Store API key - default provider to OpenAI if not set
            config.API_Key__c = apiKey;
            if (String.isBlank(config.Provider__c)) {
                config.Provider__c = 'OpenAI';
            }

            // CRUD check before DML
            if (config.Id != null) {
                if (!Schema.sObjectType.AI_Configuration__c.isUpdateable()) {
                    result.success = false;
                    result.message = 'Insufficient permissions to update AI configuration.';
                    return result;
                }
            } else {
                if (!Schema.sObjectType.AI_Configuration__c.isCreateable()) {
                    result.success = false;
                    result.message = 'Insufficient permissions to create AI configuration.';
                    return result;
                }
            }

            upsert config;

            result.success = true;
            result.message = 'API key saved successfully';
            result.maskedKey = maskAPIKey(apiKey);

        } catch (Exception e) {
            result.success = false;
            result.message = 'Error saving API key: ' + e.getMessage();
        }

        return result;
    }

    /**
     * Get saved API key (masked for UI display)
     */
    @AuraEnabled(cacheable=false)
    public static String getSavedAPIKey() {
        try {
            List<AI_Configuration__c> configs = [
                SELECT API_Key__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!configs.isEmpty() && String.isNotBlank(configs[0].API_Key__c)) {
                return maskAPIKey(configs[0].API_Key__c);
            }
        } catch (Exception e) {
            System.debug('Error retrieving API key: ' + e.getMessage());
        }

        return null;
    }

    /**
     * Get full API key for backend operations (not exposed to UI)
     */
    private static String getFullAPIKey() {
        try {
            List<AI_Configuration__c> configs = [
                SELECT API_Key__c
                FROM AI_Configuration__c
                WHERE Name = 'OpenAI'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!configs.isEmpty()) {
                return configs[0].API_Key__c;
            }
        } catch (Exception e) {
            System.debug('Error retrieving API key: ' + e.getMessage());
        }

        return null;
    }

    /**
     * Mask API key for UI display (show only last 4 characters)
     */
    private static String maskAPIKey(String apiKey) {
        if (String.isBlank(apiKey) || apiKey.length() < 8) {
            return '••••••••';
        }

        Integer visibleChars = 4;
        String masked = apiKey.substring(0, apiKey.length() - visibleChars).replaceAll('.', '•');
        String visible = apiKey.substring(apiKey.length() - visibleChars);

        return masked + visible;
    }

    // ============================================
    // HELPER METHODS
    // ============================================

    private static List<PicklistOption> getPicklistValues(String objectName, String fieldName) {
        List<PicklistOption> options = new List<PicklistOption>();

        Schema.SObjectType sobType = Schema.getGlobalDescribe().get(objectName);
        if (sobType == null) return options;

        Schema.DescribeSObjectResult sobDescribe = sobType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = sobDescribe.fields.getMap();

        if (!fieldMap.containsKey(fieldName)) return options;

        Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldName).getDescribe();
        List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();

        for (Schema.PicklistEntry entry : picklistValues) {
            if (entry.isActive()) {
                options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
            }
        }

        return options;
    }

    private static List<String> getPicklistStringValues(String objectName, String fieldName) {
        List<String> values = new List<String>();

        Schema.SObjectType sobType = Schema.getGlobalDescribe().get(objectName);
        if (sobType == null) return values;

        Schema.DescribeSObjectResult sobDescribe = sobType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = sobDescribe.fields.getMap();

        if (!fieldMap.containsKey(fieldName)) return values;

        Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldName).getDescribe();
        List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();

        for (Schema.PicklistEntry entry : picklistValues) {
            if (entry.isActive()) {
                values.add(entry.getValue());
            }
        }

        return values;
    }

    // ============================================
    // DTOs
    // ============================================

    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    public class AIUsageStats {
        @AuraEnabled public Integer totalAnalyses = 0;
        @AuraEnabled public Integer totalTokens = 0;
        @AuraEnabled public Decimal totalCost = 0;
        @AuraEnabled public Decimal avgCost = 0;
    }

    public class AIChatUsageStats {
        @AuraEnabled public Integer totalChats = 0;
        @AuraEnabled public Integer totalTokens = 0;
        @AuraEnabled public Decimal totalCost = 0;
        @AuraEnabled public Decimal avgCost = 0;
    }

    public class CombinedUsageStats {
        @AuraEnabled public AIUsageStats analysisStats;
        @AuraEnabled public AIChatUsageStats chatStats;
        @AuraEnabled public Integer totalTokens = 0;
        @AuraEnabled public Decimal totalCost = 0;
        @AuraEnabled public Integer totalInteractions = 0;
    }

    public class ConnectionTestResult {
        @AuraEnabled public Boolean success = false;
        @AuraEnabled public String message = '';
    }

    public class SaveAPIKeyResult {
        @AuraEnabled public Boolean success = false;
        @AuraEnabled public String message = '';
        @AuraEnabled public String maskedKey = '';
    }

    public class ProviderConfigResult {
        @AuraEnabled public String provider = 'OpenAI';
        @AuraEnabled public String maskedApiKey;
        @AuraEnabled public String azureEndpoint;
        @AuraEnabled public String azureDeploymentName;
        @AuraEnabled public Boolean hasConfig = false;
    }

    public class SaveProviderConfigResult {
        @AuraEnabled public Boolean success = false;
        @AuraEnabled public String message = '';
        @AuraEnabled public String maskedKey = '';
    }
}
