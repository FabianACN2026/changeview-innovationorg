/**
 * Controller for the AI Analysis Print/PDF page
 * Handles all template types: Risk Analysis, Executive Report, Compliance Check, Metrics Dashboard, etc.
 */
public with sharing class LoanMomentumAIAnalysisPrintController {

    // Page parameters
    public String analysisLogId { get; set; }
    public String templateType { get; set; }

    // Parsed analysis data
    public Map<String, Object> parsedAnalysis { get; set; }

    // Common properties
    public String generatedBy { get; set; }
    public String generatedDateText { get; set; }
    public String productPackageName { get; set; }

    // Template type checks - case-insensitive and trim whitespace for robustness
    public Boolean isRiskAnalysis {
        get { return templateType != null && templateType.trim().equalsIgnoreCase('Risk Analysis'); }
    }
    public Boolean isExecutiveReport {
        get { return templateType != null && templateType.trim().equalsIgnoreCase('Executive Report'); }
    }
    public Boolean isComplianceCheck {
        get { return templateType != null && templateType.trim().equalsIgnoreCase('Compliance Check'); }
    }
    public Boolean isMetricsDashboard {
        get { return templateType != null && templateType.trim().equalsIgnoreCase('Metrics Dashboard'); }
    }
    public Boolean isComparisonSummary {
        get { return templateType != null && templateType.trim().equalsIgnoreCase('Comparison Summary'); }
    }
    public Boolean isAnomalyDetection {
        get { return templateType != null && templateType.trim().equalsIgnoreCase('Anomaly Detection'); }
    }

    // Risk Analysis properties
    public String overallRiskScore { get; set; }
    public String riskClass { get; set; }
    public String summary { get; set; }
    public List<String> redFlags { get; set; }
    public Boolean hasRedFlags { get { return redFlags != null && !redFlags.isEmpty(); } }
    public List<KeyFinding> keyFindings { get; set; }
    public Boolean hasKeyFindings { get { return keyFindings != null && !keyFindings.isEmpty(); } }
    public List<Recommendation> recommendations { get; set; }
    public Boolean hasRecommendations { get { return recommendations != null && !recommendations.isEmpty(); } }
    public Integer totalLoansAnalyzed { get; set; }
    public Integer highRiskLoans { get; set; }

    // Risk categories
    public RiskCategory creditRisk { get; set; }
    public RiskCategory concentrationRisk { get; set; }
    public RiskCategory marketRisk { get; set; }
    public RiskCategory operationalRisk { get; set; }

    // Credit Officer detailed sections
    public List<LoanAnalysis> loanLevelAnalysis { get; set; }
    public Boolean hasLoanLevelAnalysis { get { return loanLevelAnalysis != null && !loanLevelAnalysis.isEmpty(); } }
    public List<WatchlistItem> watchlistRecommendations { get; set; }
    public Boolean hasWatchlistRecommendations { get { return watchlistRecommendations != null && !watchlistRecommendations.isEmpty(); } }
    public List<SignificantChange> significantChanges { get; set; }
    public Boolean hasSignificantChanges { get { return significantChanges != null && !significantChanges.isEmpty(); } }
    public String riskScoreRationale { get; set; }
    public Integer totalChildLoans { get; set; }
    public String averageRiskGrade { get; set; }
    public String weightedAvgLtv { get; set; }
    public String weightedAvgDscr { get; set; }

    // Comparative Analysis (Risk Analysis enhanced)
    public List<MaterialChange> largestIncreases { get; set; }
    public Boolean hasLargestIncreases { get { return largestIncreases != null && !largestIncreases.isEmpty(); } }
    public List<MaterialChange> largestDecreases { get; set; }
    public Boolean hasLargestDecreases { get { return largestDecreases != null && !largestDecreases.isEmpty(); } }
    public List<String> unchangedConcerns { get; set; }
    public Boolean hasUnchangedConcerns { get { return unchangedConcerns != null && !unchangedConcerns.isEmpty(); } }

    // Risk Heat Map
    public List<RiskHeatMapRow> riskHeatMap { get; set; }
    public Boolean hasRiskHeatMap { get { return riskHeatMap != null && !riskHeatMap.isEmpty(); } }

    // Action Items by Owner
    public List<String> rmActionItems { get; set; }
    public Boolean hasRmActionItems { get { return rmActionItems != null && !rmActionItems.isEmpty(); } }
    public List<String> creditActionItems { get; set; }
    public Boolean hasCreditActionItems { get { return creditActionItems != null && !creditActionItems.isEmpty(); } }
    public List<String> riskCommitteeItems { get; set; }
    public Boolean hasRiskCommitteeItems { get { return riskCommitteeItems != null && !riskCommitteeItems.isEmpty(); } }

    // Product Package Highlights
    public List<String> ppKeyDealTerms { get; set; }
    public Boolean hasPpKeyDealTerms { get { return ppKeyDealTerms != null && !ppKeyDealTerms.isEmpty(); } }
    public List<MaterialChange> ppMaterialChanges { get; set; }
    public Boolean hasPpMaterialChanges { get { return ppMaterialChanges != null && !ppMaterialChanges.isEmpty(); } }
    public List<String> ppRelatedDataObservations { get; set; }
    public Boolean hasPpRelatedDataObservations { get { return ppRelatedDataObservations != null && !ppRelatedDataObservations.isEmpty(); } }

    // Executive Report properties
    public String portfolioOverview { get; set; }
    public List<String> keyHighlights { get; set; }
    public Boolean hasKeyHighlights { get { return keyHighlights != null && !keyHighlights.isEmpty(); } }
    public List<String> materialRisks { get; set; }
    public Boolean hasMaterialRisks { get { return materialRisks != null && !materialRisks.isEmpty(); } }
    public List<Recommendation> strategicRecommendations { get; set; }
    public Boolean hasStrategicRecommendations { get { return strategicRecommendations != null && !strategicRecommendations.isEmpty(); } }

    // Credit Approval specific properties (Executive Report)
    public String creditRecommendation { get; set; }
    public String creditRecommendationClass { get; set; }
    public String recommendationRationale { get; set; }
    public String confidenceLevel { get; set; }
    public String overallRiskLevel { get; set; }
    public String riskTrend { get; set; }
    public List<ApprovalCondition> approvalConditions { get; set; }
    public Boolean hasApprovalConditions { get { return approvalConditions != null && !approvalConditions.isEmpty(); } }
    public String totalExposure { get; set; }
    public String exposureChange { get; set; }
    public String portfolioQuality { get; set; }
    public String relationshipValue { get; set; }
    public String relationshipQuality { get; set; }
    public String strategicAlignment { get; set; }
    public String nextStepsText { get; set; }
    public List<LoanComparisonRow> loanComparisonTable { get; set; }
    public Boolean hasLoanComparisonTable { get { return loanComparisonTable != null && !loanComparisonTable.isEmpty(); } }

    // Compliance Check properties
    public String complianceStatus { get; set; }
    public String complianceStatusClass { get; set; }
    public List<String> complianceConcerns { get; set; }
    public Boolean hasComplianceConcerns { get { return complianceConcerns != null && !complianceConcerns.isEmpty(); } }
    public List<String> policyIssues { get; set; }
    public Boolean hasPolicyIssues { get { return policyIssues != null && !policyIssues.isEmpty(); } }
    public List<String> documentationGaps { get; set; }
    public Boolean hasDocumentationGaps { get { return documentationGaps != null && !documentationGaps.isEmpty(); } }
    public List<Recommendation> remediationRecommendations { get; set; }
    public Boolean hasRemediationRecommendations { get { return remediationRecommendations != null && !remediationRecommendations.isEmpty(); } }

    // Enhanced Compliance Check - Three Pillars
    // 1. Internal Policy Compliance
    public String internalPolicyStatus { get; set; }
    public String internalPolicyStatusClass { get; set; }
    public List<PolicyBreach> creditLimitBreaches { get; set; }
    public Boolean hasCreditLimitBreaches { get { return creditLimitBreaches != null && !creditLimitBreaches.isEmpty(); } }
    public List<PolicyBreach> pricingExceptions { get; set; }
    public Boolean hasPricingExceptions { get { return pricingExceptions != null && !pricingExceptions.isEmpty(); } }
    public List<PolicyBreach> tenorExceptions { get; set; }
    public Boolean hasTenorExceptions { get { return tenorExceptions != null && !tenorExceptions.isEmpty(); } }
    public Integer totalPolicyBreaches { get; set; }

    // 2. Regulatory Compliance
    public String regulatoryStatus { get; set; }
    public String regulatoryStatusClass { get; set; }
    public List<RegulatoryItem> largeExposures { get; set; }
    public Boolean hasLargeExposures { get { return largeExposures != null && !largeExposures.isEmpty(); } }
    public List<RegulatoryItem> concentrationBreaches { get; set; }
    public Boolean hasConcentrationBreaches { get { return concentrationBreaches != null && !concentrationBreaches.isEmpty(); } }
    public String largeExposureLimit { get; set; }
    public String currentLargestExposure { get; set; }
    public String regulatorySummary { get; set; }

    // 3. Covenant Monitoring
    public String covenantStatus { get; set; }
    public String covenantStatusClass { get; set; }
    public List<CovenantItem> financialCovenants { get; set; }
    public Boolean hasFinancialCovenants { get { return financialCovenants != null && !financialCovenants.isEmpty(); } }
    public List<CovenantItem> nonFinancialCovenants { get; set; }
    public Boolean hasNonFinancialCovenants { get { return nonFinancialCovenants != null && !nonFinancialCovenants.isEmpty(); } }
    public Integer covenantBreachCount { get; set; }
    public Integer covenantAtRiskCount { get; set; }
    public String nextCovenantTestDate { get; set; }

    // Compliance Dashboard Metrics
    public Integer complianceScore { get; set; }
    public String complianceScoreClass { get; set; }
    public String complianceTrend { get; set; }

    // Metrics Dashboard properties
    public String portfolioSummary { get; set; }
    public List<KeyFinding> notableFindings { get; set; }
    public Boolean hasNotableFindings { get { return notableFindings != null && !notableFindings.isEmpty(); } }
    public List<MetricItem> performanceMetrics { get; set; }
    public Boolean hasPerformanceMetrics { get { return performanceMetrics != null && !performanceMetrics.isEmpty(); } }
    public List<String> trendObservations { get; set; }
    public Boolean hasTrendObservations { get { return trendObservations != null && !trendObservations.isEmpty(); } }
    public List<String> improvementOpportunities { get; set; }
    public Boolean hasImprovementOpportunities { get { return improvementOpportunities != null && !improvementOpportunities.isEmpty(); } }

    // Generic sections for any template
    public List<GenericSection> genericSections { get; set; }
    public Boolean hasGenericSections { get { return genericSections != null && !genericSections.isEmpty(); } }

    // Wrapper classes
    public class KeyFinding {
        public String finding { get; set; }
        public String impact { get; set; }
        public String severity { get; set; }
        public String severityClass { get; set; }
        public List<String> affectedLoans { get; set; }
        public Boolean hasAffectedLoans { get { return affectedLoans != null && !affectedLoans.isEmpty(); } }
    }

    public class Recommendation {
        public String recommendation { get; set; }
        public String rationale { get; set; }
        public String priority { get; set; }
        public String priorityClass { get; set; }
    }

    public class RiskCategory {
        public String name { get; set; }
        public String score { get; set; }
        public String scoreClass { get; set; }
        public String description { get; set; }
        public List<String> factors { get; set; }
        public Boolean hasFactors { get { return factors != null && !factors.isEmpty(); } }
    }

    public class MetricItem {
        public String label { get; set; }
        public String value { get; set; }
        public String trend { get; set; }
        public String trendClass { get; set; }
    }

    public class GenericSection {
        public String title { get; set; }
        public String content { get; set; }
        public List<String> items { get; set; }
        public Boolean hasItems { get { return items != null && !items.isEmpty(); } }
        public Boolean hasContent { get { return String.isNotBlank(content); } }
    }

    // Credit Officer wrapper classes
    public class LoanAnalysis {
        public String loanId { get; set; }
        public String loanName { get; set; }
        public String riskScore { get; set; }
        public String riskScoreClass { get; set; }
        public List<LoanChange> keyChanges { get; set; }
        public Boolean hasKeyChanges { get { return keyChanges != null && !keyChanges.isEmpty(); } }
        public Integer childLoanCount { get; set; }
        public String childLoanTotalLimit { get; set; }
        public String childLoanUtilization { get; set; }
        public List<String> childLoanConcerns { get; set; }
        public Boolean hasChildLoanConcerns { get { return childLoanConcerns != null && !childLoanConcerns.isEmpty(); } }
    }

    public class LoanChange {
        public String fieldName { get; set; }
        public String proposedValue { get; set; }
        public String existingValue { get; set; }
        public String impact { get; set; }
        public String impactClass { get; set; }
    }

    public class WatchlistItem {
        public String loanId { get; set; }
        public String loanName { get; set; }
        public String reason { get; set; }
        public String monitoringFrequency { get; set; }
        public List<String> keyMetrics { get; set; }
        public Boolean hasKeyMetrics { get { return keyMetrics != null && !keyMetrics.isEmpty(); } }
    }

    public class SignificantChange {
        public String loanId { get; set; }
        public String loanName { get; set; }
        public String fieldName { get; set; }
        public String proposedValue { get; set; }
        public String existingValue { get; set; }
        public String changePercent { get; set; }
        public String riskImpact { get; set; }
        public String impactClass { get; set; }
    }

    public class ApprovalCondition {
        public String condition { get; set; }
        public String category { get; set; }
        public String status { get; set; }
        public String statusClass { get; set; }
    }

    public class LoanComparisonRow {
        public String loanName { get; set; }
        public String loanId { get; set; }
        public String proposedAmount { get; set; }
        public String existingAmount { get; set; }
        public String changePct { get; set; }
        public String riskGrade { get; set; }
        public String keyConcern { get; set; }
        public Boolean hasConcern { get { return String.isNotBlank(keyConcern) && !keyConcern.equalsIgnoreCase('None'); } }
    }

    // Compliance Check wrapper classes
    public class PolicyBreach {
        public String loanName { get; set; }
        public String metricName { get; set; }
        public String currentValue { get; set; }
        public String policyLimit { get; set; }
        public String variance { get; set; }
        public String severity { get; set; }
        public String severityClass { get; set; }
        public String exceptionStatus { get; set; }
        public String approvedBy { get; set; }
    }

    public class RegulatoryItem {
        public String borrower { get; set; }
        public String exposureAmount { get; set; }
        public String exposurePct { get; set; }
        public String regulatoryLimit { get; set; }
        public String status { get; set; }
        public String statusClass { get; set; }
        public String regulationType { get; set; }
    }

    public class CovenantItem {
        public String loanName { get; set; }
        public String covenantName { get; set; }
        public String covenantType { get; set; }
        public String requirement { get; set; }
        public String actualValue { get; set; }
        public String status { get; set; }
        public String statusClass { get; set; }
        public String testFrequency { get; set; }
        public String nextTestDate { get; set; }
        public String headroom { get; set; }
        public String trend { get; set; }
    }

    // Material Change (for comparative analysis)
    public class MaterialChange {
        public String loanName { get; set; }
        public String fieldLabel { get; set; }
        public String fromValue { get; set; }
        public String toValue { get; set; }
        public String changePct { get; set; }
        public String materiality { get; set; }
        public String changeClass { get; set; }
    }

    // Risk Heat Map Row
    public class RiskHeatMapRow {
        public String loanName { get; set; }
        public String creditRisk { get; set; }
        public String creditRiskClass { get; set; }
        public String concentrationRisk { get; set; }
        public String concentrationRiskClass { get; set; }
        public String collateralRisk { get; set; }
        public String collateralRiskClass { get; set; }
        public String structuralRisk { get; set; }
        public String structuralRiskClass { get; set; }
        public String overallRisk { get; set; }
        public String overallRiskClass { get; set; }
    }

    // Constructor
    public LoanMomentumAIAnalysisPrintController() {
        // Get parameters from URL
        analysisLogId = ApexPages.currentPage().getParameters().get('logId');
        String jsonData = ApexPages.currentPage().getParameters().get('data');
        templateType = ApexPages.currentPage().getParameters().get('templateType');

        // Set defaults
        generatedBy = UserInfo.getName();
        generatedDateText = System.now().format('MMMM d, yyyy \'at\' h:mm a');

        // Initialize collections
        redFlags = new List<String>();
        keyFindings = new List<KeyFinding>();
        recommendations = new List<Recommendation>();
        keyHighlights = new List<String>();
        materialRisks = new List<String>();
        strategicRecommendations = new List<Recommendation>();
        complianceConcerns = new List<String>();
        policyIssues = new List<String>();
        documentationGaps = new List<String>();
        remediationRecommendations = new List<Recommendation>();
        notableFindings = new List<KeyFinding>();
        performanceMetrics = new List<MetricItem>();
        trendObservations = new List<String>();
        improvementOpportunities = new List<String>();
        genericSections = new List<GenericSection>();
        loanComparisonTable = new List<LoanComparisonRow>();
        // Credit Officer specific collections
        loanLevelAnalysis = new List<LoanAnalysis>();
        watchlistRecommendations = new List<WatchlistItem>();
        significantChanges = new List<SignificantChange>();
        approvalConditions = new List<ApprovalCondition>();

        // Compliance Check enhanced collections
        creditLimitBreaches = new List<PolicyBreach>();
        pricingExceptions = new List<PolicyBreach>();
        tenorExceptions = new List<PolicyBreach>();
        largeExposures = new List<RegulatoryItem>();
        concentrationBreaches = new List<RegulatoryItem>();
        financialCovenants = new List<CovenantItem>();
        nonFinancialCovenants = new List<CovenantItem>();

        // Comparative Analysis / Risk Heat Map (Risk Analysis enhanced)
        largestIncreases = new List<MaterialChange>();
        largestDecreases = new List<MaterialChange>();
        unchangedConcerns = new List<String>();
        riskHeatMap = new List<RiskHeatMapRow>();
        rmActionItems = new List<String>();
        creditActionItems = new List<String>();
        riskCommitteeItems = new List<String>();

        // Product Package Highlights
        ppKeyDealTerms = new List<String>();
        ppMaterialChanges = new List<MaterialChange>();
        ppRelatedDataObservations = new List<String>();

        // Initialize Integer properties to avoid null comparison errors in VF
        totalLoansAnalyzed = 0;
        highRiskLoans = 0;
        totalChildLoans = 0;
        complianceScore = 0;
        totalPolicyBreaches = 0;
        covenantBreachCount = 0;
        covenantAtRiskCount = 0;

        // Load data
        if (String.isNotBlank(analysisLogId)) {
            loadFromAnalysisLog();
        } else if (String.isNotBlank(jsonData)) {
            parseJsonData(jsonData);
        }
    }

    // Load data from an AI Analysis Result record
    private void loadFromAnalysisLog() {
        try {
            List<AI_Analysis_Result__c> results = [
                SELECT Id, Result_JSON__c, Analysis_Date__c, User__r.Name,
                       Prompt_Template__r.Name, Prompt_Template__r.Template_Type__c,
                       Product_Package__r.Name
                FROM AI_Analysis_Result__c
                WHERE Id = :analysisLogId
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!results.isEmpty()) {
                AI_Analysis_Result__c result = results[0];

                if (result.User__r != null) {
                    generatedBy = result.User__r.Name;
                }
                if (result.Analysis_Date__c != null) {
                    generatedDateText = result.Analysis_Date__c.format('MMMM d, yyyy \'at\' h:mm a');
                }
                if (result.Prompt_Template__r != null && String.isBlank(templateType)) {
                    templateType = result.Prompt_Template__r.Template_Type__c;
                }
                if (result.Product_Package__r != null) {
                    productPackageName = result.Product_Package__r.Name;
                }

                if (String.isNotBlank(result.Result_JSON__c)) {
                    parseJsonData(result.Result_JSON__c);
                }
            }
        } catch (System.QueryException e) {
            System.debug(LoggingLevel.ERROR, 'FLS error loading analysis result: ' + e.getMessage() + '\n' + e.getStackTraceString());
            summary = 'Insufficient field-level permissions to view this analysis. Contact your administrator.';
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error loading analysis result: ' + e.getMessage());
        }
    }

    // Parse JSON data and populate properties
    private void parseJsonData(String jsonData) {
        try {
            // Only URL decode if it looks like actual URL encoding (has %XX hex patterns)
            // Don't decode if % is just a percentage value in the data like "25%"
            if (jsonData.contains('%') && isUrlEncoded(jsonData)) {
                try {
                    jsonData = EncodingUtil.urlDecode(jsonData, 'UTF-8');
                } catch (Exception decodeEx) {
                    // If decoding fails, use original data - it's likely just percentage values
                    System.debug('LoanMomentumAIAnalysisPrintController: URL decode failed, using original data');
                }
            }

            System.debug('LoanMomentumAIAnalysisPrintController: Parsing JSON, templateType=' + templateType);
            System.debug('LoanMomentumAIAnalysisPrintController: JSON length=' + (jsonData != null ? jsonData.length() : 0));

            parsedAnalysis = (Map<String, Object>) JSON.deserializeUntyped(jsonData);

            System.debug('LoanMomentumAIAnalysisPrintController: Parsed keys=' + parsedAnalysis.keySet());

            // Common fields - try multiple field names
            summary = getStringValue(parsedAnalysis, 'summary');
            if (String.isBlank(summary)) {
                summary = getStringValue(parsedAnalysis, 'executive_summary');
            }
            if (String.isBlank(summary)) {
                summary = getStringValue(parsedAnalysis, 'overview');
            }

            // Parse based on template type
            System.debug('LoanMomentumAIAnalysisPrintController: isRiskAnalysis=' + isRiskAnalysis +
                        ', isExecutiveReport=' + isExecutiveReport +
                        ', isComplianceCheck=' + isComplianceCheck +
                        ', isMetricsDashboard=' + isMetricsDashboard);

            if (isRiskAnalysis) {
                parseRiskAnalysis();
            } else if (isExecutiveReport) {
                parseExecutiveReport();
            } else if (isComplianceCheck) {
                parseComplianceCheck();
            } else if (isMetricsDashboard) {
                parseMetricsDashboard();
            } else {
                // Generic parsing for unknown template types
                System.debug('LoanMomentumAIAnalysisPrintController: Using generic parser for templateType=' + templateType);
                parseGenericAnalysis();
            }

        } catch (Exception e) {
            System.debug('LoanMomentumAIAnalysisPrintController: Error parsing JSON - ' + e.getMessage());
            System.debug('LoanMomentumAIAnalysisPrintController: JSON preview=' + jsonData?.left(500));
            // Set a fallback summary so the page isn't completely blank
            summary = 'Error parsing AI response: ' + e.getMessage();
        }
    }

    // Parse Risk Analysis template
    private void parseRiskAnalysis() {
        overallRiskScore = getStringValue(parsedAnalysis, 'overall_risk_score');
        riskClass = getRiskClass(overallRiskScore);

        // Portfolio metrics
        Map<String, Object> metrics = getMapValue(parsedAnalysis, 'portfolio_metrics');
        if (metrics != null) {
            totalLoansAnalyzed = getIntegerValue(metrics, 'total_loans_analyzed');
            highRiskLoans = getIntegerValue(metrics, 'high_risk_loans');
            // Also try watchlist_candidates if high_risk_loans is 0
            if (highRiskLoans == 0) {
                highRiskLoans = getIntegerValue(metrics, 'watchlist_candidates');
            }
        }

        // Red flags - handle both simple strings and complex objects
        redFlags = extractRedFlags(parsedAnalysis);

        // Key findings
        List<Object> findingsRaw = getListValue(parsedAnalysis, 'key_findings');
        if (findingsRaw != null) {
            for (Object findingObj : findingsRaw) {
                if (findingObj instanceof Map<String, Object>) {
                    Map<String, Object> findingMap = (Map<String, Object>) findingObj;
                    KeyFinding kf = new KeyFinding();
                    kf.finding = getStringValue(findingMap, 'finding');
                    kf.impact = getStringValue(findingMap, 'impact');
                    // Try data_reference if impact is blank
                    if (String.isBlank(kf.impact)) {
                        kf.impact = getStringValue(findingMap, 'data_reference');
                    }
                    kf.severity = getStringValue(findingMap, 'severity');
                    kf.severityClass = getRiskClass(kf.severity);
                    kf.affectedLoans = getAffectedLoansFromMap(findingMap);
                    keyFindings.add(kf);
                } else if (findingObj instanceof String) {
                    KeyFinding kf = new KeyFinding();
                    kf.finding = (String) findingObj;
                    kf.severity = 'Medium';
                    kf.severityClass = 'risk-medium';
                    keyFindings.add(kf);
                }
            }
        }

        // Also check early_warning_signals for additional findings
        List<Object> warningsRaw = getListValue(parsedAnalysis, 'early_warning_signals');
        if (warningsRaw != null) {
            for (Object warningObj : warningsRaw) {
                if (warningObj instanceof Map<String, Object>) {
                    Map<String, Object> warningMap = (Map<String, Object>) warningObj;
                    KeyFinding kf = new KeyFinding();
                    kf.finding = getStringValue(warningMap, 'signal');
                    if (String.isBlank(kf.finding)) {
                        kf.finding = getStringValue(warningMap, 'loan_name') + ': ' + getStringValue(warningMap, 'field_name');
                    }
                    kf.impact = getStringValue(warningMap, 'recommended_action');
                    kf.severity = getStringValue(warningMap, 'severity');
                    kf.severityClass = getRiskClass(kf.severity);

                    String loanName = getStringValue(warningMap, 'loan_name');
                    if (String.isNotBlank(loanName)) {
                        kf.affectedLoans = new List<String>{ loanName };
                    }
                    keyFindings.add(kf);
                }
            }
        }

        // Recommendations
        recommendations = parseRecommendations(getListValue(parsedAnalysis, 'recommendations'));

        // Risk categories - handle enhanced structure
        Map<String, Object> riskCategories = getMapValue(parsedAnalysis, 'risk_categories');
        if (riskCategories != null) {
            creditRisk = parseEnhancedRiskCategory(riskCategories, 'credit_risk', 'Credit Risk');
            concentrationRisk = parseEnhancedRiskCategory(riskCategories, 'concentration_risk', 'Concentration Risk');
            marketRisk = parseEnhancedRiskCategory(riskCategories, 'market_risk', 'Market Risk');
            operationalRisk = parseEnhancedRiskCategory(riskCategories, 'operational_risk', 'Operational Risk');

            // Also try collateral_risk and structural_risk if market/operational are null
            if (marketRisk == null) {
                marketRisk = parseEnhancedRiskCategory(riskCategories, 'collateral_risk', 'Collateral Risk');
            }
            if (operationalRisk == null) {
                operationalRisk = parseEnhancedRiskCategory(riskCategories, 'structural_risk', 'Structural Risk');
            }
            if (operationalRisk == null) {
                operationalRisk = parseEnhancedRiskCategory(riskCategories, 'limit_structure_risk', 'Limit Structure Risk');
            }
        }

        // Credit Officer specific fields
        riskScoreRationale = getStringValue(parsedAnalysis, 'risk_score_rationale');

        // Extended portfolio metrics
        if (metrics != null) {
            totalChildLoans = getIntegerValue(metrics, 'total_child_loans');
            averageRiskGrade = getStringValue(metrics, 'average_risk_grade');
            weightedAvgLtv = getStringValue(metrics, 'weighted_avg_ltv');
            weightedAvgDscr = getStringValue(metrics, 'weighted_avg_dscr');
        }

        // Loan-level analysis
        List<Object> loanAnalysisRaw = getListValue(parsedAnalysis, 'loan_level_analysis');
        if (loanAnalysisRaw != null) {
            for (Object loanObj : loanAnalysisRaw) {
                if (loanObj instanceof Map<String, Object>) {
                    Map<String, Object> loanMap = (Map<String, Object>) loanObj;
                    LoanAnalysis la = new LoanAnalysis();
                    la.loanId = getStringValue(loanMap, 'loan_id');
                    la.loanName = getStringValue(loanMap, 'loan_name');
                    la.riskScore = getStringValue(loanMap, 'risk_score');
                    la.riskScoreClass = getRiskClass(la.riskScore);

                    // Parse key changes
                    la.keyChanges = new List<LoanChange>();
                    List<Object> changesRaw = getListValue(loanMap, 'key_changes');
                    if (changesRaw != null) {
                        for (Object changeObj : changesRaw) {
                            if (changeObj instanceof Map<String, Object>) {
                                Map<String, Object> changeMap = (Map<String, Object>) changeObj;
                                LoanChange lc = new LoanChange();
                                lc.fieldName = getStringValue(changeMap, 'field');
                                lc.proposedValue = getStringValue(changeMap, 'proposed');
                                lc.existingValue = getStringValue(changeMap, 'existing');
                                lc.impact = getStringValue(changeMap, 'impact');
                                lc.impactClass = getRiskClass(lc.impact);
                                la.keyChanges.add(lc);
                            }
                        }
                    }

                    // Parse child loans summary
                    Map<String, Object> childSummary = getMapValue(loanMap, 'child_loans_summary');
                    if (childSummary != null) {
                        la.childLoanCount = getIntegerValue(childSummary, 'count');
                        la.childLoanTotalLimit = getStringValue(childSummary, 'total_limit_amount');
                        la.childLoanUtilization = getStringValue(childSummary, 'utilization');
                        la.childLoanConcerns = getStringListValue(childSummary, 'concerns');
                    }

                    loanLevelAnalysis.add(la);
                }
            }
        }

        // Watchlist recommendations
        List<Object> watchlistRaw = getListValue(parsedAnalysis, 'watchlist_recommendations');
        if (watchlistRaw != null) {
            for (Object watchObj : watchlistRaw) {
                if (watchObj instanceof Map<String, Object>) {
                    Map<String, Object> watchMap = (Map<String, Object>) watchObj;
                    WatchlistItem wi = new WatchlistItem();
                    wi.loanId = getStringValue(watchMap, 'loan_id');
                    wi.loanName = getStringValue(watchMap, 'loan_name');
                    wi.reason = getStringValue(watchMap, 'reason');
                    wi.monitoringFrequency = getStringValue(watchMap, 'monitoring_frequency');

                    // Parse key metrics as list of strings
                    wi.keyMetrics = new List<String>();
                    Map<String, Object> metricsObj = getMapValue(watchMap, 'key_metrics');
                    if (metricsObj != null) {
                        for (String key : metricsObj.keySet()) {
                            Object val = metricsObj.get(key);
                            if (val != null) {
                                wi.keyMetrics.add(key + ': ' + String.valueOf(val));
                            }
                        }
                    }
                    watchlistRecommendations.add(wi);
                }
            }
        }

        // Significant changes
        List<Object> sigChangesRaw = getListValue(parsedAnalysis, 'significant_changes');
        if (sigChangesRaw != null) {
            for (Object changeObj : sigChangesRaw) {
                if (changeObj instanceof Map<String, Object>) {
                    Map<String, Object> changeMap = (Map<String, Object>) changeObj;
                    SignificantChange sc = new SignificantChange();
                    sc.loanId = getStringValue(changeMap, 'loan_id');
                    sc.loanName = getStringValue(changeMap, 'loan_name');
                    sc.fieldName = getStringValue(changeMap, 'field');
                    sc.proposedValue = getStringValue(changeMap, 'proposed');
                    sc.existingValue = getStringValue(changeMap, 'existing');
                    sc.changePercent = getStringValue(changeMap, 'change_pct');
                    sc.riskImpact = getStringValue(changeMap, 'risk_impact');
                    sc.impactClass = getRiskClass(sc.riskImpact);
                    significantChanges.add(sc);
                }
            }
        }

        // Parse Comparative Analysis
        Map<String, Object> compAnalysis = getMapValue(parsedAnalysis, 'comparative_analysis');
        if (compAnalysis != null) {
            // Largest Increases
            List<Object> increasesRaw = getListValue(compAnalysis, 'largest_increases');
            if (increasesRaw != null) {
                for (Object incObj : increasesRaw) {
                    if (incObj instanceof Map<String, Object>) {
                        Map<String, Object> incMap = (Map<String, Object>) incObj;
                        MaterialChange mc = new MaterialChange();
                        mc.loanName = getStringValue(incMap, 'loan_name');
                        mc.fieldLabel = getStringValue(incMap, 'field');
                        mc.fromValue = getStringValue(incMap, 'from');
                        mc.toValue = getStringValue(incMap, 'to');
                        mc.changePct = getStringValue(incMap, 'change_pct');
                        mc.materiality = getStringValue(incMap, 'materiality');
                        mc.changeClass = 'change-increase';
                        largestIncreases.add(mc);
                    }
                }
            }

            // Largest Decreases
            List<Object> decreasesRaw = getListValue(compAnalysis, 'largest_decreases');
            if (decreasesRaw != null) {
                for (Object decObj : decreasesRaw) {
                    if (decObj instanceof Map<String, Object>) {
                        Map<String, Object> decMap = (Map<String, Object>) decObj;
                        MaterialChange mc = new MaterialChange();
                        mc.loanName = getStringValue(decMap, 'loan_name');
                        mc.fieldLabel = getStringValue(decMap, 'field');
                        mc.fromValue = getStringValue(decMap, 'from');
                        mc.toValue = getStringValue(decMap, 'to');
                        mc.changePct = getStringValue(decMap, 'change_pct');
                        mc.materiality = getStringValue(decMap, 'materiality');
                        mc.changeClass = 'change-decrease';
                        largestDecreases.add(mc);
                    }
                }
            }

            // Unchanged Concerns
            unchangedConcerns = getStringListValue(compAnalysis, 'unchanged_concerns');
        }

        // Parse Risk Heat Map
        List<Object> heatMapRaw = getListValue(parsedAnalysis, 'risk_heat_map');
        if (heatMapRaw != null) {
            for (Object rowObj : heatMapRaw) {
                if (rowObj instanceof Map<String, Object>) {
                    Map<String, Object> rowMap = (Map<String, Object>) rowObj;
                    RiskHeatMapRow row = new RiskHeatMapRow();
                    row.loanName = getStringValue(rowMap, 'loan_name');
                    row.creditRisk = getStringValue(rowMap, 'credit_risk');
                    row.creditRiskClass = getRiskClass(row.creditRisk);
                    row.concentrationRisk = getStringValue(rowMap, 'concentration_risk');
                    row.concentrationRiskClass = getRiskClass(row.concentrationRisk);
                    row.collateralRisk = getStringValue(rowMap, 'collateral_risk');
                    row.collateralRiskClass = getRiskClass(row.collateralRisk);
                    row.structuralRisk = getStringValue(rowMap, 'structural_risk');
                    row.structuralRiskClass = getRiskClass(row.structuralRisk);
                    row.overallRisk = getStringValue(rowMap, 'overall');
                    row.overallRiskClass = getRiskClass(row.overallRisk);
                    riskHeatMap.add(row);
                }
            }
        }

        // Parse Action Items by Owner
        Map<String, Object> actionItems = getMapValue(parsedAnalysis, 'action_items_by_owner');
        if (actionItems != null) {
            rmActionItems = getStringListValue(actionItems, 'relationship_manager');
            creditActionItems = getStringListValue(actionItems, 'credit_analyst');
            riskCommitteeItems = getStringListValue(actionItems, 'risk_committee');
        }

        // Parse Product Package Highlights
        Map<String, Object> ppHighlights = getMapValue(parsedAnalysis, 'product_package_highlights');
        if (ppHighlights != null) {
            ppKeyDealTerms = getStringListValue(ppHighlights, 'key_deal_terms');
            ppRelatedDataObservations = getStringListValue(ppHighlights, 'related_data_observations');

            // Parse material PP changes
            List<Object> ppChangesRaw = getListValue(ppHighlights, 'material_pp_changes');
            if (ppChangesRaw != null) {
                ppMaterialChanges = new List<MaterialChange>();
                for (Object changeObj : ppChangesRaw) {
                    if (changeObj instanceof Map<String, Object>) {
                        Map<String, Object> changeMap = (Map<String, Object>) changeObj;
                        MaterialChange mc = new MaterialChange();
                        mc.loanName = getStringValue(changeMap, 'section');
                        mc.fieldLabel = getStringValue(changeMap, 'field');
                        mc.fromValue = getStringValue(changeMap, 'from');
                        mc.toValue = getStringValue(changeMap, 'to');
                        mc.materiality = getStringValue(changeMap, 'impact');
                        mc.changeClass = 'change-neutral';
                        ppMaterialChanges.add(mc);
                    }
                }
            }
        }
    }

    // Extract red flags from various possible structures
    private List<String> extractRedFlags(Map<String, Object> data) {
        List<String> result = new List<String>();

        // First try simple red_flags array
        List<Object> flagsRaw = getListValue(data, 'red_flags');
        if (flagsRaw != null) {
            for (Object flag : flagsRaw) {
                if (flag instanceof String) {
                    result.add((String) flag);
                } else if (flag instanceof Map<String, Object>) {
                    Map<String, Object> flagMap = (Map<String, Object>) flag;
                    String text = getStringValue(flagMap, 'flag');
                    if (String.isBlank(text)) text = getStringValue(flagMap, 'issue');
                    if (String.isBlank(text)) text = getStringValue(flagMap, 'concern');
                    if (String.isNotBlank(text)) result.add(text);
                }
            }
        }

        // Also check watchlist_recommendations for critical items
        List<Object> watchlistRaw = getListValue(data, 'watchlist_recommendations');
        if (watchlistRaw != null && result.isEmpty()) {
            for (Object item : watchlistRaw) {
                if (item instanceof Map<String, Object>) {
                    Map<String, Object> itemMap = (Map<String, Object>) item;
                    String loanName = getStringValue(itemMap, 'loan_name');
                    String reason = getStringValue(itemMap, 'reason');
                    if (String.isNotBlank(loanName) && String.isNotBlank(reason)) {
                        result.add(loanName + ': ' + reason);
                    }
                }
            }
        }

        // Check significant_changes for major changes
        List<Object> changesRaw = getListValue(data, 'significant_changes');
        if (changesRaw != null && result.size() < 3) {
            for (Object change : changesRaw) {
                if (change instanceof Map<String, Object>) {
                    Map<String, Object> changeMap = (Map<String, Object>) change;
                    String changePct = getStringValue(changeMap, 'change_pct');
                    String riskImpact = getStringValue(changeMap, 'risk_impact');
                    if (String.isNotBlank(changePct) && changePct.contains('-') == false) {
                        // Significant increase
                        String loanName = getStringValue(changeMap, 'loan_name');
                        String field = getStringValue(changeMap, 'field');
                        if (String.isNotBlank(loanName) && String.isNotBlank(field)) {
                            result.add(loanName + ' - ' + field + ' increased by ' + changePct);
                        }
                    }
                }
            }
        }

        return result;
    }

    // Parse enhanced risk category structure (handles both old and new formats)
    private RiskCategory parseEnhancedRiskCategory(Map<String, Object> categories, String key, String name) {
        Map<String, Object> catMap = getMapValue(categories, key);
        if (catMap == null) return null;

        RiskCategory cat = new RiskCategory();
        cat.name = name;
        cat.score = getStringValue(catMap, 'score');
        cat.scoreClass = getRiskClass(cat.score);
        cat.description = getStringValue(catMap, 'description');

        // Get factors from multiple possible sources
        cat.factors = new List<String>();

        // Standard factors array
        List<String> standardFactors = getStringListValue(catMap, 'factors');
        if (!standardFactors.isEmpty()) {
            cat.factors.addAll(standardFactors);
        }

        // key_drivers array (from enhanced prompts)
        List<Object> driversRaw = getListValue(catMap, 'key_drivers');
        if (driversRaw != null) {
            for (Object driver : driversRaw) {
                if (driver instanceof String) {
                    cat.factors.add((String) driver);
                }
            }
        }

        // affected_loans array (convert to factor strings)
        List<Object> affectedLoansRaw = getListValue(catMap, 'affected_loans');
        if (affectedLoansRaw != null && cat.factors.isEmpty()) {
            for (Object loanObj : affectedLoansRaw) {
                if (loanObj instanceof Map<String, Object>) {
                    Map<String, Object> loanMap = (Map<String, Object>) loanObj;
                    String loanName = getStringValue(loanMap, 'name');
                    String concern = getStringValue(loanMap, 'concern');
                    if (String.isNotBlank(loanName) && String.isNotBlank(concern)) {
                        cat.factors.add(loanName + ': ' + concern);
                    } else if (String.isNotBlank(loanName)) {
                        String fieldVal = getStringValue(loanMap, 'field') + ': ' + getStringValue(loanMap, 'value');
                        cat.factors.add(loanName + ' - ' + fieldVal);
                    }
                }
            }
        }

        // For concentration_risk, also extract concentrations
        List<Object> concentrations = getListValue(catMap, 'concentrations');
        if (concentrations != null && cat.factors.isEmpty()) {
            for (Object concObj : concentrations) {
                if (concObj instanceof Map<String, Object>) {
                    Map<String, Object> concMap = (Map<String, Object>) concObj;
                    String concType = getStringValue(concMap, 'type');
                    String concName = getStringValue(concMap, 'name');
                    String exposurePct = getStringValue(concMap, 'exposure_pct');
                    if (String.isNotBlank(concName) && String.isNotBlank(exposurePct)) {
                        cat.factors.add(concType + ' - ' + concName + ': ' + exposurePct + ' of portfolio');
                    }
                }
            }
        }

        // For collateral_risk, extract under_secured_loans
        List<Object> underSecured = getListValue(catMap, 'under_secured_loans');
        if (underSecured != null && cat.factors.isEmpty()) {
            for (Object loan : underSecured) {
                if (loan instanceof Map<String, Object>) {
                    Map<String, Object> loanMap = (Map<String, Object>) loan;
                    String loanName = getStringValue(loanMap, 'name');
                    String ltv = getStringValue(loanMap, 'ltv');
                    String concern = getStringValue(loanMap, 'concern');
                    if (String.isNotBlank(loanName)) {
                        String factor = loanName;
                        if (String.isNotBlank(ltv)) factor += ' (LTV: ' + ltv + ')';
                        if (String.isNotBlank(concern)) factor += ' - ' + concern;
                        cat.factors.add(factor);
                    }
                }
            }
        }

        // For structural_risk, extract concerns
        List<Object> concerns = getListValue(catMap, 'concerns');
        if (concerns != null && cat.factors.isEmpty()) {
            for (Object concernObj : concerns) {
                if (concernObj instanceof Map<String, Object>) {
                    Map<String, Object> concernMap = (Map<String, Object>) concernObj;
                    String issue = getStringValue(concernMap, 'issue');
                    if (String.isNotBlank(issue)) {
                        cat.factors.add(issue);
                    }
                } else if (concernObj instanceof String) {
                    cat.factors.add((String) concernObj);
                }
            }
        }

        return cat;
    }

    // Parse Executive Report template
    private void parseExecutiveReport() {
        portfolioOverview = getStringValue(parsedAnalysis, 'portfolio_overview');
        if (String.isBlank(portfolioOverview)) {
            portfolioOverview = summary;
        }
        // Also try recommendation_rationale for overview if empty
        if (String.isBlank(portfolioOverview)) {
            portfolioOverview = getStringValue(parsedAnalysis, 'recommendation_rationale');
        }

        // Portfolio snapshot for additional stats
        Map<String, Object> snapshot = getMapValue(parsedAnalysis, 'portfolio_snapshot');
        if (snapshot != null) {
            String totalExp = getStringValue(snapshot, 'total_exposure');
            Integer loanCount = getIntegerValue(snapshot, 'loan_count');
            String quality = getStringValue(snapshot, 'overall_portfolio_quality');
            if (String.isNotBlank(totalExp) && loanCount > 0) {
                totalLoansAnalyzed = loanCount;
            }
        }

        // Key highlights - can be strings or objects
        List<Object> highlightsRaw = getListValue(parsedAnalysis, 'key_highlights');
        if (highlightsRaw == null) {
            highlightsRaw = getListValue(parsedAnalysis, 'key_findings');
        }
        if (highlightsRaw != null) {
            for (Object item : highlightsRaw) {
                if (item instanceof String) {
                    keyHighlights.add((String) item);
                } else if (item instanceof Map<String, Object>) {
                    Map<String, Object> itemMap = (Map<String, Object>) item;
                    String text = getStringValue(itemMap, 'finding');
                    if (String.isBlank(text)) {
                        text = getStringValue(itemMap, 'highlight');
                    }
                    // Enhanced format: highlight + implication
                    String implication = getStringValue(itemMap, 'implication');
                    if (String.isNotBlank(text)) {
                        if (String.isNotBlank(implication)) {
                            keyHighlights.add(text + ' — ' + implication);
                        } else {
                            keyHighlights.add(text);
                        }
                    }
                }
            }
        }

        // Material risks - extract from multiple sources
        materialRisks = getStringListValue(parsedAnalysis, 'material_risks');
        if (materialRisks.isEmpty()) {
            materialRisks = getStringListValue(parsedAnalysis, 'red_flags');
        }
        // Try risk_assessment.primary_risks
        if (materialRisks.isEmpty()) {
            Map<String, Object> riskAssessment = getMapValue(parsedAnalysis, 'risk_assessment');
            if (riskAssessment != null) {
                List<Object> primaryRisks = getListValue(riskAssessment, 'primary_risks');
                if (primaryRisks != null) {
                    for (Object riskObj : primaryRisks) {
                        if (riskObj instanceof Map<String, Object>) {
                            Map<String, Object> riskMap = (Map<String, Object>) riskObj;
                            String riskText = getStringValue(riskMap, 'risk');
                            String severity = getStringValue(riskMap, 'severity');
                            String mitigation = getStringValue(riskMap, 'mitigation');
                            if (String.isNotBlank(riskText)) {
                                String fullText = riskText;
                                if (String.isNotBlank(severity)) fullText = '[' + severity + '] ' + fullText;
                                if (String.isNotBlank(mitigation)) fullText += ' (Mitigation: ' + mitigation + ')';
                                materialRisks.add(fullText);
                            }
                        }
                    }
                }
            }
        }
        // Also try material_changes.significant_changes
        if (materialRisks.isEmpty()) {
            Map<String, Object> materialChanges = getMapValue(parsedAnalysis, 'material_changes');
            if (materialChanges != null) {
                List<Object> sigChanges = getListValue(materialChanges, 'significant_changes');
                if (sigChanges != null) {
                    for (Object changeObj : sigChanges) {
                        if (changeObj instanceof Map<String, Object>) {
                            Map<String, Object> changeMap = (Map<String, Object>) changeObj;
                            String loanName = getStringValue(changeMap, 'loan_name');
                            String change = getStringValue(changeMap, 'change');
                            String impact = getStringValue(changeMap, 'impact');
                            if (String.isNotBlank(change)) {
                                String fullText = loanName + ': ' + change;
                                if (String.isNotBlank(impact)) fullText += ' — Impact: ' + impact;
                                materialRisks.add(fullText);
                            }
                        }
                    }
                }
            }
        }

        // Strategic recommendations
        List<Object> stratRecsRaw = getListValue(parsedAnalysis, 'strategic_recommendations');
        if (stratRecsRaw == null) {
            stratRecsRaw = getListValue(parsedAnalysis, 'next_steps');
        }
        if (stratRecsRaw == null) {
            stratRecsRaw = getListValue(parsedAnalysis, 'recommendations');
        }
        strategicRecommendations = parseRecommendations(stratRecsRaw);

        // Also parse conditions as recommendations if empty
        if (strategicRecommendations.isEmpty()) {
            List<Object> conditions = getListValue(parsedAnalysis, 'conditions_if_any');
            if (conditions != null) {
                for (Object condObj : conditions) {
                    if (condObj instanceof Map<String, Object>) {
                        Map<String, Object> condMap = (Map<String, Object>) condObj;
                        Recommendation rec = new Recommendation();
                        rec.recommendation = getStringValue(condMap, 'condition');
                        rec.rationale = getStringValue(condMap, 'rationale');
                        rec.priority = 'High';
                        rec.priorityClass = 'priority-high';
                        if (String.isNotBlank(rec.recommendation)) {
                            strategicRecommendations.add(rec);
                        }
                    }
                }
            }
        }

        // Credit Approval specific fields
        creditRecommendation = getStringValue(parsedAnalysis, 'recommendation');
        creditRecommendationClass = getCreditRecommendationClass(creditRecommendation);
        recommendationRationale = getStringValue(parsedAnalysis, 'recommendation_rationale');
        confidenceLevel = getStringValue(parsedAnalysis, 'confidence_level');

        // Portfolio snapshot extended fields
        Map<String, Object> snapshot2 = getMapValue(parsedAnalysis, 'portfolio_snapshot');
        if (snapshot2 != null) {
            totalExposure = getStringValue(snapshot2, 'total_exposure');
            exposureChange = getStringValue(snapshot2, 'exposure_change_from_existing');
            portfolioQuality = getStringValue(snapshot2, 'overall_portfolio_quality');
            averageRiskGrade = getStringValue(snapshot2, 'weighted_avg_risk_grade');
        }

        // Risk assessment
        Map<String, Object> riskAssess = getMapValue(parsedAnalysis, 'risk_assessment');
        if (riskAssess != null) {
            overallRiskLevel = getStringValue(riskAssess, 'overall_risk_level');
            riskTrend = getStringValue(riskAssess, 'risk_trend');
        }

        // Relationship context
        Map<String, Object> relContext = getMapValue(parsedAnalysis, 'relationship_context');
        if (relContext != null) {
            relationshipValue = getStringValue(relContext, 'relationship_value');
            relationshipQuality = getStringValue(relContext, 'relationship_quality');
        }

        // Strategic alignment
        Map<String, Object> stratAlign = getMapValue(parsedAnalysis, 'strategic_alignment');
        if (stratAlign != null) {
            strategicAlignment = getStringValue(stratAlign, 'fit_assessment');
            if (String.isBlank(strategicAlignment)) {
                strategicAlignment = getStringValue(stratAlign, 'sector_alignment');
            }
        }

        // Next steps - can be an array of objects or a map
        List<Object> nextStepsList = getListValue(parsedAnalysis, 'next_steps');
        if (nextStepsList != null && !nextStepsList.isEmpty()) {
            List<String> stepTexts = new List<String>();
            for (Object stepObj : nextStepsList) {
                if (stepObj instanceof Map<String, Object>) {
                    Map<String, Object> stepMap = (Map<String, Object>) stepObj;
                    String step = getStringValue(stepMap, 'step');
                    String owner = getStringValue(stepMap, 'owner');
                    String timing = getStringValue(stepMap, 'timing');
                    if (String.isNotBlank(step)) {
                        String stepText = step;
                        if (String.isNotBlank(owner)) stepText += ' (' + owner + ')';
                        if (String.isNotBlank(timing)) stepText += ' - ' + timing;
                        stepTexts.add(stepText);
                    }
                } else if (stepObj instanceof String) {
                    stepTexts.add((String) stepObj);
                }
            }
            if (!stepTexts.isEmpty()) {
                nextStepsText = String.join(stepTexts, '; ');
            }
        } else {
            // Fallback to map format
            Map<String, Object> nextStepsMap = getMapValue(parsedAnalysis, 'next_steps');
            if (nextStepsMap != null) {
                nextStepsText = getStringValue(nextStepsMap, 'immediate_actions');
            }
        }

        // Approval conditions - parse from conditions_if_any
        List<Object> conditionsRaw = getListValue(parsedAnalysis, 'conditions_if_any');
        if (conditionsRaw != null) {
            for (Object condObj : conditionsRaw) {
                if (condObj instanceof Map<String, Object>) {
                    Map<String, Object> condMap = (Map<String, Object>) condObj;
                    ApprovalCondition ac = new ApprovalCondition();
                    ac.condition = getStringValue(condMap, 'condition');
                    ac.category = getStringValue(condMap, 'category');
                    ac.status = 'Pending';
                    ac.statusClass = 'status-pending';
                    if (String.isNotBlank(ac.condition)) {
                        approvalConditions.add(ac);
                    }
                }
            }
        }

        // Loan comparison table - new field for detailed loan-by-loan summary
        loanComparisonTable = new List<LoanComparisonRow>();
        List<Object> comparisonRows = getListValue(parsedAnalysis, 'loan_comparison_table');
        if (comparisonRows != null) {
            for (Object rowObj : comparisonRows) {
                if (rowObj instanceof Map<String, Object>) {
                    Map<String, Object> rowMap = (Map<String, Object>) rowObj;
                    LoanComparisonRow row = new LoanComparisonRow();
                    row.loanName = getStringValue(rowMap, 'loan_name');
                    row.loanId = getStringValue(rowMap, 'loan_id');
                    row.proposedAmount = getStringValue(rowMap, 'proposed_amount');
                    row.existingAmount = getStringValue(rowMap, 'existing_amount');
                    row.changePct = getStringValue(rowMap, 'change_pct');
                    row.riskGrade = getStringValue(rowMap, 'risk_grade');
                    row.keyConcern = getStringValue(rowMap, 'key_concern');
                    if (String.isNotBlank(row.loanName)) {
                        loanComparisonTable.add(row);
                    }
                }
            }
        }
    }

    // Parse Compliance Check template
    private void parseComplianceCheck() {
        complianceStatus = getStringValue(parsedAnalysis, 'compliance_status');
        if (String.isBlank(complianceStatus)) {
            Map<String, Object> regStatus = getMapValue(parsedAnalysis, 'regulatoryComplianceStatus');
            if (regStatus != null) {
                complianceStatus = getStringValue(regStatus, 'overall');
            }
        }
        if (String.isBlank(complianceStatus)) {
            complianceStatus = getStringValue(parsedAnalysis, 'status');
        }
        complianceStatusClass = getComplianceClass(complianceStatus);

        // Compliance concerns - enhanced parsing
        complianceConcerns = getStringListFromMixed(parsedAnalysis,
            new List<String>{'compliance_concerns', 'highPriorityComplianceConcerns', 'high_priority_compliance_concerns', 'red_flags'},
            'concern');

        // Also extract from regulatory_compliance
        if (complianceConcerns.isEmpty()) {
            Map<String, Object> regCompliance = getMapValue(parsedAnalysis, 'regulatory_compliance');
            if (regCompliance != null) {
                // Check large_exposure breaches
                Map<String, Object> largeExp = getMapValue(regCompliance, 'large_exposure');
                if (largeExp != null) {
                    String status = getStringValue(largeExp, 'status');
                    if (status != null && !status.equalsIgnoreCase('Within Limits')) {
                        List<Object> exposures = getListValue(largeExp, 'largest_exposures');
                        if (exposures != null) {
                            for (Object expObj : exposures) {
                                if (expObj instanceof Map<String, Object>) {
                                    Map<String, Object> expMap = (Map<String, Object>) expObj;
                                    String borrower = getStringValue(expMap, 'borrower');
                                    String pct = getStringValue(expMap, 'pct_of_limit');
                                    if (String.isNotBlank(borrower)) {
                                        complianceConcerns.add('Large Exposure: ' + borrower + ' at ' + pct + ' of limit');
                                    }
                                }
                            }
                        }
                    }
                }
                // Check concentration_limits breaches
                Map<String, Object> concLimits = getMapValue(regCompliance, 'concentration_limits');
                if (concLimits != null) {
                    List<Object> breaches = getListValue(concLimits, 'breaches');
                    if (breaches != null) {
                        for (Object breachObj : breaches) {
                            if (breachObj instanceof Map<String, Object>) {
                                Map<String, Object> breachMap = (Map<String, Object>) breachObj;
                                String breachType = getStringValue(breachMap, 'type');
                                String current = getStringValue(breachMap, 'current');
                                String limitVal = getStringValue(breachMap, 'limit');
                                if (String.isNotBlank(breachType)) {
                                    complianceConcerns.add('Concentration breach: ' + breachType + ' at ' + current + ' (limit: ' + limitVal + ')');
                                }
                            }
                        }
                    }
                }
            }
        }

        // Policy issues - enhanced with policy_compliance parsing
        policyIssues = getStringListFromMixed(parsedAnalysis,
            new List<String>{'policy_issues', 'policyAdherenceIssues', 'policy_adherence_issues'},
            'issue');

        // Extract from policy_compliance object
        if (policyIssues.isEmpty()) {
            Map<String, Object> policyCompliance = getMapValue(parsedAnalysis, 'policy_compliance');
            if (policyCompliance != null) {
                // LTV breaches
                Map<String, Object> creditLimits = getMapValue(policyCompliance, 'credit_limits');
                if (creditLimits != null) {
                    List<Object> ltvBreaches = getListValue(creditLimits, 'ltv_breaches');
                    if (ltvBreaches != null) {
                        for (Object breach : ltvBreaches) {
                            if (breach instanceof Map<String, Object>) {
                                Map<String, Object> breachMap = (Map<String, Object>) breach;
                                String loanName = getStringValue(breachMap, 'loan_name');
                                String ltv = getStringValue(breachMap, 'ltv');
                                String ltvLimit = getStringValue(breachMap, 'limit');
                                if (String.isNotBlank(loanName)) {
                                    policyIssues.add('LTV Policy Breach: ' + loanName + ' at ' + ltv + ' (limit: ' + ltvLimit + ')');
                                }
                            }
                        }
                    }
                    // DSCR breaches
                    List<Object> dscrBreaches = getListValue(creditLimits, 'dscr_breaches');
                    if (dscrBreaches != null) {
                        for (Object breach : dscrBreaches) {
                            if (breach instanceof Map<String, Object>) {
                                Map<String, Object> breachMap = (Map<String, Object>) breach;
                                String loanName = getStringValue(breachMap, 'loan_name');
                                String dscr = getStringValue(breachMap, 'dscr');
                                String minimum = getStringValue(breachMap, 'minimum');
                                if (String.isNotBlank(loanName)) {
                                    policyIssues.add('DSCR Policy Breach: ' + loanName + ' at ' + dscr + 'x (minimum: ' + minimum + 'x)');
                                }
                            }
                        }
                    }
                    // Tenor breaches
                    List<Object> tenorBreaches = getListValue(creditLimits, 'tenor_breaches');
                    if (tenorBreaches != null) {
                        for (Object breach : tenorBreaches) {
                            if (breach instanceof Map<String, Object>) {
                                Map<String, Object> breachMap = (Map<String, Object>) breach;
                                String loanName = getStringValue(breachMap, 'loan_name');
                                String tenor = getStringValue(breachMap, 'tenor');
                                String maximum = getStringValue(breachMap, 'maximum');
                                if (String.isNotBlank(loanName)) {
                                    policyIssues.add('Tenor Policy Breach: ' + loanName + ' at ' + tenor + ' (maximum: ' + maximum + ')');
                                }
                            }
                        }
                    }
                }
                // Pricing compliance
                Map<String, Object> pricingComp = getMapValue(policyCompliance, 'pricing_compliance');
                if (pricingComp != null) {
                    List<Object> belowFloor = getListValue(pricingComp, 'below_floor_loans');
                    if (belowFloor != null) {
                        for (Object loan : belowFloor) {
                            if (loan instanceof Map<String, Object>) {
                                Map<String, Object> loanMap = (Map<String, Object>) loan;
                                String loanName = getStringValue(loanMap, 'loan_name');
                                String rate = getStringValue(loanMap, 'rate');
                                String floor = getStringValue(loanMap, 'floor');
                                if (String.isNotBlank(loanName)) {
                                    policyIssues.add('Below Floor Pricing: ' + loanName + ' at ' + rate + ' (floor: ' + floor + ')');
                                }
                            }
                        }
                    }
                }
            }
        }

        // Documentation gaps - enhanced with documentation_status parsing
        documentationGaps = getStringListFromMixed(parsedAnalysis,
            new List<String>{'documentation_gaps', 'documentationGaps'},
            'missingDocuments');

        // Extract from documentation_status object
        if (documentationGaps.isEmpty()) {
            Map<String, Object> docStatus = getMapValue(parsedAnalysis, 'documentation_status');
            if (docStatus != null) {
                // Critical gaps
                List<Object> criticalGaps = getListValue(docStatus, 'critical_gaps');
                if (criticalGaps != null) {
                    for (Object gap : criticalGaps) {
                        if (gap instanceof Map<String, Object>) {
                            Map<String, Object> gapMap = (Map<String, Object>) gap;
                            String loanName = getStringValue(gapMap, 'loan_name');
                            String missingDoc = getStringValue(gapMap, 'missing_document');
                            String requiredBy = getStringValue(gapMap, 'required_by');
                            if (String.isNotBlank(missingDoc)) {
                                String gapText = missingDoc;
                                if (String.isNotBlank(loanName)) gapText = loanName + ': ' + gapText;
                                if (String.isNotBlank(requiredBy)) gapText += ' (Required by: ' + requiredBy + ')';
                                documentationGaps.add(gapText);
                            }
                        }
                    }
                }
                // Stale financials
                List<Object> staleFinancials = getListValue(docStatus, 'stale_financials');
                if (staleFinancials != null) {
                    for (Object stale : staleFinancials) {
                        if (stale instanceof Map<String, Object>) {
                            Map<String, Object> staleMap = (Map<String, Object>) stale;
                            String loanName = getStringValue(staleMap, 'loan_name');
                            Integer monthsOld = getIntegerValue(staleMap, 'months_old');
                            if (String.isNotBlank(loanName) && monthsOld > 0) {
                                documentationGaps.add(loanName + ': Financial statements ' + monthsOld + ' months old');
                            }
                        }
                    }
                }
                // Security perfection issues
                List<Object> securityIssues = getListValue(docStatus, 'security_perfection_issues');
                if (securityIssues != null) {
                    for (Object issue : securityIssues) {
                        if (issue instanceof Map<String, Object>) {
                            Map<String, Object> issueMap = (Map<String, Object>) issue;
                            String loanName = getStringValue(issueMap, 'loan_name');
                            String issueText = getStringValue(issueMap, 'issue');
                            if (String.isNotBlank(issueText)) {
                                String fullText = issueText;
                                if (String.isNotBlank(loanName)) fullText = loanName + ': ' + fullText;
                                documentationGaps.add(fullText);
                            }
                        }
                    }
                }
            }
        }

        // Remediation recommendations - also check remediation_plan
        List<Object> remRecsRaw = getListValue(parsedAnalysis, 'remediation_recommendations');
        if (remRecsRaw == null) {
            remRecsRaw = getListValue(parsedAnalysis, 'remediation_plan');
        }
        if (remRecsRaw == null) {
            remRecsRaw = getListValue(parsedAnalysis, 'remediationRecommendations');
        }
        if (remRecsRaw == null) {
            remRecsRaw = getListValue(parsedAnalysis, 'recommendations');
        }
        remediationRecommendations = parseRecommendations(remRecsRaw);

        // Also parse remediation_plan items which have different structure
        if (remediationRecommendations.isEmpty()) {
            List<Object> remPlan = getListValue(parsedAnalysis, 'remediation_plan');
            if (remPlan != null) {
                for (Object planItem : remPlan) {
                    if (planItem instanceof Map<String, Object>) {
                        Map<String, Object> planMap = (Map<String, Object>) planItem;
                        Recommendation rec = new Recommendation();
                        rec.recommendation = getStringValue(planMap, 'action_required');
                        if (String.isBlank(rec.recommendation)) {
                            rec.recommendation = getStringValue(planMap, 'issue');
                        }
                        String loanName = getStringValue(planMap, 'loan_name');
                        if (String.isNotBlank(loanName) && String.isNotBlank(rec.recommendation)) {
                            rec.recommendation = loanName + ': ' + rec.recommendation;
                        }
                        rec.rationale = getStringValue(planMap, 'deadline');
                        rec.priority = getStringValue(planMap, 'priority');
                        if (String.isBlank(rec.priority)) rec.priority = 'Medium';
                        rec.priorityClass = getPriorityClass(rec.priority);
                        if (String.isNotBlank(rec.recommendation)) {
                            remediationRecommendations.add(rec);
                        }
                    }
                }
            }
        }

        // ============================================
        // ENHANCED THREE-PILLAR COMPLIANCE PARSING
        // ============================================

        // Calculate overall compliance score
        complianceScore = getIntegerValue(parsedAnalysis, 'compliance_score');
        complianceScoreClass = getComplianceScoreClass(complianceScore);
        complianceTrend = getStringValue(parsedAnalysis, 'compliance_trend');

        // ----------------------------------------
        // PILLAR 1: INTERNAL POLICY COMPLIANCE
        // ----------------------------------------
        Map<String, Object> internalPolicy = getMapValue(parsedAnalysis, 'internal_policy_compliance');
        if (internalPolicy == null) {
            internalPolicy = getMapValue(parsedAnalysis, 'policy_compliance');
        }

        if (internalPolicy != null) {
            internalPolicyStatus = getStringValue(internalPolicy, 'status');
            if (String.isBlank(internalPolicyStatus)) {
                internalPolicyStatus = getStringValue(internalPolicy, 'overall_status');
            }
            internalPolicyStatusClass = getComplianceClass(internalPolicyStatus);

            // Credit Limit Breaches (LTV, DSCR, etc.)
            Map<String, Object> creditLimitsMap = getMapValue(internalPolicy, 'credit_limits');
            if (creditLimitsMap != null) {
                // LTV breaches
                List<Object> ltvBreachesRaw = getListValue(creditLimitsMap, 'ltv_breaches');
                if (ltvBreachesRaw != null) {
                    for (Object breachObj : ltvBreachesRaw) {
                        if (breachObj instanceof Map<String, Object>) {
                            Map<String, Object> breachMap = (Map<String, Object>) breachObj;
                            PolicyBreach pb = new PolicyBreach();
                            pb.loanName = getStringValue(breachMap, 'loan_name');
                            pb.metricName = 'LTV';
                            pb.currentValue = getStringValue(breachMap, 'ltv');
                            if (String.isBlank(pb.currentValue)) pb.currentValue = getStringValue(breachMap, 'current');
                            pb.policyLimit = getStringValue(breachMap, 'limit');
                            if (String.isBlank(pb.policyLimit)) pb.policyLimit = getStringValue(breachMap, 'policy_limit');
                            pb.variance = getStringValue(breachMap, 'variance');
                            pb.severity = getStringValue(breachMap, 'severity');
                            if (String.isBlank(pb.severity)) pb.severity = 'High';
                            pb.severityClass = getRiskClass(pb.severity);
                            pb.exceptionStatus = getStringValue(breachMap, 'exception_status');
                            pb.approvedBy = getStringValue(breachMap, 'approved_by');
                            if (String.isNotBlank(pb.loanName)) creditLimitBreaches.add(pb);
                        }
                    }
                }
                // DSCR breaches
                List<Object> dscrBreachesRaw = getListValue(creditLimitsMap, 'dscr_breaches');
                if (dscrBreachesRaw != null) {
                    for (Object breachObj : dscrBreachesRaw) {
                        if (breachObj instanceof Map<String, Object>) {
                            Map<String, Object> breachMap = (Map<String, Object>) breachObj;
                            PolicyBreach pb = new PolicyBreach();
                            pb.loanName = getStringValue(breachMap, 'loan_name');
                            pb.metricName = 'DSCR';
                            pb.currentValue = getStringValue(breachMap, 'dscr');
                            if (String.isBlank(pb.currentValue)) pb.currentValue = getStringValue(breachMap, 'current');
                            pb.policyLimit = getStringValue(breachMap, 'minimum');
                            if (String.isBlank(pb.policyLimit)) pb.policyLimit = getStringValue(breachMap, 'policy_limit');
                            pb.variance = getStringValue(breachMap, 'variance');
                            pb.severity = getStringValue(breachMap, 'severity');
                            if (String.isBlank(pb.severity)) pb.severity = 'High';
                            pb.severityClass = getRiskClass(pb.severity);
                            pb.exceptionStatus = getStringValue(breachMap, 'exception_status');
                            pb.approvedBy = getStringValue(breachMap, 'approved_by');
                            if (String.isNotBlank(pb.loanName)) creditLimitBreaches.add(pb);
                        }
                    }
                }
            }

            // Tenor Exceptions
            List<Object> tenorBreachesRaw = getListValue(internalPolicy, 'tenor_breaches');
            if (tenorBreachesRaw == null) {
                Map<String, Object> creditLimitsMap2 = getMapValue(internalPolicy, 'credit_limits');
                if (creditLimitsMap2 != null) {
                    tenorBreachesRaw = getListValue(creditLimitsMap2, 'tenor_breaches');
                }
            }
            if (tenorBreachesRaw != null) {
                for (Object breachObj : tenorBreachesRaw) {
                    if (breachObj instanceof Map<String, Object>) {
                        Map<String, Object> breachMap = (Map<String, Object>) breachObj;
                        PolicyBreach pb = new PolicyBreach();
                        pb.loanName = getStringValue(breachMap, 'loan_name');
                        pb.metricName = 'Tenor';
                        pb.currentValue = getStringValue(breachMap, 'tenor');
                        if (String.isBlank(pb.currentValue)) pb.currentValue = getStringValue(breachMap, 'current');
                        pb.policyLimit = getStringValue(breachMap, 'maximum');
                        if (String.isBlank(pb.policyLimit)) pb.policyLimit = getStringValue(breachMap, 'policy_limit');
                        pb.variance = getStringValue(breachMap, 'variance');
                        pb.severity = getStringValue(breachMap, 'severity');
                        if (String.isBlank(pb.severity)) pb.severity = 'Medium';
                        pb.severityClass = getRiskClass(pb.severity);
                        pb.exceptionStatus = getStringValue(breachMap, 'exception_status');
                        pb.approvedBy = getStringValue(breachMap, 'approved_by');
                        if (String.isNotBlank(pb.loanName)) tenorExceptions.add(pb);
                    }
                }
            }

            // Pricing Exceptions
            Map<String, Object> pricingMap = getMapValue(internalPolicy, 'pricing_compliance');
            if (pricingMap != null) {
                List<Object> belowFloorRaw = getListValue(pricingMap, 'below_floor_loans');
                if (belowFloorRaw != null) {
                    for (Object loanObj : belowFloorRaw) {
                        if (loanObj instanceof Map<String, Object>) {
                            Map<String, Object> loanMap = (Map<String, Object>) loanObj;
                            PolicyBreach pb = new PolicyBreach();
                            pb.loanName = getStringValue(loanMap, 'loan_name');
                            pb.metricName = 'Pricing';
                            pb.currentValue = getStringValue(loanMap, 'rate');
                            if (String.isBlank(pb.currentValue)) pb.currentValue = getStringValue(loanMap, 'current_rate');
                            pb.policyLimit = getStringValue(loanMap, 'floor');
                            if (String.isBlank(pb.policyLimit)) pb.policyLimit = getStringValue(loanMap, 'floor_rate');
                            pb.variance = getStringValue(loanMap, 'variance');
                            pb.severity = getStringValue(loanMap, 'severity');
                            if (String.isBlank(pb.severity)) pb.severity = 'Medium';
                            pb.severityClass = getRiskClass(pb.severity);
                            pb.exceptionStatus = getStringValue(loanMap, 'exception_status');
                            pb.approvedBy = getStringValue(loanMap, 'approved_by');
                            if (String.isNotBlank(pb.loanName)) pricingExceptions.add(pb);
                        }
                    }
                }
            }
        }

        totalPolicyBreaches = creditLimitBreaches.size() + tenorExceptions.size() + pricingExceptions.size();

        // ----------------------------------------
        // PILLAR 2: REGULATORY COMPLIANCE
        // ----------------------------------------
        Map<String, Object> regulatory = getMapValue(parsedAnalysis, 'regulatory_compliance');
        if (regulatory != null) {
            regulatoryStatus = getStringValue(regulatory, 'status');
            if (String.isBlank(regulatoryStatus)) {
                regulatoryStatus = getStringValue(regulatory, 'overall_status');
            }
            regulatoryStatusClass = getComplianceClass(regulatoryStatus);
            regulatorySummary = getStringValue(regulatory, 'summary');

            // Large Exposure monitoring
            Map<String, Object> largeExpMap = getMapValue(regulatory, 'large_exposure');
            if (largeExpMap != null) {
                largeExposureLimit = getStringValue(largeExpMap, 'regulatory_limit');
                if (String.isBlank(largeExposureLimit)) largeExposureLimit = getStringValue(largeExpMap, 'limit');
                currentLargestExposure = getStringValue(largeExpMap, 'current_largest');

                List<Object> exposuresRaw = getListValue(largeExpMap, 'largest_exposures');
                if (exposuresRaw == null) exposuresRaw = getListValue(largeExpMap, 'exposures');
                if (exposuresRaw != null) {
                    for (Object expObj : exposuresRaw) {
                        if (expObj instanceof Map<String, Object>) {
                            Map<String, Object> expMap = (Map<String, Object>) expObj;
                            RegulatoryItem ri = new RegulatoryItem();
                            ri.borrower = getStringValue(expMap, 'borrower');
                            if (String.isBlank(ri.borrower)) ri.borrower = getStringValue(expMap, 'name');
                            ri.exposureAmount = getStringValue(expMap, 'exposure');
                            if (String.isBlank(ri.exposureAmount)) ri.exposureAmount = getStringValue(expMap, 'amount');
                            ri.exposurePct = getStringValue(expMap, 'pct_of_limit');
                            if (String.isBlank(ri.exposurePct)) ri.exposurePct = getStringValue(expMap, 'percentage');
                            ri.regulatoryLimit = getStringValue(expMap, 'limit');
                            ri.status = getStringValue(expMap, 'status');
                            ri.statusClass = getComplianceClass(ri.status);
                            ri.regulationType = 'Large Exposure';
                            if (String.isNotBlank(ri.borrower)) largeExposures.add(ri);
                        }
                    }
                }
            }

            // Concentration Limits
            Map<String, Object> concLimitsMap = getMapValue(regulatory, 'concentration_limits');
            if (concLimitsMap != null) {
                List<Object> breachesRaw = getListValue(concLimitsMap, 'breaches');
                if (breachesRaw == null) breachesRaw = getListValue(concLimitsMap, 'items');
                if (breachesRaw != null) {
                    for (Object breachObj : breachesRaw) {
                        if (breachObj instanceof Map<String, Object>) {
                            Map<String, Object> breachMap = (Map<String, Object>) breachObj;
                            RegulatoryItem ri = new RegulatoryItem();
                            ri.borrower = getStringValue(breachMap, 'type');
                            if (String.isBlank(ri.borrower)) ri.borrower = getStringValue(breachMap, 'sector');
                            ri.exposureAmount = getStringValue(breachMap, 'current');
                            if (String.isBlank(ri.exposureAmount)) ri.exposureAmount = getStringValue(breachMap, 'exposure');
                            ri.exposurePct = getStringValue(breachMap, 'pct');
                            ri.regulatoryLimit = getStringValue(breachMap, 'limit');
                            ri.status = getStringValue(breachMap, 'status');
                            if (String.isBlank(ri.status)) {
                                // Determine status based on current vs limit
                                ri.status = 'Breach';
                            }
                            ri.statusClass = getComplianceClass(ri.status);
                            ri.regulationType = 'Concentration';
                            if (String.isNotBlank(ri.borrower)) concentrationBreaches.add(ri);
                        }
                    }
                }
            }
        }

        // ----------------------------------------
        // PILLAR 3: COVENANT MONITORING
        // ----------------------------------------
        Map<String, Object> covenants = getMapValue(parsedAnalysis, 'covenant_monitoring');
        if (covenants == null) covenants = getMapValue(parsedAnalysis, 'covenants');

        if (covenants != null) {
            covenantStatus = getStringValue(covenants, 'status');
            if (String.isBlank(covenantStatus)) covenantStatus = getStringValue(covenants, 'overall_status');
            covenantStatusClass = getComplianceClass(covenantStatus);

            covenantBreachCount = getIntegerValue(covenants, 'breach_count');
            covenantAtRiskCount = getIntegerValue(covenants, 'at_risk_count');
            nextCovenantTestDate = getStringValue(covenants, 'next_test_date');

            // Financial covenants
            List<Object> financialRaw = getListValue(covenants, 'financial_covenants');
            if (financialRaw != null) {
                for (Object covObj : financialRaw) {
                    if (covObj instanceof Map<String, Object>) {
                        Map<String, Object> covMap = (Map<String, Object>) covObj;
                        CovenantItem ci = new CovenantItem();
                        ci.loanName = getStringValue(covMap, 'loan_name');
                        ci.covenantName = getStringValue(covMap, 'covenant_name');
                        if (String.isBlank(ci.covenantName)) ci.covenantName = getStringValue(covMap, 'name');
                        ci.covenantType = 'Financial';
                        ci.requirement = getStringValue(covMap, 'requirement');
                        if (String.isBlank(ci.requirement)) ci.requirement = getStringValue(covMap, 'threshold');
                        ci.actualValue = getStringValue(covMap, 'actual');
                        if (String.isBlank(ci.actualValue)) ci.actualValue = getStringValue(covMap, 'current_value');
                        ci.status = getStringValue(covMap, 'status');
                        ci.statusClass = getCovenantStatusClass(ci.status);
                        ci.testFrequency = getStringValue(covMap, 'test_frequency');
                        ci.nextTestDate = getStringValue(covMap, 'next_test_date');
                        ci.headroom = getStringValue(covMap, 'headroom');
                        ci.trend = getStringValue(covMap, 'trend');
                        if (String.isNotBlank(ci.covenantName)) financialCovenants.add(ci);
                    }
                }
            }

            // Non-financial covenants
            List<Object> nonFinancialRaw = getListValue(covenants, 'non_financial_covenants');
            if (nonFinancialRaw == null) nonFinancialRaw = getListValue(covenants, 'information_covenants');
            if (nonFinancialRaw != null) {
                for (Object covObj : nonFinancialRaw) {
                    if (covObj instanceof Map<String, Object>) {
                        Map<String, Object> covMap = (Map<String, Object>) covObj;
                        CovenantItem ci = new CovenantItem();
                        ci.loanName = getStringValue(covMap, 'loan_name');
                        ci.covenantName = getStringValue(covMap, 'covenant_name');
                        if (String.isBlank(ci.covenantName)) ci.covenantName = getStringValue(covMap, 'name');
                        ci.covenantType = 'Non-Financial';
                        ci.requirement = getStringValue(covMap, 'requirement');
                        ci.actualValue = getStringValue(covMap, 'status_detail');
                        ci.status = getStringValue(covMap, 'status');
                        ci.statusClass = getCovenantStatusClass(ci.status);
                        ci.testFrequency = getStringValue(covMap, 'frequency');
                        ci.nextTestDate = getStringValue(covMap, 'due_date');
                        if (String.isNotBlank(ci.covenantName)) nonFinancialCovenants.add(ci);
                    }
                }
            }
        }
    }

    // Parse Metrics Dashboard template
    private void parseMetricsDashboard() {
        portfolioSummary = getStringValue(parsedAnalysis, 'portfolio_summary');
        if (String.isBlank(portfolioSummary)) {
            portfolioSummary = summary;
        }

        // Get portfolio health score if available
        Integer healthScore = getIntegerValue(parsedAnalysis, 'portfolio_health_score');

        // Notable findings
        List<Object> findingsRaw = getListValue(parsedAnalysis, 'notable_findings');
        if (findingsRaw == null) {
            findingsRaw = getListValue(parsedAnalysis, 'key_findings');
        }
        if (findingsRaw != null) {
            for (Object findingObj : findingsRaw) {
                if (findingObj instanceof Map<String, Object>) {
                    Map<String, Object> findingMap = (Map<String, Object>) findingObj;
                    KeyFinding nf = new KeyFinding();
                    nf.finding = getStringValue(findingMap, 'finding');
                    nf.impact = getStringValue(findingMap, 'impact');
                    // Also try action_suggested
                    if (String.isBlank(nf.impact)) {
                        nf.impact = getStringValue(findingMap, 'action_suggested');
                    }
                    notableFindings.add(nf);
                }
            }
        }

        // Performance metrics - extract from multiple possible structures
        Map<String, Object> metricsMap = getMapValue(parsedAnalysis, 'performance_metrics');
        if (metricsMap == null) {
            metricsMap = getMapValue(parsedAnalysis, 'portfolio_metrics');
        }
        if (metricsMap == null) {
            metricsMap = getMapValue(parsedAnalysis, 'key_metrics_summary');
        }

        if (metricsMap != null) {
            // Add metrics in a logical order
            addMetricIfExists(metricsMap, 'total_exposure', 'Total Exposure');
            addMetricIfExists(metricsMap, 'loan_count', 'Total Loans');
            addMetricIfExists(metricsMap, 'avg_loan_size', 'Average Loan Size');
            addMetricIfExists(metricsMap, 'weighted_avg_rate', 'Weighted Avg Rate');
            addMetricIfExists(metricsMap, 'weighted_avg_tenor', 'Weighted Avg Tenor');
            addMetricIfExists(metricsMap, 'weighted_avg_ltv', 'Weighted Avg LTV');

            // Add any remaining metrics not already added
            for (String key : metricsMap.keySet()) {
                if (!isMetricAlreadyAdded(key)) {
                    Object val = metricsMap.get(key);
                    if (val != null && !(val instanceof Map<String, Object>) && !(val instanceof List<Object>)) {
                        MetricItem mi = new MetricItem();
                        mi.label = formatLabel(key);
                        mi.value = String.valueOf(val);
                        performanceMetrics.add(mi);
                    }
                }
            }
        }

        // Also extract composition analysis metrics
        Map<String, Object> compositionMap = getMapValue(parsedAnalysis, 'composition_analysis');
        if (compositionMap != null) {
            String diversificationScore = getStringValue(compositionMap, 'diversification_score');
            String diversificationAssessment = getStringValue(compositionMap, 'diversification_assessment');
            if (String.isNotBlank(diversificationScore)) {
                MetricItem mi = new MetricItem();
                mi.label = 'Diversification Score';
                mi.value = diversificationScore + (String.isNotBlank(diversificationAssessment) ? ' (' + diversificationAssessment + ')' : '');
                performanceMetrics.add(mi);
            }
        }

        // Asset quality metrics
        Map<String, Object> assetQuality = getMapValue(parsedAnalysis, 'asset_quality');
        if (assetQuality != null) {
            String passGradePct = getStringValue(assetQuality, 'pass_grade_pct');
            String watchListPct = getStringValue(assetQuality, 'watch_list_pct');
            String migrationTrend = getStringValue(assetQuality, 'migration_trend');

            if (String.isNotBlank(passGradePct)) {
                MetricItem mi = new MetricItem();
                mi.label = 'Pass Grade Loans';
                mi.value = passGradePct;
                performanceMetrics.add(mi);
            }
            if (String.isNotBlank(watchListPct)) {
                MetricItem mi = new MetricItem();
                mi.label = 'Watch List Loans';
                mi.value = watchListPct;
                performanceMetrics.add(mi);
            }
            if (String.isNotBlank(migrationTrend)) {
                MetricItem mi = new MetricItem();
                mi.label = 'Credit Migration Trend';
                mi.value = migrationTrend;
                performanceMetrics.add(mi);
            }
        }

        // Yield analysis
        Map<String, Object> yieldAnalysis = getMapValue(parsedAnalysis, 'yield_analysis');
        if (yieldAnalysis != null) {
            String avgSpread = '';
            Map<String, Object> spreadAnalysis = getMapValue(yieldAnalysis, 'spread_analysis');
            if (spreadAnalysis != null) {
                avgSpread = getStringValue(spreadAnalysis, 'avg_spread_over_base');
            }
            String pricingAdequacy = getStringValue(yieldAnalysis, 'pricing_adequacy');

            if (String.isNotBlank(avgSpread)) {
                MetricItem mi = new MetricItem();
                mi.label = 'Avg Spread Over Base';
                mi.value = avgSpread;
                performanceMetrics.add(mi);
            }
            if (String.isNotBlank(pricingAdequacy)) {
                MetricItem mi = new MetricItem();
                mi.label = 'Pricing Adequacy';
                mi.value = pricingAdequacy;
                performanceMetrics.add(mi);
            }
        }

        // Proposed vs Existing changes
        Map<String, Object> proposedVsExisting = getMapValue(parsedAnalysis, 'proposed_vs_existing');
        if (proposedVsExisting != null) {
            Map<String, Object> exposureChange = getMapValue(proposedVsExisting, 'exposure_change');
            if (exposureChange != null) {
                String changeAmt = getStringValue(exposureChange, 'amount');
                String changePct = getStringValue(exposureChange, 'pct');
                if (String.isNotBlank(changeAmt)) {
                    MetricItem mi = new MetricItem();
                    mi.label = 'Exposure Change';
                    mi.value = changeAmt + (String.isNotBlank(changePct) ? ' (' + changePct + ')' : '');
                    performanceMetrics.add(mi);
                }
            }
        }

        // Optimization opportunities as findings
        List<Object> opportunities = getListValue(parsedAnalysis, 'optimization_opportunities');
        if (opportunities != null) {
            for (Object oppObj : opportunities) {
                if (oppObj instanceof Map<String, Object>) {
                    Map<String, Object> oppMap = (Map<String, Object>) oppObj;
                    KeyFinding nf = new KeyFinding();
                    nf.finding = getStringValue(oppMap, 'opportunity');
                    nf.impact = getStringValue(oppMap, 'potential_impact');
                    if (String.isBlank(nf.impact)) {
                        nf.impact = getStringValue(oppMap, 'recommendation');
                    }
                    if (String.isNotBlank(nf.finding)) {
                        notableFindings.add(nf);
                    }
                }
            }
        }

        // Trend observations - array of strings
        trendObservations = getStringListValue(parsedAnalysis, 'trend_observations');
        // Fallback to trend_analysis if trend_observations is empty
        if (trendObservations.isEmpty()) {
            List<Object> trendAnalysis = getListValue(parsedAnalysis, 'trend_analysis');
            if (trendAnalysis != null) {
                for (Object trendObj : trendAnalysis) {
                    if (trendObj instanceof String) {
                        trendObservations.add((String) trendObj);
                    } else if (trendObj instanceof Map<String, Object>) {
                        Map<String, Object> trendMap = (Map<String, Object>) trendObj;
                        String observation = getStringValue(trendMap, 'observation');
                        if (String.isBlank(observation)) {
                            observation = getStringValue(trendMap, 'trend');
                        }
                        if (String.isNotBlank(observation)) {
                            trendObservations.add(observation);
                        }
                    }
                }
            }
        }

        // Improvement opportunities - array of strings
        improvementOpportunities = getStringListValue(parsedAnalysis, 'improvement_opportunities');
        // Fallback to cross_sell_opportunities if empty
        if (improvementOpportunities.isEmpty()) {
            List<Object> crossSell = getListValue(parsedAnalysis, 'cross_sell_opportunities');
            if (crossSell != null) {
                for (Object csObj : crossSell) {
                    if (csObj instanceof String) {
                        improvementOpportunities.add((String) csObj);
                    } else if (csObj instanceof Map<String, Object>) {
                        Map<String, Object> csMap = (Map<String, Object>) csObj;
                        String borrower = getStringValue(csMap, 'borrower_name');
                        String opportunity = getStringValue(csMap, 'opportunity');
                        String rationale = getStringValue(csMap, 'rationale');
                        if (String.isNotBlank(opportunity)) {
                            String fullText = opportunity;
                            if (String.isNotBlank(borrower)) fullText = borrower + ': ' + fullText;
                            if (String.isNotBlank(rationale)) fullText += ' — ' + rationale;
                            improvementOpportunities.add(fullText);
                        }
                    }
                }
            }
        }

        // Also parse recommendations if present
        recommendations = parseRecommendations(getListValue(parsedAnalysis, 'recommendations'));
    }

    // Helper to add metric if it exists and has value
    private void addMetricIfExists(Map<String, Object> metricsMap, String key, String label) {
        Object val = metricsMap.get(key);
        if (val != null && !(val instanceof Map<String, Object>) && !(val instanceof List<Object>)) {
            MetricItem mi = new MetricItem();
            mi.label = label;
            mi.value = String.valueOf(val);
            performanceMetrics.add(mi);
        }
    }

    // Check if metric key was already added
    private Boolean isMetricAlreadyAdded(String key) {
        Set<String> addedKeys = new Set<String>{
            'total_exposure', 'loan_count', 'avg_loan_size',
            'weighted_avg_rate', 'weighted_avg_tenor', 'weighted_avg_ltv'
        };
        return addedKeys.contains(key);
    }

    // Generic parsing for any template type
    private void parseGenericAnalysis() {
        for (String key : parsedAnalysis.keySet()) {
            Object value = parsedAnalysis.get(key);
            GenericSection section = new GenericSection();
            section.title = formatLabel(key);

            if (value instanceof String) {
                section.content = (String) value;
                genericSections.add(section);
            } else if (value instanceof List<Object>) {
                List<Object> listVal = (List<Object>) value;
                section.items = new List<String>();
                for (Object item : listVal) {
                    if (item instanceof String) {
                        section.items.add((String) item);
                    } else if (item instanceof Map<String, Object>) {
                        Map<String, Object> itemMap = (Map<String, Object>) item;
                        // Try to get a meaningful string from the map
                        String text = getStringValue(itemMap, 'finding');
                        if (String.isBlank(text)) text = getStringValue(itemMap, 'recommendation');
                        if (String.isBlank(text)) text = getStringValue(itemMap, 'title');
                        if (String.isBlank(text)) text = getStringValue(itemMap, 'name');
                        if (String.isBlank(text)) text = JSON.serialize(itemMap);
                        section.items.add(text);
                    }
                }
                if (!section.items.isEmpty()) {
                    genericSections.add(section);
                }
            }
        }
    }

    // Helper: Parse recommendations list
    private List<Recommendation> parseRecommendations(List<Object> recsRaw) {
        List<Recommendation> result = new List<Recommendation>();
        if (recsRaw == null) return result;

        for (Object recObj : recsRaw) {
            Recommendation rec = new Recommendation();
            if (recObj instanceof String) {
                rec.recommendation = (String) recObj;
                rec.priority = 'Medium';
            } else if (recObj instanceof Map<String, Object>) {
                Map<String, Object> recMap = (Map<String, Object>) recObj;
                rec.recommendation = getStringValue(recMap, 'recommendation');
                if (String.isBlank(rec.recommendation)) {
                    rec.recommendation = getStringValue(recMap, 'recommendedAction');
                }
                if (String.isBlank(rec.recommendation)) {
                    rec.recommendation = getStringValue(recMap, 'action');
                }
                rec.rationale = getStringValue(recMap, 'rationale');
                rec.priority = getStringValue(recMap, 'priority');
                if (String.isBlank(rec.priority)) {
                    rec.priority = 'Medium';
                }
            }
            rec.priorityClass = getPriorityClass(rec.priority);
            if (String.isNotBlank(rec.recommendation)) {
                result.add(rec);
            }
        }
        return result;
    }

    // Helper: Get affected loans from finding map
    private List<String> getAffectedLoansFromMap(Map<String, Object> findingMap) {
        List<String> result = new List<String>();
        List<Object> loans = getListValue(findingMap, 'affected_loans');
        if (loans == null) return result;

        for (Object loan : loans) {
            if (loan instanceof String) {
                result.add((String) loan);
            } else if (loan instanceof Map<String, Object>) {
                Map<String, Object> loanMap = (Map<String, Object>) loan;
                String name = getStringValue(loanMap, 'name');
                if (String.isBlank(name)) {
                    name = getStringValue(loanMap, 'id');
                }
                if (String.isNotBlank(name)) {
                    result.add(name);
                }
            }
        }
        return result;
    }

    // Helper: Get string list from mixed field names
    private List<String> getStringListFromMixed(Map<String, Object> data, List<String> fieldNames, String objectFieldName) {
        List<String> result = new List<String>();

        for (String fieldName : fieldNames) {
            List<Object> rawList = getListValue(data, fieldName);
            if (rawList != null && !rawList.isEmpty()) {
                for (Object item : rawList) {
                    if (item instanceof String) {
                        result.add((String) item);
                    } else if (item instanceof Map<String, Object>) {
                        Map<String, Object> itemMap = (Map<String, Object>) item;
                        String text = getStringValue(itemMap, objectFieldName);
                        if (String.isBlank(text)) text = getStringValue(itemMap, 'description');
                        if (String.isBlank(text)) text = getStringValue(itemMap, 'issue');
                        if (String.isBlank(text)) text = getStringValue(itemMap, 'concern');
                        if (String.isNotBlank(text)) {
                            result.add(text);
                        }
                    }
                }
                break; // Found data, stop looking
            }
        }
        return result;
    }

    // Check if string appears to be URL encoded (has valid %XX hex patterns)
    // Returns false if % is just a percentage value like "25%"
    private Boolean isUrlEncoded(String str) {
        if (String.isBlank(str)) return false;

        // Pattern for valid URL encoding: %XX where XX is valid hex (0-9, A-F, a-f)
        // Common URL encoded chars: %20 (space), %2F (/), %3A (:), %22 ("), %7B ({), %7D (})
        Pattern urlEncodingPattern = Pattern.compile('%[0-9A-Fa-f]{2}');
        Matcher m = urlEncodingPattern.matcher(str);

        // Count valid URL encoding patterns
        Integer validEncodings = 0;
        while (m.find()) {
            validEncodings++;
        }

        // Count total % characters
        Integer totalPercents = str.countMatches('%');

        // If most % chars are valid URL encoding, it's likely URL encoded
        // If less than 50% are valid URL encoding, it's likely just percentage values
        return validEncodings > 0 && (validEncodings * 2 >= totalPercents);
    }

    // Utility methods
    private String getStringValue(Map<String, Object> data, String key) {
        if (data == null || !data.containsKey(key)) return null;
        Object val = data.get(key);
        return val != null ? String.valueOf(val) : null;
    }

    private Integer getIntegerValue(Map<String, Object> data, String key) {
        String strVal = getStringValue(data, key);
        if (String.isBlank(strVal)) return 0;
        try {
            return Integer.valueOf(strVal);
        } catch (Exception e) {
            return 0;
        }
    }

    private Map<String, Object> getMapValue(Map<String, Object> data, String key) {
        if (data == null || !data.containsKey(key)) return null;
        Object val = data.get(key);
        if (val instanceof Map<String, Object>) {
            return (Map<String, Object>) val;
        }
        return null;
    }

    private List<Object> getListValue(Map<String, Object> data, String key) {
        if (data == null || !data.containsKey(key)) return null;
        Object val = data.get(key);
        if (val instanceof List<Object>) {
            return (List<Object>) val;
        }
        return null;
    }

    private List<String> getStringListValue(Map<String, Object> data, String key) {
        List<String> result = new List<String>();
        List<Object> rawList = getListValue(data, key);
        if (rawList == null) return result;

        for (Object item : rawList) {
            if (item instanceof String) {
                result.add((String) item);
            }
        }
        return result;
    }

    private String formatLabel(String key) {
        if (String.isBlank(key)) return '';
        // Convert snake_case or camelCase to Title Case
        String result = key.replaceAll('_', ' ');
        result = result.replaceAll('([A-Z])', ' $1');
        result = result.trim();
        // Capitalize first letter of each word
        List<String> words = result.split(' ');
        List<String> capitalizedWords = new List<String>();
        for (String word : words) {
            if (String.isNotBlank(word)) {
                capitalizedWords.add(word.substring(0, 1).toUpperCase() + word.substring(1).toLowerCase());
            }
        }
        return String.join(capitalizedWords, ' ');
    }

    private String getRiskClass(String level) {
        if (String.isBlank(level)) return '';
        String l = level.toLowerCase();
        if (l == 'low') return 'risk-low';
        if (l == 'medium' || l == 'moderate') return 'risk-medium';
        if (l == 'high') return 'risk-high';
        if (l == 'critical') return 'risk-critical';
        return '';
    }

    private String getComplianceClass(String status) {
        if (String.isBlank(status)) return '';
        String s = status.toLowerCase();
        if (s == 'compliant' || s == 'passed') return 'status-compliant';
        if (s == 'non-compliant' || s == 'failed') return 'status-non-compliant';
        if (s.contains('partial') || s.contains('review')) return 'status-review';
        return '';
    }

    private String getPriorityClass(String priority) {
        if (String.isBlank(priority)) return 'priority-medium';
        String p = priority.toLowerCase();
        if (p == 'high' || p == 'critical') return 'priority-high';
        if (p == 'low') return 'priority-low';
        return 'priority-medium';
    }

    private String getCreditRecommendationClass(String recommendation) {
        if (String.isBlank(recommendation)) return '';
        String r = recommendation.toLowerCase();
        if (r == 'approve' || r == 'approved') return 'recommendation-approve';
        if (r.contains('condition')) return 'recommendation-conditional';
        if (r == 'decline' || r == 'declined' || r == 'reject') return 'recommendation-decline';
        if (r.contains('defer')) return 'recommendation-defer';
        return 'recommendation-conditional';
    }

    private String getComplianceScoreClass(Integer score) {
        if (score == null || score == 0) return '';
        if (score >= 90) return 'score-excellent';
        if (score >= 75) return 'score-good';
        if (score >= 60) return 'score-fair';
        if (score >= 40) return 'score-poor';
        return 'score-critical';
    }

    private String getCovenantStatusClass(String status) {
        if (String.isBlank(status)) return '';
        String s = status.toLowerCase();
        if (s == 'compliant' || s == 'pass' || s == 'met') return 'covenant-compliant';
        if (s == 'breach' || s == 'fail' || s == 'violated') return 'covenant-breach';
        if (s == 'at risk' || s == 'warning' || s.contains('risk')) return 'covenant-at-risk';
        if (s == 'waived' || s.contains('waiv')) return 'covenant-waived';
        return 'covenant-pending';
    }
}
