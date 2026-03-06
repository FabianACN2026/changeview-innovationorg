/**
 * @description Test class for LoanMomentumAIAnalysisPrintController
 * Covers constructor initialization, template type detection,
 * JSON parsing for all template types, and wrapper classes.
 */
@isTest
private class LMomentumAIAnalysisPrintCtrlTest {

    // ============================================================
    // TEST SETUP
    // ============================================================

    @TestSetup
    static void makeData() {
        LLC_BI__Product_Package__c pp = TestDataFactory.createProductPackage('AI Print PP');

        // Create AI Prompt Template
        AI_Prompt_Template__c template = new AI_Prompt_Template__c(
            Name = 'Test Risk Analysis',
            Template_Type__c = 'Risk Analysis',
            System_Prompt__c = 'You are a risk analyst.',
            User_Prompt__c = 'Analyze this data.',
            Model__c = 'gpt-4',
            Active__c = true
        );
        insert template;

        // Create AI Analysis Result with Risk Analysis JSON
        AI_Analysis_Result__c result = new AI_Analysis_Result__c(
            Product_Package__c = pp.Id,
            Prompt_Template__c = template.Id,
            Analysis_Date__c = System.now(),
            User__c = UserInfo.getUserId(),
            Status__c = 'Completed',
            Result_JSON__c = getRiskAnalysisJson()
        );
        insert result;
    }

    // ============================================================
    // CONSTRUCTOR TESTS
    // ============================================================

    @isTest
    static void testConstructor_WithLogId() {
        AI_Analysis_Result__c result = [SELECT Id FROM AI_Analysis_Result__c LIMIT 1];

        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('logId', result.Id);
        ApexPages.currentPage().getParameters().put('templateType', 'Risk Analysis');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl, 'Controller should be initialized');
        Assert.areEqual('Risk Analysis', ctrl.templateType, 'Template type should be set');
        Assert.isNotNull(ctrl.generatedBy, 'generatedBy should be set');
        Assert.isNotNull(ctrl.generatedDateText, 'generatedDateText should be set');
        Assert.isNotNull(ctrl.productPackageName, 'productPackageName should be set from log');
    }

    @isTest
    static void testConstructor_WithJsonData() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getRiskAnalysisJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Risk Analysis');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl, 'Controller should be initialized');
        Assert.isTrue(ctrl.isRiskAnalysis, 'Should be Risk Analysis template');
        Assert.isNotNull(ctrl.summary, 'Summary should be parsed');
    }

    @isTest
    static void testConstructor_NoParameters() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl, 'Controller should be initialized even without parameters');
        Assert.isNotNull(ctrl.redFlags, 'Collections should be initialized');
        Assert.isNotNull(ctrl.keyFindings, 'Collections should be initialized');
        Assert.isNotNull(ctrl.recommendations, 'Collections should be initialized');
    }

    // ============================================================
    // TEMPLATE TYPE DETECTION TESTS
    // ============================================================

    @isTest
    static void testIsRiskAnalysis() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('templateType', 'Risk Analysis');

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isRiskAnalysis, 'Should detect Risk Analysis');
        Assert.isFalse(ctrl.isExecutiveReport, 'Should not be Executive Report');
        Assert.isFalse(ctrl.isComplianceCheck, 'Should not be Compliance Check');
        Assert.isFalse(ctrl.isMetricsDashboard, 'Should not be Metrics Dashboard');
    }

    @isTest
    static void testIsExecutiveReport() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getExecutiveReportJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Executive Report');

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isExecutiveReport, 'Should detect Executive Report');
        Assert.isFalse(ctrl.isRiskAnalysis, 'Should not be Risk Analysis');
    }

    @isTest
    static void testIsComplianceCheck() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getComplianceCheckJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Compliance Check');

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isComplianceCheck, 'Should detect Compliance Check');
    }

    @isTest
    static void testIsMetricsDashboard() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getMetricsDashboardJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Metrics Dashboard');

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isMetricsDashboard, 'Should detect Metrics Dashboard');
    }

    @isTest
    static void testIsComparisonSummary() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('templateType', 'Comparison Summary');
        ApexPages.currentPage().getParameters().put('data', '{"summary":"test"}');

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isComparisonSummary, 'Should detect Comparison Summary');
    }

    @isTest
    static void testIsAnomalyDetection() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('templateType', 'Anomaly Detection');
        ApexPages.currentPage().getParameters().put('data', '{"summary":"test"}');

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isAnomalyDetection, 'Should detect Anomaly Detection');
    }

    @isTest
    static void testTemplateType_CaseInsensitive() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('templateType', '  risk analysis  ');
        ApexPages.currentPage().getParameters().put('data', getRiskAnalysisJson());

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isTrue(ctrl.isRiskAnalysis, 'Should detect Risk Analysis case-insensitively with whitespace');
    }

    @isTest
    static void testTemplateType_Null() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isFalse(ctrl.isRiskAnalysis, 'isRiskAnalysis should be false for null templateType');
        Assert.isFalse(ctrl.isExecutiveReport, 'isExecutiveReport should be false');
    }

    // ============================================================
    // JSON PARSING TESTS
    // ============================================================

    @isTest
    static void testParseRiskAnalysis() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getRiskAnalysisJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Risk Analysis');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl.summary, 'Summary should be parsed');
        Assert.isNotNull(ctrl.overallRiskScore, 'Risk score should be parsed');
        Assert.isTrue(ctrl.hasRedFlags, 'Should have red flags');
        Assert.isTrue(ctrl.hasKeyFindings, 'Should have key findings');
        Assert.isTrue(ctrl.hasRecommendations, 'Should have recommendations');
    }

    @isTest
    static void testParseExecutiveReport() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getExecutiveReportJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Executive Report');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl.summary, 'Summary should be parsed');
    }

    @isTest
    static void testParseComplianceCheck() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getComplianceCheckJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Compliance Check');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl.complianceStatus, 'Compliance status should be parsed');
    }

    @isTest
    static void testParseMetricsDashboard() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', getMetricsDashboardJson());
        ApexPages.currentPage().getParameters().put('templateType', 'Metrics Dashboard');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl.portfolioSummary, 'Portfolio summary should be parsed');
    }

    @isTest
    static void testParseGenericAnalysis() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', '{"summary":"Generic analysis","sections":[{"title":"Section 1","content":"Content 1"}]}');
        ApexPages.currentPage().getParameters().put('templateType', 'Unknown Type');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        Assert.isNotNull(ctrl.summary, 'Summary should be parsed for generic type');
    }

    @isTest
    static void testParseInvalidJson() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('data', 'not valid json');
        ApexPages.currentPage().getParameters().put('templateType', 'Risk Analysis');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        // Should not throw; should set fallback summary
        Assert.isNotNull(ctrl.summary, 'Should have fallback summary on parse error');
        Assert.isTrue(ctrl.summary.contains('Error'), 'Summary should indicate parse error');
    }

    @isTest
    static void testLoadFromAnalysisLog_InvalidId() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);
        // Use a valid-format but non-existent Id
        ApexPages.currentPage().getParameters().put('logId', '000000000000000AAA');
        ApexPages.currentPage().getParameters().put('templateType', 'Risk Analysis');

        Test.startTest();
        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();
        Test.stopTest();

        // Should not throw; log record not found so no data loaded
        Assert.isNotNull(ctrl, 'Controller should initialize without error');
    }

    // ============================================================
    // BOOLEAN HELPER PROPERTIES TESTS
    // ============================================================

    @isTest
    static void testBooleanHelpers_EmptyCollections() {
        PageReference pageRef = Page.LoanMomentumAIAnalysisPrintPage;
        Test.setCurrentPage(pageRef);

        LoanMomentumAIAnalysisPrintController ctrl = new LoanMomentumAIAnalysisPrintController();

        Assert.isFalse(ctrl.hasRedFlags, 'hasRedFlags should be false for empty list');
        Assert.isFalse(ctrl.hasKeyFindings, 'hasKeyFindings should be false for empty list');
        Assert.isFalse(ctrl.hasRecommendations, 'hasRecommendations should be false');
        Assert.isFalse(ctrl.hasKeyHighlights, 'hasKeyHighlights should be false');
        Assert.isFalse(ctrl.hasMaterialRisks, 'hasMaterialRisks should be false');
        Assert.isFalse(ctrl.hasStrategicRecommendations, 'hasStrategicRecommendations should be false');
        Assert.isFalse(ctrl.hasComplianceConcerns, 'hasComplianceConcerns should be false');
        Assert.isFalse(ctrl.hasPolicyIssues, 'hasPolicyIssues should be false');
        Assert.isFalse(ctrl.hasDocumentationGaps, 'hasDocumentationGaps should be false');
        Assert.isFalse(ctrl.hasRemediationRecommendations, 'hasRemediationRecommendations should be false');
        Assert.isFalse(ctrl.hasNotableFindings, 'hasNotableFindings should be false');
        Assert.isFalse(ctrl.hasPerformanceMetrics, 'hasPerformanceMetrics should be false');
        Assert.isFalse(ctrl.hasTrendObservations, 'hasTrendObservations should be false');
        Assert.isFalse(ctrl.hasImprovementOpportunities, 'hasImprovementOpportunities should be false');
        Assert.isFalse(ctrl.hasGenericSections, 'hasGenericSections should be false');
        Assert.isFalse(ctrl.hasLoanLevelAnalysis, 'hasLoanLevelAnalysis should be false');
        Assert.isFalse(ctrl.hasWatchlistRecommendations, 'hasWatchlistRecommendations should be false');
        Assert.isFalse(ctrl.hasSignificantChanges, 'hasSignificantChanges should be false');
        Assert.isFalse(ctrl.hasLoanComparisonTable, 'hasLoanComparisonTable should be false');
        Assert.isFalse(ctrl.hasApprovalConditions, 'hasApprovalConditions should be false');
        Assert.isFalse(ctrl.hasLargestIncreases, 'hasLargestIncreases should be false');
        Assert.isFalse(ctrl.hasLargestDecreases, 'hasLargestDecreases should be false');
        Assert.isFalse(ctrl.hasUnchangedConcerns, 'hasUnchangedConcerns should be false');
        Assert.isFalse(ctrl.hasRiskHeatMap, 'hasRiskHeatMap should be false');
        Assert.isFalse(ctrl.hasRmActionItems, 'hasRmActionItems should be false');
        Assert.isFalse(ctrl.hasCreditActionItems, 'hasCreditActionItems should be false');
        Assert.isFalse(ctrl.hasRiskCommitteeItems, 'hasRiskCommitteeItems should be false');
        Assert.isFalse(ctrl.hasPpKeyDealTerms, 'hasPpKeyDealTerms should be false');
        Assert.isFalse(ctrl.hasPpMaterialChanges, 'hasPpMaterialChanges should be false');
        Assert.isFalse(ctrl.hasPpRelatedDataObservations, 'hasPpRelatedDataObservations should be false');
        Assert.isFalse(ctrl.hasCreditLimitBreaches, 'hasCreditLimitBreaches should be false');
        Assert.isFalse(ctrl.hasPricingExceptions, 'hasPricingExceptions should be false');
        Assert.isFalse(ctrl.hasTenorExceptions, 'hasTenorExceptions should be false');
        Assert.isFalse(ctrl.hasLargeExposures, 'hasLargeExposures should be false');
        Assert.isFalse(ctrl.hasConcentrationBreaches, 'hasConcentrationBreaches should be false');
        Assert.isFalse(ctrl.hasFinancialCovenants, 'hasFinancialCovenants should be false');
        Assert.isFalse(ctrl.hasNonFinancialCovenants, 'hasNonFinancialCovenants should be false');
    }

    // ============================================================
    // WRAPPER CLASS TESTS
    // ============================================================

    @isTest
    static void testKeyFindingWrapper() {
        LoanMomentumAIAnalysisPrintController.KeyFinding kf = new LoanMomentumAIAnalysisPrintController.KeyFinding();
        kf.finding = 'High concentration risk';
        kf.impact = 'Potential portfolio loss';
        kf.severity = 'High';
        kf.severityClass = 'slds-text-color_error';
        kf.affectedLoans = new List<String>{ 'Loan A', 'Loan B' };

        Assert.areEqual('High concentration risk', kf.finding, 'finding should be accessible');
        Assert.isTrue(kf.hasAffectedLoans, 'hasAffectedLoans should be true');
    }

    @isTest
    static void testRecommendationWrapper() {
        LoanMomentumAIAnalysisPrintController.Recommendation rec = new LoanMomentumAIAnalysisPrintController.Recommendation();
        rec.recommendation = 'Increase collateral';
        rec.rationale = 'LTV ratio exceeds threshold';
        rec.priority = 'High';
        rec.priorityClass = 'slds-badge_error';

        Assert.areEqual('Increase collateral', rec.recommendation, 'recommendation should be accessible');
    }

    @isTest
    static void testRiskCategoryWrapper() {
        LoanMomentumAIAnalysisPrintController.RiskCategory rc = new LoanMomentumAIAnalysisPrintController.RiskCategory();
        rc.name = 'Credit Risk';
        rc.score = '7';
        rc.scoreClass = 'risk-high';
        rc.description = 'High credit risk exposure';
        rc.factors = new List<String>{ 'Low DSCR', 'High LTV' };

        Assert.areEqual('Credit Risk', rc.name, 'name should be accessible');
        Assert.isTrue(rc.hasFactors, 'hasFactors should be true');
    }

    @isTest
    static void testMetricItemWrapper() {
        LoanMomentumAIAnalysisPrintController.MetricItem mi = new LoanMomentumAIAnalysisPrintController.MetricItem();
        mi.label = 'DSCR';
        mi.value = '1.25';
        mi.trend = 'up';
        mi.trendClass = 'trend-positive';

        Assert.areEqual('DSCR', mi.label, 'label should be accessible');
    }

    @isTest
    static void testGenericSectionWrapper() {
        LoanMomentumAIAnalysisPrintController.GenericSection gs = new LoanMomentumAIAnalysisPrintController.GenericSection();
        gs.title = 'Summary';
        gs.content = 'This is a summary.';
        gs.items = new List<String>{ 'Item 1', 'Item 2' };

        Assert.isTrue(gs.hasItems, 'hasItems should be true');
        Assert.isTrue(gs.hasContent, 'hasContent should be true');
    }

    @isTest
    static void testLoanAnalysisWrapper() {
        LoanMomentumAIAnalysisPrintController.LoanAnalysis la = new LoanMomentumAIAnalysisPrintController.LoanAnalysis();
        la.loanId = '001000000000001';
        la.loanName = 'Test Loan';
        la.riskScore = '6';
        la.riskScoreClass = 'risk-medium';
        la.keyChanges = new List<LoanMomentumAIAnalysisPrintController.LoanChange>();
        la.childLoanCount = 2;
        la.childLoanTotalLimit = '$1,000,000';
        la.childLoanUtilization = '75%';
        la.childLoanConcerns = new List<String>{ 'High utilization' };

        Assert.isFalse(la.hasKeyChanges, 'hasKeyChanges should be false for empty list');
        Assert.isTrue(la.hasChildLoanConcerns, 'hasChildLoanConcerns should be true');
    }

    @isTest
    static void testLoanChangeWrapper() {
        LoanMomentumAIAnalysisPrintController.LoanChange lc = new LoanMomentumAIAnalysisPrintController.LoanChange();
        lc.fieldName = 'Amount';
        lc.proposedValue = '$1,500,000';
        lc.existingValue = '$1,000,000';
        lc.impact = 'Positive';
        lc.impactClass = 'impact-positive';

        Assert.areEqual('Amount', lc.fieldName, 'fieldName should be accessible');
    }

    @isTest
    static void testWatchlistItemWrapper() {
        LoanMomentumAIAnalysisPrintController.WatchlistItem wi = new LoanMomentumAIAnalysisPrintController.WatchlistItem();
        wi.loanId = '001000000000001';
        wi.loanName = 'Watchlist Loan';
        wi.reason = 'Deteriorating DSCR';
        wi.monitoringFrequency = 'Monthly';
        wi.keyMetrics = new List<String>{ 'DSCR: 1.05', 'LTV: 85%' };

        Assert.isTrue(wi.hasKeyMetrics, 'hasKeyMetrics should be true');
    }

    @isTest
    static void testSignificantChangeWrapper() {
        LoanMomentumAIAnalysisPrintController.SignificantChange sc = new LoanMomentumAIAnalysisPrintController.SignificantChange();
        sc.loanId = '001000000000001';
        sc.loanName = 'Changed Loan';
        sc.fieldName = 'Amount';
        sc.proposedValue = '$2M';
        sc.existingValue = '$1M';
        sc.changePercent = '+100%';
        sc.riskImpact = 'High';
        sc.impactClass = 'impact-high';

        Assert.areEqual('+100%', sc.changePercent, 'changePercent should be accessible');
    }

    @isTest
    static void testApprovalConditionWrapper() {
        LoanMomentumAIAnalysisPrintController.ApprovalCondition ac = new LoanMomentumAIAnalysisPrintController.ApprovalCondition();
        ac.condition = 'Updated financial statements';
        ac.category = 'Documentation';
        ac.status = 'Pending';
        ac.statusClass = 'status-pending';

        Assert.areEqual('Pending', ac.status, 'status should be accessible');
    }

    @isTest
    static void testLoanComparisonRowWrapper() {
        LoanMomentumAIAnalysisPrintController.LoanComparisonRow lcr = new LoanMomentumAIAnalysisPrintController.LoanComparisonRow();
        lcr.loanName = 'Test Loan';
        lcr.loanId = '001000000000001';
        lcr.proposedAmount = '$1.5M';
        lcr.existingAmount = '$1M';
        lcr.changePct = '+50%';
        lcr.riskGrade = 'BB';
        lcr.keyConcern = 'High LTV';

        Assert.isTrue(lcr.hasConcern, 'hasConcern should be true for non-None concern');

        lcr.keyConcern = 'None';
        Assert.isFalse(lcr.hasConcern, 'hasConcern should be false for None');

        lcr.keyConcern = '';
        Assert.isFalse(lcr.hasConcern, 'hasConcern should be false for blank');
    }

    @isTest
    static void testMaterialChangeWrapper() {
        LoanMomentumAIAnalysisPrintController.MaterialChange mc = new LoanMomentumAIAnalysisPrintController.MaterialChange();
        mc.loanName = 'Test Loan';
        mc.fieldLabel = 'Amount';
        mc.fromValue = '$1M';
        mc.toValue = '$1.5M';
        mc.changePct = '+50%';
        mc.materiality = 'Moderate';
        mc.changeClass = 'risk-moderate';

        Assert.areEqual('+50%', mc.changePct, 'changePct should be accessible');
    }

    @isTest
    static void testRiskHeatMapRowWrapper() {
        LoanMomentumAIAnalysisPrintController.RiskHeatMapRow row = new LoanMomentumAIAnalysisPrintController.RiskHeatMapRow();
        row.loanName = 'Loan A';
        row.creditRisk = 'High';
        row.creditRiskClass = 'risk-high';
        row.concentrationRisk = 'Medium';
        row.concentrationRiskClass = 'risk-medium';
        row.collateralRisk = 'Low';
        row.collateralRiskClass = 'risk-low';
        row.structuralRisk = 'Low';
        row.structuralRiskClass = 'risk-low';
        row.overallRisk = 'High';
        row.overallRiskClass = 'risk-high';

        Assert.areEqual('High', row.creditRisk, 'creditRisk should be accessible');
    }

    // ============================================================
    // JSON HELPER METHODS
    // ============================================================

    private static String getRiskAnalysisJson() {
        return '{' +
            '"summary":"Portfolio shows moderate risk with 2 loans requiring attention.",' +
            '"overall_risk_score":"6.5",' +
            '"portfolio_metrics":{"total_loans_analyzed":5,"high_risk_loans":1},' +
            '"red_flags":["High LTV on Loan A","Deteriorating DSCR trend"],' +
            '"key_findings":[{"finding":"Concentration risk in CRE sector","impact":"Potential loss","severity":"High"}],' +
            '"recommendations":[{"recommendation":"Increase monitoring frequency","priority":"High","rationale":"Deteriorating metrics"}],' +
            '"risk_categories":{"credit_risk":{"score":"7","description":"Elevated credit risk"}}' +
        '}';
    }

    private static String getExecutiveReportJson() {
        return '{' +
            '"summary":"Executive summary of the portfolio.",' +
            '"portfolio_overview":"The portfolio consists of 5 commercial loans.",' +
            '"key_highlights":["Strong collateral coverage","Diversified sector exposure"],' +
            '"material_risks":["Interest rate sensitivity","Concentration in real estate"],' +
            '"credit_recommendation":"Approve with Conditions",' +
            '"confidence_level":"High",' +
            '"total_exposure":"$15,000,000",' +
            '"strategic_recommendations":[{"recommendation":"Diversify portfolio","priority":"Medium"}]' +
        '}';
    }

    private static String getComplianceCheckJson() {
        return '{' +
            '"summary":"Compliance review completed.",' +
            '"compliance_status":"Conditional Pass",' +
            '"compliance_concerns":["Documentation gaps identified"],' +
            '"policy_issues":["Tenor exceeds policy limit for one loan"],' +
            '"documentation_gaps":["Missing updated financial statements"],' +
            '"internal_policy_compliance":{"status":"Warning","credit_limit_breaches":[]},' +
            '"regulatory_compliance":{"status":"Pass"},' +
            '"covenant_monitoring":{"status":"Pass","financial_covenants":[],"non_financial_covenants":[]}' +
        '}';
    }

    private static String getMetricsDashboardJson() {
        return '{' +
            '"summary":"Dashboard summary.",' +
            '"portfolio_summary":"Portfolio metrics overview.",' +
            '"notable_findings":[{"finding":"Strong DSCR coverage","impact":"Positive","severity":"Low"}],' +
            '"performance_metrics":[{"label":"Average DSCR","value":"1.45","trend":"up"}],' +
            '"trend_observations":["DSCR trending upward over 3 quarters"],' +
            '"improvement_opportunities":["Optimize collateral monitoring process"]' +
        '}';
    }
}
