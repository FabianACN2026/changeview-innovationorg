/**
 * @description Comprehensive test class for AI Service and AI Controller components.
 * Tests LoanMomentumAIService and LoanMomentumAIController with full coverage
 * including HttpCalloutMock for OpenAI/Azure API calls, provider configuration,
 * connection testing, analysis history, chat functionality, and all DTOs.
 */
@isTest
private class LoanMomentumAIServiceTest {

    // ============================================================
    // HTTP CALLOUT MOCKS
    // ============================================================

    /**
     * Mock for successful OpenAI API response (models endpoint - connection test)
     */
    private class OpenAIConnectionSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"data":[{"id":"gpt-4","object":"model"}]}');
            return res;
        }
    }

    /**
     * Mock for failed OpenAI connection (401 Unauthorized)
     */
    private class OpenAIConnectionUnauthorizedMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(401);
            res.setBody('{"error":{"message":"Invalid API key"}}');
            return res;
        }
    }

    /**
     * Mock for OpenAI connection with unexpected status code
     */
    private class OpenAIConnectionErrorMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }

    /**
     * Mock for successful Azure OpenAI connection test
     */
    private class AzureConnectionSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"data":[{"id":"gpt-4"}]}');
            return res;
        }
    }

    /**
     * Mock for Azure OpenAI 401/403 auth failure
     */
    private class AzureConnectionAuthFailMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(401);
            res.setBody('{"error":{"message":"Unauthorized"}}');
            return res;
        }
    }

    /**
     * Mock for Azure OpenAI 404 not found
     */
    private class AzureConnection404Mock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(404);
            res.setBody('Not Found');
            return res;
        }
    }

    /**
     * Mock for Azure OpenAI unexpected status
     */
    private class AzureConnectionOtherErrorMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(503);
            res.setBody('Service Unavailable');
            return res;
        }
    }

    /**
     * Mock for successful OpenAI chat completion (analysis/chat)
     */
    private class OpenAIChatSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(
                '{' +
                    '"choices": [{' +
                        '"message": {' +
                            '"role": "assistant",' +
                            '"content": "{\\"risk_level\\": \\"medium\\", \\"summary\\": \\"Analysis complete\\"}"' +
                        '}' +
                    '}],' +
                    '"usage": {' +
                        '"prompt_tokens": 100,' +
                        '"completion_tokens": 50,' +
                        '"total_tokens": 150' +
                    '}' +
                '}'
            );
            return res;
        }
    }

    /**
     * Mock for failed OpenAI chat completion (API error)
     */
    private class OpenAIChatFailMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(429);
            res.setBody('{"error":{"message":"Rate limit exceeded","type":"rate_limit_error"}}');
            return res;
        }
    }

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        // Create AI Prompt Templates for multiple types
        AI_Prompt_Template__c riskTemplate = new AI_Prompt_Template__c(
            Name = 'Test Risk Analysis',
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
        insert riskTemplate;

        AI_Prompt_Template__c execTemplate = new AI_Prompt_Template__c(
            Name = 'Test Executive Report',
            Template_Type__c = 'Executive Report',
            System_Prompt__c = 'You are an executive advisor.',
            User_Prompt__c = 'Summarize package {{PRODUCT_PACKAGE_DATA}}',
            Model__c = 'gpt-4',
            Max_Tokens__c = 2000,
            Temperature__c = 0.5,
            Response_Format__c = 'Text',
            Data_Detail_Level__c = 'FULL',
            Active__c = true,
            Category__c = 'General'
        );
        insert execTemplate;

        // Create inactive template (should not be returned in active queries)
        AI_Prompt_Template__c inactiveTemplate = new AI_Prompt_Template__c(
            Name = 'Inactive Template',
            Template_Type__c = 'Compliance Check',
            System_Prompt__c = 'You are a compliance officer.',
            User_Prompt__c = 'Check compliance: {loanData}',
            Model__c = 'gpt-3.5-turbo',
            Active__c = false,
            Category__c = 'Compliance'
        );
        insert inactiveTemplate;

        // Create Product Package with loan and cache data for AI analysis tests
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage('AI Test Package');

        LLC_BI__Loan__c loan = TestDataFactory.createLoan()
            .withName('AI Test Loan')
            .withProductPackage(pp)
            .noRelatedRecords()
            .build();

        // Create per-loan cache record (what loadLoanComparisonsForProductPackage returns)
        String loanCacheKey = String.valueOf(pp.Id) + '_' + String.valueOf(loan.Id);
        Loan_Momentum_Cache__c loanCache = new Loan_Momentum_Cache__c(
            Product_Package__c = pp.Id,
            Cache_Payload__c = '[{"proposedLoanId":"' + loan.Id + '","existingLoanId":null,"hasDifferences":true,' +
                '"loanSections":[{"label":"Loan Name","proposedValue":"AI Test Loan","existingValue":"Old Loan","hasDifference":true},' +
                '{"label":"Loan Amount","proposedValue":"$500,000","existingValue":"$400,000","hasDifference":true}]}]',
            Status__c = 'READY',
            Unique_Key__c = loanCacheKey,
            Cache_Type__c = 'LOAN_COMPARISON',
            Expires_At__c = Datetime.now().addDays(1),
            Last_Built_On__c = Datetime.now()
        );
        insert loanCache;

        // Create PP-level cache record (separate from per-loan)
        String ppCacheKey = String.valueOf(pp.Id);
        Loan_Momentum_Cache__c ppCache = new Loan_Momentum_Cache__c(
            Product_Package__c = pp.Id,
            Cache_Payload__c = '{"name":"AI Test Package","productPackageId":"' + pp.Id + '","fields":[{"label":"Name","value":"AI Test Package"}],"sections":[]}',
            Status__c = 'READY',
            Unique_Key__c = ppCacheKey,
            Cache_Type__c = 'LOAN_COMPARISON',
            Expires_At__c = Datetime.now().addDays(1),
            Last_Built_On__c = Datetime.now()
        );
        insert ppCache;

        // Create completed analysis result for history/stats tests
        AI_Analysis_Result__c analysisResult = new AI_Analysis_Result__c(
            Product_Package__c = pp.Id,
            Prompt_Template__c = riskTemplate.Id,
            Analysis_Date__c = System.now(),
            User__c = UserInfo.getUserId(),
            Status__c = 'Completed',
            Tokens_Used__c = 500,
            Cost__c = 0.05,
            Result_JSON__c = '{"risk_level":"medium"}'
        );
        insert analysisResult;

        // Create a chat usage record
        AI_Analysis_Result__c chatResult = new AI_Analysis_Result__c(
            Product_Package__c = pp.Id,
            Analysis_Date__c = System.now(),
            User__c = UserInfo.getUserId(),
            Status__c = 'Completed',
            Tokens_Used__c = 200,
            Cost__c = 0.02,
            Is_Chat__c = true,
            Result_JSON__c = '{"type":"chat","userMessage":"test chat"}'
        );
        insert chatResult;
    }

    // ============================================================
    // PROMPT TEMPLATE CRUD TESTS
    // ============================================================

    @isTest
    static void testGetPromptTemplates() {
        Test.startTest();
        List<AI_Prompt_Template__c> templates = LoanMomentumAIController.getPromptTemplates();
        Test.stopTest();

        Assert.isNotNull(templates, 'Should return templates');
        Assert.areEqual(2, templates.size(), 'Should return only active templates (not inactive)');
    }

    @isTest
    static void testGetQuickActionTemplates() {
        Test.startTest();
        Map<String, AI_Prompt_Template__c> templateMap = LoanMomentumAIController.getQuickActionTemplates();
        Test.stopTest();

        Assert.isNotNull(templateMap, 'Should return template map');
        Assert.isTrue(templateMap.containsKey('Risk Analysis'), 'Should contain Risk Analysis');
        Assert.isTrue(templateMap.containsKey('Executive Report'), 'Should contain Executive Report');
        Assert.isFalse(templateMap.containsKey('Compliance Check'), 'Should not contain inactive Compliance Check');
    }

    @isTest
    static void testGetPromptTemplate_ValidId() {
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        AI_Prompt_Template__c result = LoanMomentumAIController.getPromptTemplate(template.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return template');
        Assert.areEqual('Test Risk Analysis', result.Name, 'Template name should match');
        Assert.areEqual('Risk Analysis', result.Template_Type__c, 'Template type should match');
    }

    @isTest
    static void testGetPromptTemplate_NullId() {
        Test.startTest();
        AI_Prompt_Template__c result = LoanMomentumAIController.getPromptTemplate(null);
        Test.stopTest();

        Assert.isNull(result, 'Should return null for null ID');
    }

    @isTest
    static void testGetPromptTemplate_InactiveTemplate() {
        // Inactive templates should not be returned by getPromptTemplate (WHERE Active__c = true)
        AI_Prompt_Template__c inactiveTemplate = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Inactive Template' LIMIT 1];

        Test.startTest();
        AI_Prompt_Template__c result = LoanMomentumAIController.getPromptTemplate(inactiveTemplate.Id);
        Test.stopTest();

        Assert.isNull(result, 'Should return null for inactive template');
    }

    @isTest
    static void testSavePromptTemplate_Create() {
        AI_Prompt_Template__c newTemplate = new AI_Prompt_Template__c(
            Name = 'Brand New Template',
            Template_Type__c = 'Metrics Dashboard',
            System_Prompt__c = 'Test system prompt',
            User_Prompt__c = 'Test user prompt with {loanData}',
            Model__c = 'gpt-4',
            Active__c = true
        );

        Test.startTest();
        Id templateId = LoanMomentumAIController.savePromptTemplate(newTemplate);
        Test.stopTest();

        Assert.isNotNull(templateId, 'Should return template ID');
        AI_Prompt_Template__c saved = [SELECT Id, Name FROM AI_Prompt_Template__c WHERE Id = :templateId];
        Assert.areEqual('Brand New Template', saved.Name, 'Template should be saved');
    }

    @isTest
    static void testSavePromptTemplate_Update() {
        AI_Prompt_Template__c existing = [SELECT Id, Name FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];
        existing.Name = 'Updated Risk Analysis';

        Test.startTest();
        Id templateId = LoanMomentumAIController.savePromptTemplate(existing);
        Test.stopTest();

        Assert.areEqual(existing.Id, templateId, 'Should return same ID for update');
        AI_Prompt_Template__c updated = [SELECT Id, Name FROM AI_Prompt_Template__c WHERE Id = :templateId];
        Assert.areEqual('Updated Risk Analysis', updated.Name, 'Template should be updated');
    }

    @isTest
    static void testSavePromptTemplate_NullThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            LoanMomentumAIController.savePromptTemplate(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
            Assert.isTrue(e.getMessage().contains('Template record is required'), 'Should throw correct error message');
        }
        Test.stopTest();

        Assert.isTrue(exceptionThrown, 'Should throw AuraHandledException for null template');
    }

    @isTest
    static void testDeletePromptTemplate() {
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Inactive Template' LIMIT 1];

        Test.startTest();
        LoanMomentumAIController.deletePromptTemplate(template.Id);
        Test.stopTest();

        List<AI_Prompt_Template__c> remaining = [SELECT Id FROM AI_Prompt_Template__c WHERE Id = :template.Id];
        Assert.areEqual(0, remaining.size(), 'Template should be deleted');
    }

    @isTest
    static void testDeletePromptTemplate_NullThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            LoanMomentumAIController.deletePromptTemplate(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
            Assert.isTrue(e.getMessage().contains('Template ID is required'), 'Should throw correct error message');
        }
        Test.stopTest();

        Assert.isTrue(exceptionThrown, 'Should throw AuraHandledException for null ID');
    }

    // ============================================================
    // ANALYSIS HISTORY TESTS
    // ============================================================

    @isTest
    static void testGetAnalysisHistory_ValidPP() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        List<AI_Analysis_Result__c> history = LoanMomentumAIController.getAnalysisHistory(pp.Id, 10);
        Test.stopTest();

        Assert.isNotNull(history, 'Should return history list');
        Assert.isTrue(history.size() > 0, 'Should have at least one analysis result');
    }

    @isTest
    static void testGetAnalysisHistory_NullPP() {
        Test.startTest();
        List<AI_Analysis_Result__c> history = LoanMomentumAIController.getAnalysisHistory(null, 10);
        Test.stopTest();

        Assert.isNotNull(history, 'Should return empty list, not null');
        Assert.areEqual(0, history.size(), 'Should return empty list for null PP');
    }

    @isTest
    static void testGetAnalysisHistory_NullLimit() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        List<AI_Analysis_Result__c> history = LoanMomentumAIController.getAnalysisHistory(pp.Id, null);
        Test.stopTest();

        Assert.isNotNull(history, 'Should return history with default limit');
    }

    @isTest
    static void testGetAnalysisHistory_ZeroLimit() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        List<AI_Analysis_Result__c> history = LoanMomentumAIController.getAnalysisHistory(pp.Id, 0);
        Test.stopTest();

        Assert.isNotNull(history, 'Should return history with default limit when zero');
    }

    // ============================================================
    // USAGE STATISTICS TESTS
    // ============================================================

    @isTest
    static void testGetUsageStatistics() {
        Test.startTest();
        LoanMomentumAIController.AIUsageStats stats = LoanMomentumAIController.getUsageStatistics();
        Test.stopTest();

        Assert.isNotNull(stats, 'Should return stats object');
        // We have completed results created in test setup (this month)
        Assert.isTrue(stats.totalAnalyses >= 0, 'Total analyses should be non-negative');
    }

    @isTest
    static void testGetChatUsageStatistics() {
        Test.startTest();
        LoanMomentumAIController.AIChatUsageStats stats = LoanMomentumAIController.getChatUsageStatistics();
        Test.stopTest();

        Assert.isNotNull(stats, 'Should return chat stats object');
        Assert.isTrue(stats.totalChats >= 0, 'Total chats should be non-negative');
    }

    @isTest
    static void testGetCombinedUsageStatistics() {
        Test.startTest();
        LoanMomentumAIController.CombinedUsageStats stats = LoanMomentumAIController.getCombinedUsageStatistics();
        Test.stopTest();

        Assert.isNotNull(stats, 'Should return combined stats');
        Assert.isNotNull(stats.analysisStats, 'Should have analysis stats');
        Assert.isNotNull(stats.chatStats, 'Should have chat stats');
        Assert.isTrue(stats.totalInteractions >= 0, 'Total interactions should be non-negative');
    }

    @isTest
    static void testGetRecentAnalyses_WithLimit() {
        Test.startTest();
        List<AI_Analysis_Result__c> analyses = LoanMomentumAIController.getRecentAnalyses(5);
        Test.stopTest();

        Assert.isNotNull(analyses, 'Should return analyses list');
        Assert.isTrue(analyses.size() > 0, 'Should have at least one analysis');
    }

    @isTest
    static void testGetRecentAnalyses_NullLimit() {
        Test.startTest();
        List<AI_Analysis_Result__c> analyses = LoanMomentumAIController.getRecentAnalyses(null);
        Test.stopTest();

        Assert.isNotNull(analyses, 'Should return analyses with default limit');
    }

    @isTest
    static void testGetUsageStats_SpecificPP() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIController.AIUsageStats stats = LoanMomentumAIController.getUsageStats(pp.Id);
        Test.stopTest();

        Assert.isNotNull(stats, 'Should return stats object');
    }

    @isTest
    static void testGetUsageStats_NullPP() {
        Test.startTest();
        LoanMomentumAIController.AIUsageStats stats = LoanMomentumAIController.getUsageStats(null);
        Test.stopTest();

        Assert.isNotNull(stats, 'Should return stats object even for null PP');
        Assert.areEqual(0, stats.totalAnalyses, 'Should have 0 analyses for null PP');
    }

    // ============================================================
    // PICKLIST OPTIONS TESTS
    // ============================================================

    @isTest
    static void testGetTemplateTypeOptions() {
        Test.startTest();
        List<LoanMomentumAIController.PicklistOption> options = LoanMomentumAIController.getTemplateTypeOptions();
        Test.stopTest();

        Assert.isNotNull(options, 'Should return template type options');
        Assert.isTrue(!options.isEmpty(), 'Should have at least one option');
    }

    @isTest
    static void testGetModelOptions() {
        Test.startTest();
        List<LoanMomentumAIController.PicklistOption> options = LoanMomentumAIController.getModelOptions();
        Test.stopTest();

        Assert.isNotNull(options, 'Should return model options');
        Assert.isTrue(!options.isEmpty(), 'Should have at least one model option');
    }

    @isTest
    static void testGetResponseFormatOptions() {
        Test.startTest();
        List<LoanMomentumAIController.PicklistOption> options = LoanMomentumAIController.getResponseFormatOptions();
        Test.stopTest();

        Assert.isNotNull(options, 'Should return response format options');
    }

    @isTest
    static void testGetDataDetailLevelOptions() {
        Test.startTest();
        List<LoanMomentumAIController.PicklistOption> options = LoanMomentumAIController.getDataDetailLevelOptions();
        Test.stopTest();

        Assert.isNotNull(options, 'Should return data detail level options');
    }

    @isTest
    static void testGetCategoryOptions() {
        Test.startTest();
        List<LoanMomentumAIController.PicklistOption> options = LoanMomentumAIController.getCategoryOptions();
        Test.stopTest();

        Assert.isNotNull(options, 'Should return category options');
    }

    @isTest
    static void testGetPicklistOptions_AllAtOnce() {
        Test.startTest();
        Map<String, List<String>> allOptions = LoanMomentumAIController.getPicklistOptions();
        Test.stopTest();

        Assert.isNotNull(allOptions, 'Should return all picklist options map');
        Assert.isTrue(allOptions.containsKey('Category__c'), 'Should contain Category__c');
        Assert.isTrue(allOptions.containsKey('Template_Type__c'), 'Should contain Template_Type__c');
        Assert.isTrue(allOptions.containsKey('Model__c'), 'Should contain Model__c');
        Assert.isTrue(allOptions.containsKey('Response_Format__c'), 'Should contain Response_Format__c');
        Assert.isTrue(allOptions.containsKey('Data_Detail_Level__c'), 'Should contain Data_Detail_Level__c');
    }

    @isTest
    static void testGetProviderOptions() {
        Test.startTest();
        List<LoanMomentumAIController.PicklistOption> options = LoanMomentumAIController.getProviderOptions();
        Test.stopTest();

        Assert.isNotNull(options, 'Should return provider options');
    }

    // ============================================================
    // PROVIDER CONFIGURATION TESTS
    // ============================================================

    @isTest
    static void testGetProviderConfiguration_NoConfig() {
        Test.startTest();
        LoanMomentumAIController.ProviderConfigResult result = LoanMomentumAIController.getProviderConfiguration();
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result object');
        Assert.isFalse(result.hasConfig, 'Should not have config when none exists');
        Assert.areEqual('OpenAI', result.provider, 'Should default to OpenAI');
    }

    @isTest
    static void testGetProviderConfiguration_WithOpenAIConfig() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-12345678901234567890');

        Test.startTest();
        LoanMomentumAIController.ProviderConfigResult result = LoanMomentumAIController.getProviderConfiguration();
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result object');
        Assert.isTrue(result.hasConfig, 'Should have config');
        Assert.areEqual('OpenAI', result.provider, 'Provider should be OpenAI');
        Assert.isNotNull(result.maskedApiKey, 'Should have masked API key');
    }

    @isTest
    static void testGetProviderConfiguration_WithAzureConfig() {
        TestDataFactory.createAzureAIConfiguration(
            'azure-key-12345678901234567890',
            'https://myresource.openai.azure.com',
            'gpt4-deployment'
        );

        Test.startTest();
        LoanMomentumAIController.ProviderConfigResult result = LoanMomentumAIController.getProviderConfiguration();
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result object');
        Assert.isTrue(result.hasConfig, 'Should have config');
        Assert.areEqual('Azure OpenAI', result.provider, 'Provider should be Azure OpenAI');
        Assert.areEqual('https://myresource.openai.azure.com', result.azureEndpoint, 'Azure endpoint should match');
        Assert.areEqual('gpt4-deployment', result.azureDeploymentName, 'Azure deployment name should match');
    }

    @isTest
    static void testSaveProviderConfiguration_OpenAI() {
        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'OpenAI',
                'sk-valid-key-123456789012345',
                null,
                null
            );
        Test.stopTest();

        Assert.isTrue(result.success, 'Should save successfully');
        Assert.isNotNull(result.maskedKey, 'Should return masked key');
        Assert.isTrue(result.message.contains('saved'), 'Message should indicate success');
    }

    @isTest
    static void testSaveProviderConfiguration_AzureOpenAI() {
        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'Azure OpenAI',
                'azure-key-1234567890123456',
                'https://myresource.openai.azure.com',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isTrue(result.success, 'Should save Azure config successfully');
    }

    @isTest
    static void testSaveProviderConfiguration_InvalidApiKey() {
        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'OpenAI',
                'short',
                null,
                null
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with short API key');
        Assert.isTrue(result.message.contains('Invalid API key'), 'Should indicate invalid key');
    }

    @isTest
    static void testSaveProviderConfiguration_BlankApiKey() {
        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'OpenAI',
                '',
                null,
                null
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with blank API key');
    }

    @isTest
    static void testSaveProviderConfiguration_AzureMissingEndpoint() {
        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'Azure OpenAI',
                'azure-key-1234567890123456',
                null,
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail when Azure endpoint is missing');
        Assert.isTrue(result.message.contains('Azure Endpoint'), 'Should mention missing endpoint');
    }

    @isTest
    static void testSaveProviderConfiguration_AzureMissingDeployment() {
        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'Azure OpenAI',
                'azure-key-1234567890123456',
                'https://myresource.openai.azure.com',
                null
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail when Azure deployment name is missing');
        Assert.isTrue(result.message.contains('Deployment Name'), 'Should mention missing deployment');
    }

    @isTest
    static void testSaveProviderConfiguration_UpdateExisting() {
        // Create initial config
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-old-key-1234567890123456');

        Test.startTest();
        LoanMomentumAIController.SaveProviderConfigResult result =
            LoanMomentumAIController.saveProviderConfiguration(
                'OpenAI',
                'sk-new-key-1234567890123456',
                null,
                null
            );
        Test.stopTest();

        Assert.isTrue(result.success, 'Should update existing config successfully');
        // Verify only one config record exists
        Integer configCount = [SELECT COUNT() FROM AI_Configuration__c WHERE Name = 'OpenAI'];
        Assert.areEqual(1, configCount, 'Should have exactly one config record');
    }

    // ============================================================
    // CONNECTION TEST METHODS
    // ============================================================

    @isTest
    static void testTestOpenAIConnection_Success() {
        Test.setMock(HttpCalloutMock.class, new OpenAIConnectionSuccessMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testOpenAIConnection('sk-valid-key-123456789012345');
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed with valid response');
        Assert.isTrue(result.message.contains('Successfully connected'), 'Should indicate success');
    }

    @isTest
    static void testTestOpenAIConnection_Unauthorized() {
        Test.setMock(HttpCalloutMock.class, new OpenAIConnectionUnauthorizedMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testOpenAIConnection('sk-invalid-key');
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with 401');
        Assert.isTrue(result.message.contains('Invalid API key'), 'Should indicate invalid key');
    }

    @isTest
    static void testTestOpenAIConnection_ServerError() {
        Test.setMock(HttpCalloutMock.class, new OpenAIConnectionErrorMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testOpenAIConnection('sk-valid-key-123456789012345');
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with 500');
        Assert.isTrue(result.message.contains('500'), 'Should mention status code');
    }

    @isTest
    static void testTestAzureOpenAIConnection_Success() {
        Test.setMock(HttpCalloutMock.class, new AzureConnectionSuccessMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-key-123456',
                'https://myresource.openai.azure.com',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed with valid Azure response');
        Assert.isTrue(result.message.contains('Successfully connected'), 'Should indicate Azure success');
    }

    @isTest
    static void testTestAzureOpenAIConnection_AuthFailure() {
        Test.setMock(HttpCalloutMock.class, new AzureConnectionAuthFailMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-bad-key',
                'https://myresource.openai.azure.com',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with auth error');
        Assert.isTrue(result.message.contains('Authentication failed'), 'Should indicate auth failure');
    }

    @isTest
    static void testTestAzureOpenAIConnection_NotFound() {
        Test.setMock(HttpCalloutMock.class, new AzureConnection404Mock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-key-123456',
                'https://badresource.openai.azure.com',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with 404');
        Assert.isTrue(result.message.contains('not found'), 'Should indicate endpoint not found');
    }

    @isTest
    static void testTestAzureOpenAIConnection_OtherError() {
        Test.setMock(HttpCalloutMock.class, new AzureConnectionOtherErrorMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-key-123456',
                'https://myresource.openai.azure.com',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with 503');
        Assert.isTrue(result.message.contains('503'), 'Should mention status code');
    }

    @isTest
    static void testTestAzureOpenAIConnection_MissingEndpoint() {
        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-key-123456',
                '',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail when endpoint is blank');
        Assert.isTrue(result.message.contains('required'), 'Should indicate fields are required');
    }

    @isTest
    static void testTestAzureOpenAIConnection_MissingDeployment() {
        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-key-123456',
                'https://myresource.openai.azure.com',
                ''
            );
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail when deployment name is blank');
    }

    @isTest
    static void testTestAzureOpenAIConnection_EndpointWithTrailingSlash() {
        Test.setMock(HttpCalloutMock.class, new AzureConnectionSuccessMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testAzureOpenAIConnection(
                'azure-key-123456',
                'https://myresource.openai.azure.com/',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isTrue(result.success, 'Should handle trailing slash in endpoint');
    }

    @isTest
    static void testTestConnection_RoutesToOpenAI() {
        Test.setMock(HttpCalloutMock.class, new OpenAIConnectionSuccessMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testConnection('OpenAI', 'sk-valid-key-123', null, null);
        Test.stopTest();

        Assert.isTrue(result.success, 'Should route to OpenAI and succeed');
    }

    @isTest
    static void testTestConnection_RoutesToAzure() {
        Test.setMock(HttpCalloutMock.class, new AzureConnectionSuccessMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testConnection(
                'Azure OpenAI',
                'azure-key-123456',
                'https://myresource.openai.azure.com',
                'gpt4-deployment'
            );
        Test.stopTest();

        Assert.isTrue(result.success, 'Should route to Azure and succeed');
    }

    @isTest
    static void testTestSavedConnection_NoConfig() {
        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testSavedConnection();
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail when no config saved');
        Assert.isTrue(result.message.contains('No API key'), 'Should indicate no key found');
    }

    @isTest
    static void testTestSavedConnection_WithSavedConfig() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-saved-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIConnectionSuccessMock());

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testSavedConnection();
        Test.stopTest();

        Assert.isTrue(result.success, 'Should use saved config and succeed');
    }

    @isTest
    static void testTestSavedConnection_BlankApiKey() {
        // Create config with blank API key
        AI_Configuration__c config = new AI_Configuration__c(
            Name = 'OpenAI',
            Provider__c = 'OpenAI',
            API_Key__c = ''
        );
        insert config;

        Test.startTest();
        LoanMomentumAIController.ConnectionTestResult result =
            LoanMomentumAIController.testSavedConnection();
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with blank API key');
    }

    // ============================================================
    // SAVE/GET API KEY (Legacy) TESTS
    // ============================================================

    @isTest
    static void testSaveAPIKey_Valid() {
        Test.startTest();
        LoanMomentumAIController.SaveAPIKeyResult result =
            LoanMomentumAIController.saveAPIKey('sk-valid-key-1234567890123456');
        Test.stopTest();

        Assert.isTrue(result.success, 'Should save API key successfully');
        Assert.isNotNull(result.maskedKey, 'Should return masked key');
        Assert.isTrue(result.message.contains('saved'), 'Should indicate success');
    }

    @isTest
    static void testSaveAPIKey_TooShort() {
        Test.startTest();
        LoanMomentumAIController.SaveAPIKeyResult result =
            LoanMomentumAIController.saveAPIKey('short');
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with short key');
        Assert.isTrue(result.message.contains('Invalid API key'), 'Should indicate invalid format');
    }

    @isTest
    static void testSaveAPIKey_Blank() {
        Test.startTest();
        LoanMomentumAIController.SaveAPIKeyResult result =
            LoanMomentumAIController.saveAPIKey('');
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with blank key');
    }

    @isTest
    static void testSaveAPIKey_UpdateExisting() {
        // Create initial config
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-old-key-1234567890123456');

        Test.startTest();
        LoanMomentumAIController.SaveAPIKeyResult result =
            LoanMomentumAIController.saveAPIKey('sk-new-key-1234567890123456');
        Test.stopTest();

        Assert.isTrue(result.success, 'Should update existing key');
        Integer configCount = [SELECT COUNT() FROM AI_Configuration__c WHERE Name = 'OpenAI'];
        Assert.areEqual(1, configCount, 'Should still have exactly one config record');
    }

    @isTest
    static void testGetSavedAPIKey_Exists() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');

        Test.startTest();
        String maskedKey = LoanMomentumAIController.getSavedAPIKey();
        Test.stopTest();

        Assert.isNotNull(maskedKey, 'Should return masked key');
        // Verify key is masked (should end with last 4 chars)
        Assert.isTrue(maskedKey.endsWith('7890'), 'Should show last 4 chars');
    }

    @isTest
    static void testGetSavedAPIKey_NotExists() {
        Test.startTest();
        String maskedKey = LoanMomentumAIController.getSavedAPIKey();
        Test.stopTest();

        Assert.isNull(maskedKey, 'Should return null when no key exists');
    }

    // ============================================================
    // AI SERVICE - analyzeProductPackage TESTS
    // ============================================================

    @isTest
    static void testAnalyzeProductPackage_NullPP() {
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(null, template.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result');
        Assert.isFalse(result.success, 'Should fail without PP ID');
        Assert.areEqual('Product Package ID is required.', result.errorMessage, 'Should have correct error');
    }

    @isTest
    static void testAnalyzeProductPackage_NullTemplate() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, null);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result');
        Assert.isFalse(result.success, 'Should fail without template ID');
        Assert.areEqual('Template ID is required.', result.errorMessage, 'Should have correct error');
    }

    @isTest
    static void testAnalyzeProductPackage_NoConfig() {
        // No AI_Configuration__c record exists
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, template.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result');
        Assert.isFalse(result.success, 'Should fail without AI config');
        Assert.isTrue(result.errorMessage.contains('API key not configured'), 'Should mention API key');
    }

    @isTest
    static void testAnalyzeProductPackage_SuccessWithOpenAI() {
        // Create AI configuration
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, template.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result');
        Assert.isTrue(result.success, 'Should succeed with mock');
        Assert.isNotNull(result.content, 'Should have content');
        Assert.isNotNull(result.analysisId, 'Should have saved analysis record');
        Assert.isTrue(result.tokensUsed > 0, 'Should have tokens used');
    }

    @isTest
    static void testAnalyzeProductPackage_SuccessWithAzure() {
        // Create Azure configuration
        TestDataFactory.createAzureAIConfiguration(
            'azure-key-12345678901234567890',
            'https://myresource.openai.azure.com',
            'gpt4-deployment'
        );
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, template.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result');
        Assert.isTrue(result.success, 'Should succeed with Azure mock');
    }

    @isTest
    static void testAnalyzeProductPackage_AzureMissingEndpoint() {
        // Create Azure config without endpoint/deployment
        AI_Configuration__c config = new AI_Configuration__c(
            Name = 'OpenAI',
            Provider__c = 'Azure OpenAI',
            API_Key__c = 'azure-key-12345678901234567890'
            // Missing Azure_Endpoint__c and Azure_Deployment_Name__c
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, template.Id);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail without Azure endpoint');
        Assert.isTrue(result.errorMessage.contains('Azure OpenAI requires'), 'Should mention Azure config');
    }

    @isTest
    static void testAnalyzeProductPackage_ApiFailure() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatFailMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, template.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'Should return result');
        Assert.isFalse(result.success, 'Should fail with API error');
        Assert.isNotNull(result.analysisId, 'Should still save failed analysis record');
    }

    @isTest
    static void testAnalyzeProductPackage_WithLegacyPlaceholder() {
        // Test the {{PRODUCT_PACKAGE_DATA}} placeholder format (Executive Report template)
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Executive Report' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(pp.Id, template.Id);
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed with legacy placeholder format');
    }

    @isTest
    static void testAnalyzeProductPackage_NoCacheData() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');

        // Create PP without any cache data
        LLC_BI__Product_Package__c emptyPP = TestDataFactory.createProductPackage('Empty PP');
        AI_Prompt_Template__c template = [SELECT Id FROM AI_Prompt_Template__c WHERE Name = 'Test Risk Analysis' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.AnalysisResult result =
            LoanMomentumAIService.analyzeProductPackage(emptyPP.Id, template.Id);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail without cache data');
        Assert.isTrue(result.errorMessage.contains('cached comparison data') || result.errorMessage.contains('No cached'),
            'Should mention missing cache data');
    }

    // ============================================================
    // AI SERVICE - chatWithLoanData TESTS
    // ============================================================

    @isTest
    static void testChatWithLoanData_NullPP() {
        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(null, 'Tell me about the loans', null);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail without PP ID');
        Assert.areEqual('Product Package ID is required.', result.errorMessage, 'Error message should match');
    }

    @isTest
    static void testChatWithLoanData_BlankMessage() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, '', null);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with blank message');
        Assert.areEqual('Message is required.', result.errorMessage, 'Error message should match');
    }

    @isTest
    static void testChatWithLoanData_NoConfig() {
        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'What is the risk?', null);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail without AI config');
        Assert.isTrue(result.errorMessage.contains('API key not configured'), 'Should mention missing config');
    }

    @isTest
    static void testChatWithLoanData_SuccessOpenAI() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'What are the key risks?', null);
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed with mock');
        Assert.isNotNull(result.content, 'Should have content');
        Assert.isTrue(result.tokensUsed > 0, 'Should have tokens used');
    }

    @isTest
    static void testChatWithLoanData_SuccessAzure() {
        TestDataFactory.createAzureAIConfiguration(
            'azure-key-12345678901234567890',
            'https://myresource.openai.azure.com',
            'gpt4-deployment'
        );
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'Analyze risk factors', null);
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed with Azure mock');
    }

    @isTest
    static void testChatWithLoanData_WithConversationHistory() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        String history = '[' +
            '{"role":"user","content":"What is the total exposure?"},' +
            '{"role":"assistant","content":"The total exposure is $500,000."}' +
        ']';

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'And the risk rating?', history);
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed with conversation history');
    }

    @isTest
    static void testChatWithLoanData_WithInvalidHistory() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        // Pass invalid JSON as history - should be handled gracefully
        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'What is the risk?', 'not-valid-json');
        Test.stopTest();

        Assert.isTrue(result.success, 'Should still succeed even with invalid history JSON');
    }

    @isTest
    static void testChatWithLoanData_AzureMissingConfig() {
        AI_Configuration__c config = new AI_Configuration__c(
            Name = 'OpenAI',
            Provider__c = 'Azure OpenAI',
            API_Key__c = 'azure-key-12345678901234567890'
        );
        insert config;

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'What is the risk?', null);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail without Azure endpoint/deployment');
    }

    @isTest
    static void testChatWithLoanData_NoCacheData() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');

        LLC_BI__Product_Package__c emptyPP = TestDataFactory.createProductPackage('Empty Chat PP');

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(emptyPP.Id, 'Analyze loans', null);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail without cache data');
    }

    @isTest
    static void testChatWithLoanData_ApiFailure() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatFailMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'What is the risk?', null);
        Test.stopTest();

        Assert.isFalse(result.success, 'Should fail with API error');
        Assert.isNotNull(result.errorMessage, 'Should have error message');
    }

    @isTest
    static void testChatWithLoanData_WithSystemMessageInHistory() {
        TestDataFactory.createAIConfiguration('OpenAI', 'sk-test-key-12345678901234567890');
        Test.setMock(HttpCalloutMock.class, new OpenAIChatSuccessMock());

        LLC_BI__Product_Package__c pp = [SELECT Id FROM LLC_BI__Product_Package__c WHERE Name = 'AI Test Package' LIMIT 1];

        // History with system message that should be skipped
        String history = '[' +
            '{"role":"system","content":"Old system prompt"},' +
            '{"role":"user","content":"What is the total exposure?"},' +
            '{"role":"assistant","content":"The total exposure is $500,000."}' +
        ']';

        Test.startTest();
        LoanMomentumAIService.ChatResponse result =
            LoanMomentumAIService.chatWithLoanData(pp.Id, 'Follow up question', history);
        Test.stopTest();

        Assert.isTrue(result.success, 'Should succeed and skip system messages in history');
    }

    // ============================================================
    // DTO COVERAGE TESTS
    // ============================================================

    @isTest
    static void testPicklistOptionDto() {
        LoanMomentumAIController.PicklistOption option =
            new LoanMomentumAIController.PicklistOption('Test Label', 'test_value');

        Assert.areEqual('Test Label', option.label, 'Label should match');
        Assert.areEqual('test_value', option.value, 'Value should match');
    }

    @isTest
    static void testAIUsageStatsDto() {
        LoanMomentumAIController.AIUsageStats stats = new LoanMomentumAIController.AIUsageStats();
        stats.totalAnalyses = 10;
        stats.totalTokens = 5000;
        stats.totalCost = 0.50;
        stats.avgCost = 0.05;

        Assert.areEqual(10, stats.totalAnalyses, 'totalAnalyses should match');
        Assert.areEqual(5000, stats.totalTokens, 'totalTokens should match');
        Assert.areEqual(0.50, stats.totalCost, 'totalCost should match');
        Assert.areEqual(0.05, stats.avgCost, 'avgCost should match');
    }

    @isTest
    static void testAIChatUsageStatsDto() {
        LoanMomentumAIController.AIChatUsageStats stats = new LoanMomentumAIController.AIChatUsageStats();
        stats.totalChats = 5;
        stats.totalTokens = 2500;
        stats.totalCost = 0.25;
        stats.avgCost = 0.05;

        Assert.areEqual(5, stats.totalChats, 'totalChats should match');
        Assert.areEqual(2500, stats.totalTokens, 'totalTokens should match');
        Assert.areEqual(0.25, stats.totalCost, 'totalCost should match');
        Assert.areEqual(0.05, stats.avgCost, 'avgCost should match');
    }

    @isTest
    static void testCombinedUsageStatsDto() {
        LoanMomentumAIController.CombinedUsageStats stats = new LoanMomentumAIController.CombinedUsageStats();
        stats.analysisStats = new LoanMomentumAIController.AIUsageStats();
        stats.chatStats = new LoanMomentumAIController.AIChatUsageStats();
        stats.totalTokens = 10000;
        stats.totalCost = 1.00;
        stats.totalInteractions = 15;

        Assert.isNotNull(stats.analysisStats, 'analysisStats should not be null');
        Assert.isNotNull(stats.chatStats, 'chatStats should not be null');
        Assert.areEqual(10000, stats.totalTokens, 'totalTokens should match');
        Assert.areEqual(1.00, stats.totalCost, 'totalCost should match');
        Assert.areEqual(15, stats.totalInteractions, 'totalInteractions should match');
    }

    @isTest
    static void testConnectionTestResultDto() {
        LoanMomentumAIController.ConnectionTestResult result = new LoanMomentumAIController.ConnectionTestResult();
        result.success = true;
        result.message = 'Connected successfully';

        Assert.isTrue(result.success, 'success should be true');
        Assert.areEqual('Connected successfully', result.message, 'message should match');
    }

    @isTest
    static void testSaveAPIKeyResultDto() {
        LoanMomentumAIController.SaveAPIKeyResult result = new LoanMomentumAIController.SaveAPIKeyResult();
        result.success = true;
        result.message = 'Key saved';
        result.maskedKey = '****1234';

        Assert.isTrue(result.success, 'success should be true');
        Assert.areEqual('Key saved', result.message, 'message should match');
        Assert.areEqual('****1234', result.maskedKey, 'maskedKey should match');
    }

    @isTest
    static void testProviderConfigResultDto() {
        LoanMomentumAIController.ProviderConfigResult result = new LoanMomentumAIController.ProviderConfigResult();
        result.provider = 'Azure OpenAI';
        result.maskedApiKey = '****5678';
        result.azureEndpoint = 'https://test.openai.azure.com';
        result.azureDeploymentName = 'gpt4';
        result.hasConfig = true;

        Assert.areEqual('Azure OpenAI', result.provider, 'provider should match');
        Assert.areEqual('****5678', result.maskedApiKey, 'maskedApiKey should match');
        Assert.areEqual('https://test.openai.azure.com', result.azureEndpoint, 'azureEndpoint should match');
        Assert.areEqual('gpt4', result.azureDeploymentName, 'azureDeploymentName should match');
        Assert.isTrue(result.hasConfig, 'hasConfig should be true');
    }

    @isTest
    static void testSaveProviderConfigResultDto() {
        LoanMomentumAIController.SaveProviderConfigResult result = new LoanMomentumAIController.SaveProviderConfigResult();
        result.success = true;
        result.message = 'Config saved';
        result.maskedKey = '****9012';

        Assert.isTrue(result.success, 'success should be true');
        Assert.areEqual('Config saved', result.message, 'message should match');
        Assert.areEqual('****9012', result.maskedKey, 'maskedKey should match');
    }

    @isTest
    static void testAnalysisResultDto() {
        LoanMomentumAIService.AnalysisResult result = new LoanMomentumAIService.AnalysisResult();
        result.success = true;
        result.errorMessage = null;
        result.analysisId = 'a0x000000000001';
        result.content = '{"analysis":"test"}';
        result.tokensUsed = 500;
        result.cost = 0.05;

        Assert.isTrue(result.success, 'success should be true');
        Assert.isNull(result.errorMessage, 'errorMessage should be null');
        Assert.areEqual('a0x000000000001', result.analysisId, 'analysisId should match');
        Assert.areEqual('{"analysis":"test"}', result.content, 'content should match');
        Assert.areEqual(500, result.tokensUsed, 'tokensUsed should match');
        Assert.areEqual(0.05, result.cost, 'cost should match');
    }

    @isTest
    static void testChatResponseDto() {
        LoanMomentumAIService.ChatResponse response = new LoanMomentumAIService.ChatResponse();
        response.success = true;
        response.content = 'This is the AI response';
        response.errorMessage = null;
        response.tokensUsed = 150;

        Assert.isTrue(response.success, 'success should be true');
        Assert.areEqual('This is the AI response', response.content, 'content should match');
        Assert.isNull(response.errorMessage, 'errorMessage should be null');
        Assert.areEqual(150, response.tokensUsed, 'tokensUsed should match');
    }

    @isTest
    static void testOpenAIResponseDto() {
        LoanMomentumAIService.OpenAIResponse response = new LoanMomentumAIService.OpenAIResponse();
        response.success = true;
        response.content = 'AI generated content';
        response.tokensUsed = 200;
        response.cost = 0.02;
        response.errorMessage = null;

        Assert.isTrue(response.success, 'success should be true');
        Assert.areEqual('AI generated content', response.content, 'content should match');
        Assert.areEqual(200, response.tokensUsed, 'tokensUsed should match');
        Assert.areEqual(0.02, response.cost, 'cost should match');
        Assert.isNull(response.errorMessage, 'errorMessage should be null');
    }

    // ============================================================
    // DTO DEFAULT VALUES TESTS
    // ============================================================

    @isTest
    static void testDtoDefaultValues() {
        // Test that DTOs initialize with proper defaults
        LoanMomentumAIController.AIUsageStats stats = new LoanMomentumAIController.AIUsageStats();
        Assert.areEqual(0, stats.totalAnalyses, 'Default totalAnalyses should be 0');
        Assert.areEqual(0, stats.totalTokens, 'Default totalTokens should be 0');
        Assert.areEqual(0, stats.totalCost, 'Default totalCost should be 0');
        Assert.areEqual(0, stats.avgCost, 'Default avgCost should be 0');

        LoanMomentumAIController.AIChatUsageStats chatStats = new LoanMomentumAIController.AIChatUsageStats();
        Assert.areEqual(0, chatStats.totalChats, 'Default totalChats should be 0');

        LoanMomentumAIController.ConnectionTestResult connResult = new LoanMomentumAIController.ConnectionTestResult();
        Assert.isFalse(connResult.success, 'Default success should be false');
        Assert.areEqual('', connResult.message, 'Default message should be empty string');

        LoanMomentumAIController.SaveAPIKeyResult keyResult = new LoanMomentumAIController.SaveAPIKeyResult();
        Assert.isFalse(keyResult.success, 'Default success should be false');
        Assert.areEqual('', keyResult.message, 'Default message should be empty string');
        Assert.areEqual('', keyResult.maskedKey, 'Default maskedKey should be empty string');

        LoanMomentumAIController.ProviderConfigResult provResult = new LoanMomentumAIController.ProviderConfigResult();
        Assert.areEqual('OpenAI', provResult.provider, 'Default provider should be OpenAI');
        Assert.isFalse(provResult.hasConfig, 'Default hasConfig should be false');

        LoanMomentumAIController.SaveProviderConfigResult saveProvResult = new LoanMomentumAIController.SaveProviderConfigResult();
        Assert.isFalse(saveProvResult.success, 'Default success should be false');

        LoanMomentumAIService.AnalysisResult analysisResult = new LoanMomentumAIService.AnalysisResult();
        Assert.isFalse(analysisResult.success, 'Default success should be false');
        Assert.areEqual(0, analysisResult.tokensUsed, 'Default tokensUsed should be 0');
        Assert.areEqual(0, analysisResult.cost, 'Default cost should be 0');

        LoanMomentumAIService.ChatResponse chatResponse = new LoanMomentumAIService.ChatResponse();
        Assert.isFalse(chatResponse.success, 'Default success should be false');

        LoanMomentumAIService.OpenAIResponse openAIResponse = new LoanMomentumAIService.OpenAIResponse();
        Assert.isFalse(openAIResponse.success, 'Default success should be false');
        Assert.areEqual(0, openAIResponse.tokensUsed, 'Default tokensUsed should be 0');
        Assert.areEqual(0, openAIResponse.cost, 'Default cost should be 0');
    }
}
